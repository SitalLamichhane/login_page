// Replace your Cafeapp file with this updated full code.
// Main change: occupied table opens ChangeOrderScreen directly.

import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart'
    show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:login_page/active_order_select_screen.dart';
import 'package:login_page/changeorder.dart';
import 'package:login_page/core/order/order_provider.dart';

import 'package:login_page/core/api/api_call.dart';
import 'package:login_page/core/profile/profile_provider.dart';
import 'package:login_page/features/notification/presentation/notifications_screen.dart';
import 'package:login_page/profile.dart';
import 'package:login_page/setting.dart';
import 'package:login_page/takeorder.dart';

import 'package:login_page/core/auth/auth_provider.dart';
import 'package:login_page/core/slug/slug_provider.dart';
import 'package:login_page/core/staff/staff_provider.dart';
import 'package:login_page/core/table/table_provider.dart';

class Cafeapp extends ConsumerStatefulWidget {
  const Cafeapp({super.key});

  @override
  ConsumerState<Cafeapp> createState() => _CafeappState();
}

class _CafeappState extends ConsumerState<Cafeapp> {
  @override
  void initState() {
    super.initState();
    Future.microtask(_loadDashboardData);
  }

  Future<void> _loadDashboardData() async {
    print('Loading dashboard data...');
    await Future.wait([
      ref.read(staffProfileProvider.notifier).load(),
      ref.read(staffAvatarProvider.notifier).load(),
      ref.read(tableProvider.notifier).loadTables(),
      ref.read(orderProvider.notifier).fetchOrderHistory(),
    ]);
  }

  Future<void> _onRefresh() async {
    await _loadDashboardData();
  }

  bool get _isIOS => !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  @override
  Widget build(BuildContext context) {
    final theme = _DashboardTheme.colors;
    final size = MediaQuery.of(context).size;
    final isTablet = size.width > 700;
    final isWide = size.width > 900;

    final slug = ref.watch(hotelSlugProvider);
    final staffState = ref.watch(staffProfileProvider);
    final staffName = staffState.isLoading ? 'Loading...' : staffState.name;

    final tableState = ref.watch(tableProvider);
    final orderState = ref.watch(orderProvider);

    final summaryCards = [
      DashboardSummaryItem(
        title: 'Available Tables',
        value: '${tableState.available}',
        icon: Icons.event_seat_outlined,
        color: theme.success,
      ),
      DashboardSummaryItem(
        title: 'Occupied Tables',
        value: '${tableState.occupied}',
        icon: Icons.people_alt_outlined,
        color: theme.danger,
      ),
      DashboardSummaryItem(
        title: 'Reserved Tables',
        value: '${tableState.reserved}',
        icon: Icons.bookmark_border_rounded,
        color: Colors.deepOrange,
      ),
      DashboardSummaryItem(
        title: 'Cleaning Tables',
        value: '${tableState.cleaning}',
        icon: Icons.cleaning_services_outlined,
        color: Colors.blue,
      ),
    ];

    final bodyContent = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 20),

        const SectionTitle(title: 'Overview'),
        const SizedBox(height: 12),

        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: summaryCards.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: isWide ? 4 : 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: isWide ? 1.8 : 1.45,
          ),
          itemBuilder: (_, index) => SummaryCard(data: summaryCards[index]),
        ),

        const SizedBox(height: 24),

        const SectionTitle(title: 'Select Table'),
        const SizedBox(height: 12),

        if (tableState.isLoading && tableState.tables.isEmpty)
          const Center(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: CircularProgressIndicator(),
            ),
          )
        else if (tableState.error != null && tableState.tables.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: theme.card,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: theme.border),
            ),
            child: Text(
              tableState.error!,
              style: TextStyle(
                color: theme.textDark,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          )
        else if (tableState.tables.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: theme.card,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: theme.border),
            ),
            child: Text(
              'No tables found',
              style: TextStyle(
                color: theme.textDark,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          )
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: tableState.tables.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: isWide ? 4 : (isTablet ? 3 : 2),
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              childAspectRatio: isWide ? 1.35 : 1.2,
            ),
            itemBuilder: (_, index) {
              final table = tableState.tables[index];
              final displayTableNo = index + 1;

              return TableCard(
                title: table.tableNumber.trim().isNotEmpty
                    ? 'Table ${table.tableNumber}'
                    : 'Table $displayTableNo',
                status: table.status,
                subtitle: table.tableName.trim().isNotEmpty
                    ? table.tableName
                    : table.section.trim().isNotEmpty
                        ? table.section
                        : 'Tap to open',
                onTap: () async {
                  final tableNo = table.tableNumber.trim().isEmpty
                      ? displayTableNo.toString()
                      : table.tableNumber.trim();

                  if (table.status.toLowerCase() == 'occupied') {
                    if (orderState.orderHistory.isEmpty) {
                      await ref
                          .read(orderProvider.notifier)
                          .fetchOrderHistory();
                    }

                    final latestOrderState = ref.read(orderProvider);

                    final activeOrders =
                        latestOrderState.orderHistory.where((order) {
                      final hasOrderId =
                          order.orderId?.trim().isNotEmpty ?? false;

                      final sameTableId =
                          order.tableId.toString() == table.id.toString();

                      final sameTableNo =
                          order.tableNo.toString().trim() == tableNo.trim();

                      return order.isActive &&
                          hasOrderId &&
                          (sameTableId || sameTableNo);
                    }).toList();

                    if (!context.mounted) return;

                    if (activeOrders.isNotEmpty) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ChangeOrderScreen(
                            order: activeOrders.first,
                          ),
                        ),
                      );
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'No active order found for this table',
                          ),
                        ),
                      );
                    }

                    return;
                  }

                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => FoodApp(
                        tableId: table.id,
                        tableNo: tableNo,
                      ),
                    ),
                  );
                },
              );
            },
          ),

        const SizedBox(height: 120),
      ],
    );

    return Scaffold(
      backgroundColor: theme.bg,
      appBar: AppBar(
        backgroundColor: theme.accent,
        foregroundColor: Colors.white,
        title: Text(
          slug.isEmpty ? 'Cafeteria Dashboard' : 'Cafeteria Dashboard • $slug',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        leading: Builder(
          builder: (context) => IconButton(
            icon: const Icon(Icons.menu),
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_none),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const NotificationsScreen()),
              );
            },
          ),
        ],
      ),
      drawer: const ParentDrawer(),
      body: _isIOS
          ? IOSRefreshWrapper(
              onRefresh: _onRefresh,
              child: bodyContent,
            )
          : AndroidRefreshWrapper(
              onRefresh: _onRefresh,
              child: bodyContent,
            ),
    );
  }
}

class ParentDrawer extends ConsumerWidget {
  const ParentDrawer({super.key});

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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = _DashboardTheme.colors;

    final profileState = ref.watch(profileProvider);
    final staffName = profileState.profile.name;
    final avatarPath = profileState.profile.profileImage;
    final avatarImage = _avatarProvider(avatarPath);

    debugPrint("DRAWER PROFILE IMAGE PATH => $avatarPath");

    return Drawer(
      backgroundColor: theme.card,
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
              decoration: BoxDecoration(
                color: theme.accent,
                border: Border(
                  bottom: BorderSide(color: theme.border, width: 1),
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
          Expanded(
            child: ListView(
              children: [
                DrawerMenuItem(
                  icon: Icons.settings,
                  title: 'Settings',
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const Setting()),
                    );
                  },
                ),
                DrawerMenuItem(
                  icon: Icons.food_bank,
                  title: 'Change Order',
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const ActiveOrderSelectScreen(),
                      ),
                    );
                  },
                ),
                DrawerMenuItem(
                  icon: Icons.person,
                  title: 'Profile',
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const ProfileApp()),
                    );
                  },
                ),
                DrawerMenuItem(
                  icon: Icons.notifications,
                  title: 'Notifications',
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const NotificationsScreen(),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 20),
            child: DrawerMenuItem(
              icon: Icons.logout,
              title: 'Logout',
              iconColor: theme.accent,
              onTap: () async {
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (dialogContext) => AlertDialog(
                    title: const Text('Logout'),
                    content: const Text('Are you sure you want to logout?'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.of(dialogContext).pop(false),
                        child: const Text('Cancel'),
                      ),
                      TextButton(
                        onPressed: () => Navigator.of(dialogContext).pop(true),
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
                ref.read(tableProvider.notifier).clear();
              },
            ),
          ),
        ],
      ),
    );
  }
}

class AndroidRefreshWrapper extends StatelessWidget {
  final Widget child;
  final Future<void> Function() onRefresh;

  const AndroidRefreshWrapper({
    super.key,
    required this.child,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: _DashboardTheme.colors.info,
      onRefresh: onRefresh,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: child,
      ),
    );
  }
}

class IOSRefreshWrapper extends StatelessWidget {
  final Widget child;
  final Future<void> Function() onRefresh;

  const IOSRefreshWrapper({
    super.key,
    required this.child,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        CupertinoSliverRefreshControl(onRefresh: onRefresh),
        SliverPadding(
          padding: const EdgeInsets.all(16),
          sliver: SliverToBoxAdapter(child: child),
        ),
      ],
    );
  }
}

class DashboardHeaderCard extends StatelessWidget {
  final String staffName;
  final String slug;
  final ImageProvider avatarImage;
  final VoidCallback onProfileTap;

  const DashboardHeaderCard({
    super.key,
    required this.staffName,
    required this.slug,
    required this.avatarImage,
    required this.onProfileTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = _DashboardTheme.colors;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 16,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: theme.accent.withOpacity(0.12),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: theme.border),
            ),
            child: Icon(
              Icons.restaurant_rounded,
              color: theme.accent,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Welcome back,',
                  style: TextStyle(
                    color: theme.muted,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  staffName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: theme.textDark,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  slug.isEmpty ? 'Hotel not selected' : 'Hotel: $slug',
                  style: TextStyle(
                    color: theme.muted,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: onProfileTap,
            child: Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                border: Border.all(color: theme.border),
                shape: BoxShape.circle,
                color: Colors.white,
              ),
              child: CircleAvatar(
                radius: 26,
                backgroundImage: avatarImage,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String title;

  const SectionTitle({
    super.key,
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w900,
        color: _DashboardTheme.colors.textDark,
      ),
    );
  }
}

class DashboardSummaryItem {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const DashboardSummaryItem({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });
}

class SummaryCard extends StatelessWidget {
  final DashboardSummaryItem data;

  const SummaryCard({
    super.key,
    required this.data,
  });

  @override
  Widget build(BuildContext context) {
    final theme = _DashboardTheme.colors;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(data.icon, color: data.color, size: 22),
          const SizedBox(height: 10),
          Text(
            data.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: theme.muted,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            data.value,
            style: TextStyle(
              color: theme.textDark,
              fontSize: 20,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class DrawerMenuItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final Color? iconColor;

  const DrawerMenuItem({
    super.key,
    required this.icon,
    required this.title,
    required this.onTap,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = _DashboardTheme.colors;

    return ListTile(
      leading: Icon(icon, color: iconColor ?? theme.muted),
      title: Text(
        title,
        style: TextStyle(
          color: theme.textDark,
          fontWeight: FontWeight.w700,
        ),
      ),
      onTap: onTap,
    );
  }
}

class TableCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String status;
  final VoidCallback onTap;

  const TableCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.status,
    required this.onTap,
  });

  Color _statusColor() {
    switch (status.toLowerCase()) {
      case 'occupied':
        return const Color(0xFFDC2626);
      case 'reserved':
        return Colors.deepOrange;
      case 'cleaning':
        return Colors.blue;
      case 'available':
      default:
        return const Color(0xFF15803D);
    }
  }

  String _statusLabel() {
    switch (status.toLowerCase()) {
      case 'occupied':
        return 'Occupied';
      case 'reserved':
        return 'Reserved';
      case 'cleaning':
        return 'Cleaning';
      case 'available':
      default:
        return 'Available';
    }
  }

  @override
  Widget build(BuildContext context) {
    const border = Color(0xFFE7DCC7);
    const textDark = Color(0xFF2E2A1F);
    const muted = Color(0xFF7A6F5A);

    final statusColor = _statusColor();

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: border),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 10,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.table_restaurant_rounded,
              size: 28,
              color: statusColor,
            ),
            const Spacer(),
            Text(
              title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w900,
                color: textDark,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: muted,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: statusColor.withOpacity(0.12),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                _statusLabel(),
                style: TextStyle(
                  color: statusColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DashboardTheme {
  static const colors = DashboardColors();
}

class DashboardColors {
  final Color bg;
  final Color card;
  final Color border;
  final Color textDark;
  final Color muted;
  final Color accent;
  final Color success;
  final Color danger;
  final Color info;

  const DashboardColors({
    this.bg = const Color(0xFFF6F6F6),
    this.card = const Color(0xFFFDF9F1),
    this.border = const Color(0xFFE7DCC7),
    this.textDark = const Color(0xFF2E2A1F),
    this.muted = const Color(0xFF7A6F5A),
    this.accent = const Color(0xFFE07A22),
    this.success = const Color(0xFF15803D),
    this.danger = const Color(0xFFDC2626),
    this.info = const Color(0xFF1877F2),
  });
}