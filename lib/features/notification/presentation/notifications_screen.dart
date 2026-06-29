import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/notifications/notification_provider.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(notificationProvider);
    final notifier = ref.read(notificationProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          IconButton(
            onPressed: notifier.clearAll,
            icon: const Icon(Icons.delete_sweep_outlined),
          ),
        ],
      ),
      body: state.items.isEmpty
          ? const Center(
              child: Text('No notifications yet'),
            )
          : ListView.separated(
              itemCount: state.items.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final item = state.items[index];

                return ListTile(
                  leading: CircleAvatar(
                    child: Icon(
                      item.isRead
                          ? Icons.notifications_none
                          : Icons.notifications_active,
                    ),
                  ),
                  title: Text(
                    item.title,
                    style: TextStyle(
                      fontWeight:
                          item.isRead ? FontWeight.w400 : FontWeight.bold,
                    ),
                  ),
                  subtitle: Text(item.body),
                  trailing: Text(
                    '${item.createdAt.hour}:${item.createdAt.minute.toString().padLeft(2, '0')}',
                  ),
                  onTap: () {
                    notifier.markAsRead(item.id);
                  },
                );
              },
            ),
    );
  }
}