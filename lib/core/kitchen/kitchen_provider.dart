import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:login_page/core/api/api_call.dart';
import 'package:login_page/core/kitchen/kitchen_model.dart';
import 'package:login_page/core/socket/socket_provider.dart';

class KitchenState {
  final bool isLoading;
  final bool isUpdating;
  final String? errorMessage;
  final List<KitchenOrder> orders;

  const KitchenState({
    required this.isLoading,
    required this.isUpdating,
    required this.orders,
    this.errorMessage,
  });

  factory KitchenState.initial() {
    return const KitchenState(
      isLoading: false,
      isUpdating: false,
      orders: [],
      errorMessage: null,
    );
  }

  KitchenState copyWith({
    bool? isLoading,
    bool? isUpdating,
    String? errorMessage,
    List<KitchenOrder>? orders,
    bool clearError = false,
  }) {
    return KitchenState(
      isLoading: isLoading ?? this.isLoading,
      isUpdating: isUpdating ?? this.isUpdating,
      orders: orders ?? this.orders,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

final kitchenProvider =
    StateNotifierProvider<KitchenController, KitchenState>((ref) {
  return KitchenController(ref);
});

class KitchenController extends StateNotifier<KitchenState> {
  KitchenController(this.ref) : super(KitchenState.initial());

  final Ref ref;

  static const String kitchenOrdersPath = '/hotel/data/orders';
  static const String updateStatusBasePath = '/hotel/data/orders';

  Future<void> loadKitchenOrders() async {
    state = state.copyWith(isLoading: true, clearError: true);

    try {
      final res = await ApiCall.getJson(
        kitchenOrdersPath,
        requireAuth: true,
        includeHotelId: true,
        queryParameters: {'type': 'kitchen'},
      );

      final rawList = _extractOrderList(res);

      final parsed = rawList
          .map((e) => _normalizeMap(e))
          .where((e) => e.isNotEmpty)
          .map<KitchenOrder>((e) => KitchenOrder.fromJson(e))
          .toList();

      state = state.copyWith(
        isLoading: false,
        orders: _uniqueOrders(parsed),
        clearError: true,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: _cleanError(e),
      );
    }
  }

  Future<void> refreshKitchenOrders() async {
    await loadKitchenOrders();
  }

  Future<bool> updateOrderStatus({
    required String orderId,
    required KitchenStatus status,
  }) async {
    state = state.copyWith(isUpdating: true, clearError: true);

    try {
      await ApiCall.putJson(
        '$updateStatusBasePath/$orderId/status',
        {'status': status.name},
        requireAuth: true,
        includeHotelId: true,
      );

      final updatedOrders = state.orders.map((order) {
        if (order.id.trim() == orderId.trim()) {
          return order.copyWith(status: status);
        }
        return order;
      }).toList();

      state = state.copyWith(
        isUpdating: false,
        orders: _uniqueOrders(updatedOrders),
        clearError: true,
      );

      return true;
    } catch (e) {
      state = state.copyWith(
        isUpdating: false,
        errorMessage: _cleanError(e),
      );
      return false;
    }
  }

  void handleSocketEvent(SocketState next) {
    final type = next.lastEventType;
    final data = next.lastEventData;

    if (data is! Map) return;

    final payload = _normalizeMap(data);
    if (payload.isEmpty) return;

    if (type == 'order_created') {
      _handleSocketOrderCreated(payload);
    } else if (type == 'order_updated') {
      _handleSocketOrderUpdated(payload);
    }
  }

  void _handleSocketOrderCreated(Map<String, dynamic> payload) {
    try {
      final incoming = KitchenOrder.fromJson(payload);

      final list = [...state.orders];
      final index = list.indexWhere(
        (o) => o.id.trim() == incoming.id.trim(),
      );

      if (index >= 0) {
        list[index] = incoming;
      } else {
        list.insert(0, incoming);
      }

      state = state.copyWith(
        orders: _uniqueOrders(list),
        clearError: true,
      );
    } catch (e) {
      state = state.copyWith(
        errorMessage: 'Socket create parse error: ${_cleanError(e)}',
      );
    }
  }

  void _handleSocketOrderUpdated(Map<String, dynamic> payload) {
    try {
      final orderId = (payload['id'] ??
              payload['_id'] ??
              payload['orderId'] ??
              payload['order_id'])
          .toString()
          .trim();

      if (orderId.isEmpty) return;

      final index = state.orders.indexWhere(
        (o) => o.id.trim() == orderId,
      );

      final hasFullOrder =
          payload.containsKey('order_number') ||
          payload.containsKey('orderNo') ||
          payload.containsKey('order_id') ||
          payload.containsKey('items') ||
          payload.containsKey('order_items') ||
          payload.containsKey('products');

      if (hasFullOrder) {
        final incoming = KitchenOrder.fromJson(payload);
        final list = [...state.orders];

        if (index >= 0) {
          list[index] = incoming;
        } else {
          list.insert(0, incoming);
        }

        state = state.copyWith(
          orders: _uniqueOrders(list),
          clearError: true,
        );
        return;
      }

      if (index >= 0) {
        final existing = state.orders[index];

        final rawStatus = payload['status']?.toString();
        final newStatus = rawStatus != null
            ? kitchenStatusFromString(rawStatus)
            : existing.status;

        final updated = existing.copyWith(
          status: newStatus,
          kitchenNotes:
              payload['kitchen_notes']?.toString() ?? existing.kitchenNotes,
          specialInstructions: payload['special_instructions']?.toString() ??
              existing.specialInstructions,
          waiterName: payload['waiter_name']?.toString() ?? existing.waiterName,
          customerName:
              payload['customer_name']?.toString() ?? existing.customerName,
          customerPhone:
              payload['customer_phone']?.toString() ?? existing.customerPhone,
          tableNumber:
              payload['table_number']?.toString() ?? existing.tableNumber,
        );

        final list = [...state.orders];
        list[index] = updated;

        state = state.copyWith(
          orders: _uniqueOrders(list),
          clearError: true,
        );
      } else {
        awaitLoadKitchenOrdersSafe();
      }
    } catch (e) {
      state = state.copyWith(
        errorMessage: 'Socket update parse error: ${_cleanError(e)}',
      );
    }
  }

  void awaitLoadKitchenOrdersSafe() {
    Future.microtask(() => loadKitchenOrders());
  }

  List<KitchenOrder> _uniqueOrders(List<KitchenOrder> orders) {
    final map = <String, KitchenOrder>{};

    for (final order in orders) {
      final id = order.id.trim();
      if (id.isEmpty) continue;
      map[id] = order;
    }

    final list = map.values.toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  List<dynamic> _extractOrderList(Map<String, dynamic> res) {
    if (res['orders'] is List) return res['orders'] as List<dynamic>;
    if (res['data'] is List) return res['data'] as List<dynamic>;

    if (res['data'] is Map) {
      final data = _normalizeMap(res['data']);
      if (data['orders'] is List) return data['orders'] as List<dynamic>;
      if (data['rows'] is List) return data['rows'] as List<dynamic>;
    }

    if (res['rows'] is List) return res['rows'] as List<dynamic>;

    return <dynamic>[];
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

  String _cleanError(dynamic error) {
    final text = error.toString().trim();
    if (text.isEmpty) return 'Something went wrong';
    return text.replaceFirst('Exception: ', '');
  }
}