import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:login_page/core/auth/auth_provider.dart';
import 'package:login_page/core/kitchen/kitchen_provider.dart';
import 'package:login_page/core/order/order_provider.dart';
import 'package:login_page/core/socket/socket_service.dart';
import 'package:login_page/core/table/table_provider.dart';

class SocketState {
  final bool isConnected;
  final String? lastEventType;
  final dynamic lastEventData;
  final String? errorMessage;

  const SocketState({
    required this.isConnected,
    this.lastEventType,
    this.lastEventData,
    this.errorMessage,
  });

  factory SocketState.initial() {
    return const SocketState(
      isConnected: false,
      lastEventType: null,
      lastEventData: null,
      errorMessage: null,
    );
  }

  SocketState copyWith({
    bool? isConnected,
    String? lastEventType,
    dynamic lastEventData,
    String? errorMessage,
    bool clearError = false,
  }) {
    return SocketState(
      isConnected: isConnected ?? this.isConnected,
      lastEventType: lastEventType ?? this.lastEventType,
      lastEventData: lastEventData ?? this.lastEventData,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

final socketProvider =
    StateNotifierProvider<SocketController, SocketState>((ref) {
  return SocketController(ref);
});

class SocketController extends StateNotifier<SocketState> {
  SocketController(this.ref) : super(SocketState.initial()) {
    _listenToSocketEvents();
  }

  final Ref ref;
  final SocketService _socketService = SocketService.instance;
  StreamSubscription<SocketEvent>? _subscription;

  // change this if needed
  static const String socketBaseUrl =  'http://192.168.1.70:4000';


  void _listenToSocketEvents() {
    _subscription?.cancel();

    _subscription = _socketService.events.listen((event) {
      switch (event.type) {
        case 'socket_connected':
        case 'socket_reconnected':
          state = state.copyWith(
            isConnected: true,
            lastEventType: event.type,
            lastEventData: event.data,
            clearError: true,
          );
          break;

        case 'socket_disconnected':
          state = state.copyWith(
            isConnected: false,
            lastEventType: event.type,
            lastEventData: event.data,
          );
          break;

        case 'socket_connect_error':
        case 'socket_error':
          state = state.copyWith(
            isConnected: false,
            lastEventType: event.type,
            lastEventData: event.data,
            errorMessage: _extractErrorMessage(event.data),
          );
          break;

        default:
          state = state.copyWith(
            lastEventType: event.type,
            lastEventData: event.data,
          );
      }

      _handleDomainEvents(event);
    });
  }

  void _handleDomainEvents(SocketEvent event) {
    final payload = _normalizeMap(event.data);

    switch (event.type) {
      case 'order_created':
        _forwardToKitchen(event);
        _handleOrderCreated(payload);
        break;

      case 'order_updated':
        _forwardToKitchen(event);
        _handleOrderUpdated(payload);
        break;

      case 'table_updated':
        _handleTableUpdated(payload);
        break;

      case 'joined_hotel':
        _safeRefreshOrders();
        _safeRefreshKitchen();
        _safeRefreshTables();
        break;

      case 'socket_reconnected':
        _safeRefreshOrders();
        _safeRefreshKitchen();
        _safeRefreshTables();
        break;
    }
  }

  void _forwardToKitchen(SocketEvent event) {
    try {
      ref.read(kitchenProvider.notifier).handleSocketEvent(
            SocketState(
              isConnected: state.isConnected,
              lastEventType: event.type,
              lastEventData: event.data,
            ),
          );
    } catch (_) {}
  }

  void _handleOrderCreated(Map<String, dynamic> payload) {
    final tableId = (payload['table_id'] ?? '').toString().trim();

    if (tableId.isNotEmpty) {
      try {
        ref.read(tableProvider.notifier).markTableOccupied(tableId);
      } catch (_) {}
    }

    _safeRefreshOrders();
  }

  void _handleOrderUpdated(Map<String, dynamic> payload) {
    final status = (payload['status'] ?? '').toString().trim().toLowerCase();
    final tableId = (payload['table_id'] ?? '').toString().trim();

    if (tableId.isNotEmpty) {
      try {
        if (status == 'cancelled' || status == 'completed') {
          ref.read(tableProvider.notifier).loadTables();
        } else {
          ref.read(tableProvider.notifier).updateTableFromSocket(payload);
        }
      } catch (_) {}
    }

    _safeRefreshOrders();
  }

  void _handleTableUpdated(Map<String, dynamic> payload) {
    try {
      ref.read(tableProvider.notifier).updateTableFromSocket(payload);
    } catch (_) {}
  }

  void _safeRefreshOrders() {
    try {
      ref.read(orderProvider.notifier).fetchOrderHistory();
    } catch (_) {}
  }

  void _safeRefreshKitchen() {
    try {
      ref.read(kitchenProvider.notifier).refreshKitchenOrders();
    } catch (_) {}
  }

  void _safeRefreshTables() {
    try {
      ref.read(tableProvider.notifier).loadTables();
    } catch (_) {}
  }

  Map<String, dynamic> _normalizeMap(dynamic data) {
    if (data is Map<String, dynamic>) return data;

    if (data is Map) {
      return data.map(
        (key, value) => MapEntry(key.toString(), value),
      );
    }

    return <String, dynamic>{};
  }

  String _extractErrorMessage(dynamic data) {
    final payload = _normalizeMap(data);
    final text = (payload['error'] ?? payload['message'] ?? '').toString().trim();
    return text.isEmpty ? 'Socket connection error' : text;
  }

  Future<void> connectIfAuthenticated() async {
    final auth = ref.read(authProvider);

    if (!auth.isAuthenticated) return;

    final token = auth.accessToken?.trim() ?? '';
    final hotelId = auth.hotelId?.trim() ?? '';

    if (token.isEmpty || hotelId.isEmpty) return;

    _socketService.connect(
      baseUrl: socketBaseUrl,
      token: token,
      hotelId: hotelId,
    );
  }

  void emit(String event, dynamic data) {
    _socketService.emit(event, data);
  }

  Future<void> disconnect() async {
    _socketService.disconnect();
    state = SocketState.initial();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _socketService.disconnect();
    super.dispose();
  }
}