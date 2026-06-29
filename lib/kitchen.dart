import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:login_page/core/api/api_call.dart';
import 'package:login_page/core/auth/auth_provider.dart';
import 'package:login_page/core/kitchen/kitchen_model.dart';
import 'package:login_page/core/kitchen/kitchen_provider.dart';
import 'package:login_page/core/profile/profile_provider.dart';
import 'package:login_page/core/slug/slug_provider.dart';
import 'package:login_page/core/staff/staff_provider.dart';
import 'package:login_page/profile.dart';
import 'package:login_page/setting.dart';

class KitchenViewPage extends ConsumerStatefulWidget {
  final String hotelSlug;
  final String userName;

  const KitchenViewPage({
    super.key,
    required this.hotelSlug,
    this.userName = "Kitchen Staff",
  });

  @override
  ConsumerState<KitchenViewPage> createState() => _KitchenViewPageState();
}

class _KitchenViewPageState extends ConsumerState<KitchenViewPage> {
  String filterStatus = 'all';
  DateTime currentTime = DateTime.now();
  Timer? _clockTimer;

  OverlayEntry? _popupOverlay;
  ProviderSubscription<KitchenState>? _kitchenSub;

  @override
  void initState() {
    super.initState();

    _startClock();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await ref.read(kitchenProvider.notifier).loadKitchenOrders();
    });

    _kitchenSub = ref.listenManual<KitchenState>(
      kitchenProvider,
      (previous, next) {
        if (!mounted) return;

        if (next.errorMessage != null &&
            next.errorMessage != previous?.errorMessage) {
          _showTopPopup(
            message: next.errorMessage!,
            success: false,
          );
        }
      },
    );
  }

  void _showTopPopup({
    required String message,
    required bool success,
  }) {
    _popupOverlay?.remove();
    _popupOverlay = null;

    final overlay = Overlay.of(context);

    _popupOverlay = OverlayEntry(
      builder: (context) {
        return Positioned(
          top: MediaQuery.of(context).padding.top + 14,
          left: 16,
          right: 16,
          child: Material(
            color: Colors.transparent,
            child: TweenAnimationBuilder<double>(
              duration: const Duration(milliseconds: 250),
              tween: Tween(begin: -40, end: 0),
              curve: Curves.easeOut,
              builder: (context, value, child) {
                return Transform.translate(
                  offset: Offset(0, value),
                  child: Opacity(
                    opacity: 1 - (value.abs() / 40),
                    child: child,
                  ),
                );
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 13,
                ),
                decoration: BoxDecoration(
                  color: success
                      ? const Color(0xFF198754)
                      : const Color(0xFFE53935),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: const [
                    BoxShadow(
                      color: Colors.black26,
                      blurRadius: 16,
                      offset: Offset(0, 6),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 15,
                      backgroundColor: Colors.white,
                      child: Icon(
                        success ? Icons.check_rounded : Icons.close_rounded,
                        size: 18,
                        color: success
                            ? const Color(0xFF198754)
                            : const Color(0xFFE53935),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        message,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );

    overlay.insert(_popupOverlay!);

    Future.delayed(const Duration(seconds: 3), () {
      if (!mounted) return;
      _popupOverlay?.remove();
      _popupOverlay = null;
    });
  }

  @override
  void dispose() {
    _popupOverlay?.remove();
    _kitchenSub?.close();
    _clockTimer?.cancel();
    super.dispose();
  }

  void _startClock() {
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() {
          currentTime = DateTime.now();
        });
      }
    });
  }

  Future<void> _refreshOrders() async {
    await ref.read(kitchenProvider.notifier).refreshKitchenOrders();
  }

  Future<void> _updateOrderStatus(String orderId, KitchenStatus status) async {
    final ok = await ref.read(kitchenProvider.notifier).updateOrderStatus(
          orderId: orderId,
          status: status,
        );

    if (!mounted) return;

    _showTopPopup(
      message: ok ? 'Order status updated' : 'Failed to update order',
      success: ok,
    );
  }

  List<KitchenOrder> _filteredOrders(List<KitchenOrder> orders) {
    if (filterStatus == 'all') {
      return orders.where((o) {
        return o.status == KitchenStatus.pending ||
            o.status == KitchenStatus.preparing;
      }).toList();
    }

    return orders.where((o) => o.status.name == filterStatus).toList();
  }

  int _countByStatus(List<KitchenOrder> orders, KitchenStatus status) {
    return orders.where((o) => o.status == status).length;
  }

  Color _statusBg(KitchenStatus status) {
    switch (status) {
      case KitchenStatus.pending:
        return const Color(0xFFFFF3CD);
      case KitchenStatus.preparing:
        return const Color(0xFFDCEBFF);
      case KitchenStatus.ready:
        return const Color(0xFFDDF7E6);
      case KitchenStatus.completed:
        return const Color(0xFFE9ECEF);
    }
  }

  ImageProvider? _avatarProvider(String? avatarPath) {
    if (avatarPath == null || avatarPath.trim().isEmpty) {
      return null;
    }

    final cleanPath = avatarPath.trim();

    if (cleanPath.startsWith('http://') || cleanPath.startsWith('https://')) {
      return NetworkImage(cleanPath);
    }

    final base = ApiCall.baseUrl.replaceFirst('/api', '');

    if (cleanPath.startsWith('/')) {
      return NetworkImage('$base$cleanPath');
    }

    return NetworkImage('$base/$cleanPath');
  }

  Color _statusText(KitchenStatus status) {
    switch (status) {
      case KitchenStatus.pending:
        return const Color(0xFF9A6700);
      case KitchenStatus.preparing:
        return const Color(0xFF0B5ED7);
      case KitchenStatus.ready:
        return const Color(0xFF198754);
      case KitchenStatus.completed:
        return const Color(0xFF495057);
    }
  }

  Color _cardTint(KitchenStatus status) {
    switch (status) {
      case KitchenStatus.pending:
        return Colors.white;
      case KitchenStatus.preparing:
        return const Color(0xFFF5F9FF);
      case KitchenStatus.ready:
        return const Color(0xFFF3FFF7);
      case KitchenStatus.completed:
        return const Color(0xFFF8F9FA);
    }
  }

  IconData _statusIcon(KitchenStatus status) {
    switch (status) {
      case KitchenStatus.pending:
        return Icons.error_outline;
      case KitchenStatus.preparing:
        return Icons.access_time;
      case KitchenStatus.ready:
        return Icons.check_circle_outline;
      case KitchenStatus.completed:
        return Icons.restaurant;
    }
  }

  int _statsCrossAxisCount(double width) {
    if (width >= 700) return 3;
    return 2;
  }

  @override
  Widget build(BuildContext context) {
    final kitchenState = ref.watch(kitchenProvider);

    final orders = _filteredOrders(kitchenState.orders);

    final pendingCount =
        _countByStatus(kitchenState.orders, KitchenStatus.pending);
    final preparingCount =
        _countByStatus(kitchenState.orders, KitchenStatus.preparing);
    final readyCount = _countByStatus(kitchenState.orders, KitchenStatus.ready);

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;

        return Scaffold(
          drawer: _buildDrawer(),
          appBar: AppBar(
            elevation: 0,
            title: const Text(
              'Kitchen Display',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            centerTitle: false,
          ),
          body: RefreshIndicator(
            onRefresh: _refreshOrders,
            child: ListView(
              padding: EdgeInsets.symmetric(
                horizontal: width >= 900 ? 24 : 16,
                vertical: 16,
              ),
              children: [
                _buildHeaderCard(width),
                const SizedBox(height: 16),
                _buildStatsGrid(
                  width,
                  pendingCount: pendingCount,
                  preparingCount: preparingCount,
                  readyCount: readyCount,
                ),
                const SizedBox(height: 16),
                _buildFilterSection(),
                const SizedBox(height: 16),
                orders.isEmpty
                    ? _buildEmptyState()
                    : _buildOrdersList(
                        width,
                        orders,
                        kitchenState.isUpdating,
                      ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildDrawer() {
    final profileState = ref.watch(profileProvider);

    final staffName = profileState.profile.name.trim().isEmpty
        ? 'Kitchen Staff'
        : profileState.profile.name;

    final avatarPath = profileState.profile.profileImage;
    final avatarImage = _avatarProvider(avatarPath);

    return Drawer(
      child: SafeArea(
        child: Column(
          children: [
            GestureDetector(
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ProfileApp()),
                );
              },
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 30),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Color(0xFFFF8A00),
                      Color(0xFFFFB347),
                    ],
                  ),
                ),
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 45,
                      backgroundColor: Colors.white,
                      backgroundImage: avatarImage,
                      child: avatarImage == null
                          ? const Icon(
                              Icons.person,
                              size: 40,
                              color: Colors.grey,
                            )
                          : null,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      staffName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.dashboard_outlined),
              title: const Text('Dashboard'),
              onTap: () => Navigator.pop(context),
            ),
            ListTile(
              leading: const Icon(Icons.person_outline),
              title: const Text('Profile'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ProfileApp()),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.settings_outlined),
              title: const Text('Settings'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const Setting()),
                );
              },
            ),
            const Spacer(),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(
                Icons.logout,
                color: Colors.red,
              ),
              title: const Text(
                'Logout',
                style: TextStyle(
                  color: Colors.red,
                  fontWeight: FontWeight.w600,
                ),
              ),
              onTap: () async {
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (dialogContext) => AlertDialog(
                    title: const Text('Logout'),
                    content: const Text(
                      'Are you sure you want to logout?',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () =>
                            Navigator.of(dialogContext).pop(false),
                        child: const Text('Cancel'),
                      ),
                      TextButton(
                        onPressed: () =>
                            Navigator.of(dialogContext).pop(true),
                        child: const Text('Logout'),
                      ),
                    ],
                  ),
                );

                if (confirmed != true) return;

                Navigator.of(context).pop();

                await ref.read(authProvider.notifier).logout();

                ref.read(hotelSlugProvider.notifier).state = '';

                await ref.read(staffProfileProvider.notifier).clear();
                await ref.read(staffAvatarProvider.notifier).clear();
              },
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderCard(double width) {
    return Container(
      padding: EdgeInsets.all(width >= 900 ? 20 : 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          colors: [
            Color(0xFFFF8A00),
            Color(0xFFFFB347),
            Color(0xFFFFC107),
          ],
        ),
      ),
      child: width < 650
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Kitchen Display System',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Manage orders, update cooking status, and check full order details',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 16,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.16),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Kitchen Time',
                        style: TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _formatTime(currentTime),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Kitchen Display System',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Manage orders, update cooking status, and check full order details',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Container(
                  width: 200,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 16,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Kitchen Time',
                        style: TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _formatTime(currentTime),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildStatsGrid(
    double width, {
    required int pendingCount,
    required int preparingCount,
    required int readyCount,
  }) {
    final crossAxisCount = _statsCrossAxisCount(width);

    return GridView.count(
      crossAxisCount: crossAxisCount,
      crossAxisSpacing: 10,
      mainAxisSpacing: 10,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      childAspectRatio: width >= 900 ? 2.4 : width >= 700 ? 2.0 : 1.6,
      children: [
        _buildStatCard(
          title: 'Pending',
          count: pendingCount,
          icon: Icons.error_outline,
          boxColor: const Color(0xFFFFF3CD),
          iconColor: const Color(0xFF9A6700),
        ),
        _buildStatCard(
          title: 'Preparing',
          count: preparingCount,
          icon: Icons.access_time,
          boxColor: const Color(0xFFDCEBFF),
          iconColor: const Color(0xFF0B5ED7),
        ),
        _buildStatCard(
          title: 'Ready',
          count: readyCount,
          icon: Icons.check_circle_outline,
          boxColor: const Color(0xFFDDF7E6),
          iconColor: const Color(0xFF198754),
        ),
      ],
    );
  }

  Widget _buildStatCard({
    required String title,
    required int count,
    required IconData icon,
    required Color boxColor,
    required Color iconColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFE5E7EB)),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: boxColor,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: iconColor, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.black54,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$count',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterSection() {
    final statuses = ['all', 'pending', 'preparing'];

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFE5E7EB)),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: statuses.map((status) {
          final selected = filterStatus == status;
          return ChoiceChip(
            label: Text(
              status[0].toUpperCase() + status.substring(1),
              style: TextStyle(
                color: selected ? Colors.white : Colors.black87,
                fontWeight: FontWeight.w600,
              ),
            ),
            selected: selected,
            onSelected: (_) {
              setState(() {
                filterStatus = status;
              });
            },
            selectedColor: Colors.orange,
            backgroundColor: const Color(0xFFF3F4F6),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 50, horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(
          color: const Color(0xFFD1D5DB),
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Column(
        children: [
          Icon(Icons.room_service_outlined, size: 60, color: Colors.grey),
          SizedBox(height: 12),
          Text(
            'No Active Orders',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 6),
          Text(
            'There are no pending, preparing, or ready orders right now.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.black54),
          ),
        ],
      ),
    );
  }

  Widget _buildOrdersList(
    double width,
    List<KitchenOrder> orders,
    bool isUpdating,
  ) {
    final crossAxisCount = width >= 1200
        ? 3
        : width >= 800
            ? 2
            : 1;

    return GridView.builder(
      itemCount: orders.length,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        crossAxisSpacing: 14,
        mainAxisSpacing: 14,
        childAspectRatio: width >= 1200
            ? 1.12
            : width >= 800
                ? 1.0
                : 0.95,
      ),
      itemBuilder: (context, index) {
        final order = orders[index];
        final previewItems = order.orderItems.take(3).toList();

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _cardTint(order.status),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFE5E7EB)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          order.orderNumber,
                          style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            Text(
                              (order.tableNumber ?? '').trim().isNotEmpty
                                  ? 'Table ${order.tableNumber}'
                                  : 'No table',
                              style: const TextStyle(color: Colors.black54),
                            ),
                            if ((order.customerName ?? '').trim().isNotEmpty)
                              Text(
                                '• ${order.customerName}',
                                style: const TextStyle(color: Colors.black54),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  _buildStatusBadge(order.status),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Icon(Icons.access_time, size: 16, color: Colors.black54),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      _formatDateTime(order.createdAt),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.black54),
                    ),
                  ),
                ],
              ),
              if ((order.waiterName ?? '').trim().isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  'Waiter: ${order.waiterName}',
                  style: const TextStyle(
                    color: Colors.black87,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
              if ((order.kitchenNotes ?? order.specialInstructions ?? '')
                  .trim()
                  .isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF4E5),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFFFD8A8)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Order Note',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Colors.deepOrange,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        (order.kitchenNotes ?? order.specialInstructions ?? '')
                            .trim(),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.black87),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  const Text(
                    'Items',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const Spacer(),
                  Text(
                    '${order.orderItems.length} item(s)',
                    style: const TextStyle(color: Colors.black54, fontSize: 12),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Expanded(
                child: ListView(
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    ...previewItems.map((item) {
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.95),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${item.quantity}x ${item.name}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  if ((item.notes ?? '').trim().isNotEmpty)
                                    Text(
                                      item.notes!,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.black54,
                                        fontSize: 12,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            _buildSmallStatusTag(order.status),
                          ],
                        ),
                      );
                    }),
                    if (order.orderItems.length > 3)
                      TextButton(
                        onPressed: () => _showOrderDetails(order, isUpdating),
                        child: Text(
                          'View ${order.orderItems.length - 3} more item(s)',
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _showOrderDetails(order, isUpdating),
                      icon: const Icon(Icons.remove_red_eye_outlined),
                      label: const Text('View Details'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                  if (order.status != KitchenStatus.ready) ...[
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: isUpdating
                            ? null
                            : () {
                                final nextStatus =
                                    order.status == KitchenStatus.pending
                                        ? KitchenStatus.preparing
                                        : KitchenStatus.ready;

                                _updateOrderStatus(order.id, nextStatus);
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor:
                              order.status == KitchenStatus.preparing
                                  ? Colors.green
                                  : Colors.blue,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: Text(
                          order.status == KitchenStatus.pending
                              ? 'Start Cooking'
                              : 'Mark Ready',
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStatusBadge(KitchenStatus status) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: _statusBg(status),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: _statusText(status).withOpacity(0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(_statusIcon(status), size: 16, color: _statusText(status)),
          const SizedBox(width: 6),
          Text(
            status.name[0].toUpperCase() + status.name.substring(1),
            style: TextStyle(
              color: _statusText(status),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSmallStatusTag(KitchenStatus status) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: _statusBg(status),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        status.name,
        style: TextStyle(
          fontSize: 11,
          color: _statusText(status),
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  void _showOrderDetails(KitchenOrder order, bool isUpdating) {
    showDialog(
      context: context,
      builder: (_) {
        return Dialog(
          insetPadding: const EdgeInsets.all(16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          child: Container(
            constraints: const BoxConstraints(maxHeight: 700, maxWidth: 900),
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            order.orderNumber,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            (order.tableNumber ?? '').trim().isNotEmpty
                                ? 'Table ${order.tableNumber}'
                                : 'No table',
                            style: const TextStyle(color: Colors.black54),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    _buildStatusBadge(order.status),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _formatDateTime(order.createdAt),
                        style: const TextStyle(color: Colors.black54),
                      ),
                    ),
                  ],
                ),
                if ((order.customerName ?? '').trim().isNotEmpty ||
                    (order.customerPhone ?? '').trim().isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8F9FA),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Customer',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.black54,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          (order.customerName ?? '').trim().isNotEmpty
                              ? order.customerName!
                              : 'Walk-in Customer',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        if ((order.customerPhone ?? '').trim().isNotEmpty)
                          Text(
                            order.customerPhone!,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.black54,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
                if ((order.kitchenNotes ?? order.specialInstructions ?? '')
                    .trim()
                    .isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF4E5),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFFFD8A8)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Kitchen Note',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.deepOrange,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          (order.kitchenNotes ?? order.specialInstructions ?? '')
                              .trim(),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                Expanded(
                  child: Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      border: Border.all(color: const Color(0xFFE5E7EB)),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      children: [
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: const BoxDecoration(
                            border: Border(
                              bottom: BorderSide(color: Color(0xFFE5E7EB)),
                            ),
                          ),
                          child: const Text(
                            'All Order Items',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                        Expanded(
                          child: ListView.separated(
                            itemCount: order.orderItems.length,
                            separatorBuilder: (_, __) =>
                                const Divider(height: 1),
                            itemBuilder: (_, index) {
                              final item = order.orderItems[index];
                              return Padding(
                                padding: const EdgeInsets.all(14),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            '${item.quantity}x ${item.name}',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          if ((item.notes ?? '')
                                              .trim()
                                              .isNotEmpty)
                                            Padding(
                                              padding: const EdgeInsets.only(
                                                top: 4,
                                              ),
                                              child: Text(
                                                'Note: ${item.notes}',
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                  color: Colors.black54,
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                    _buildSmallStatusTag(order.status),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    if (order.status == KitchenStatus.pending)
                      SizedBox(
                        width: 180,
                        child: ElevatedButton(
                          onPressed: isUpdating
                              ? null
                              : () async {
                                  await _updateOrderStatus(
                                    order.id,
                                    KitchenStatus.preparing,
                                  );
                                  if (!mounted) return;
                                  Navigator.pop(context);
                                },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blue,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          child: const Text('Start Preparing'),
                        ),
                      ),
                    if (order.status == KitchenStatus.preparing)
                      SizedBox(
                        width: 140,
                        child: ElevatedButton(
                          onPressed: isUpdating
                              ? null
                              : () async {
                                  await _updateOrderStatus(
                                    order.id,
                                    KitchenStatus.ready,
                                  );
                                  if (!mounted) return;
                                  Navigator.pop(context);
                                },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          child: const Text('Mark Ready'),
                        ),
                      ),
                  ],
                )
              ],
            ),
          ),
        );
      },
    );
  }

  String _formatTime(DateTime dt) {
    final hour = dt.hour > 12 ? dt.hour - 12 : (dt.hour == 0 ? 12 : dt.hour);
    final minute = dt.minute.toString().padLeft(2, '0');
    final second = dt.second.toString().padLeft(2, '0');
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$minute:$second $period';
  }

  String _formatDateTime(DateTime dt) {
    final day = dt.day.toString().padLeft(2, '0');
    final month = dt.month.toString().padLeft(2, '0');
    final year = dt.year.toString();
    final time = _formatTime(dt);
    return '$day/$month/$year  $time';
  }
}