import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'notification_model.dart';
import 'notification_service.dart';

final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService();
});

class NotificationState {
  final bool initialized;
  final String? fcmToken;
  final List<AppNotification> items;
  final String? error;

  const NotificationState({
    required this.initialized,
    required this.fcmToken,
    required this.items,
    required this.error,
  });

  factory NotificationState.initial() {
    return const NotificationState(
      initialized: false,
      fcmToken: null,
      items: [],
      error: null,
    );
  }

  NotificationState copyWith({
    bool? initialized,
    String? fcmToken,
    List<AppNotification>? items,
    String? error,
    bool clearError = false,
  }) {
    return NotificationState(
      initialized: initialized ?? this.initialized,
      fcmToken: fcmToken ?? this.fcmToken,
      items: items ?? this.items,
      error: clearError ? null : error ?? this.error,
    );
  }
}

class NotificationNotifier extends StateNotifier<NotificationState> {
  final NotificationService service;

  NotificationNotifier(this.service) : super(NotificationState.initial());

  Future<void> initialize() async {
    try {
      await service.init();

      final token = await service.getDeviceToken();

      state = state.copyWith(
        initialized: true,
        fcmToken: token,
        clearError: true,
      );
    } catch (e) {
      state = state.copyWith(
        error: e.toString(),
      );
    }
  }

  Future<void> setInitialMessageHandler(
    void Function(Map<String, dynamic> data) onNavigate,
  ) async {
    final message = await service.getInitialMessage();

    if (message != null) {
      onNavigate(message.data);
    }
  }

  void listenForTokenRefresh(
    Future<void> Function(String token) onTokenRefresh,
  ) {
    service.refreshTokenListener((token) async {
      state = state.copyWith(
        fcmToken: token,
        clearError: true,
      );

      await onTokenRefresh(token);
    });
  }

  void addNotification(AppNotification notification) {
    state = state.copyWith(
      items: [notification, ...state.items],
      clearError: true,
    );
  }

  void markAsRead(String id) {
    final updated = state.items.map((notification) {
      if (notification.id == id) {
        return notification.copyWith(isRead: true);
      }
      return notification;
    }).toList();

    state = state.copyWith(items: updated);
  }

  void clearAll() {
    state = state.copyWith(items: []);
  }
}

final notificationProvider =
    StateNotifierProvider<NotificationNotifier, NotificationState>((ref) {
  final service = ref.watch(notificationServiceProvider);
  return NotificationNotifier(service);
});