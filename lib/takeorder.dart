import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart'
    show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:login_page/core/order/order_provider.dart';

class FoodApp extends ConsumerStatefulWidget {
  final String tableId;
  final String tableNo;

  const FoodApp({
    super.key,
    required this.tableId,
    required this.tableNo,
  });

  @override
  ConsumerState<FoodApp> createState() => _FoodAppState();
}

class _FoodAppState extends ConsumerState<FoodApp> {
  static const bg = Color(0xFFF6F6F6);
  static const cardBg = Color(0xFFFDF9F1);
  static const border = Color(0xFFE7DCC7);
  static const textDark = Color(0xFF2E2A1F);
  static const muted = Color(0xFF7A6F5A);
  static const accent = Color(0xFFE07A22);
  static const fbBlue = Color(0xFF1877F2);

  bool get _isIOS => !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  final ScrollController _scrollController = ScrollController();
  final Map<String, int> _qtyByItemId = {};
  final Map<String, bool> _extraByItemId = {};

  @override
void initState() {
  super.initState();

  Future.microtask(() async {
    final notifier = ref.read(orderProvider.notifier);

    notifier.setSearchQuery('');
    notifier.setCategory(null);

    await notifier.initForTable(
      tableId: widget.tableId,
      tableNo: widget.tableNo,
    );
  });
}

  Future<void> _onRefresh() async {
    await ref.read(orderProvider.notifier).fetchMenu();
  }

  int _qtyFor(String id) => _qtyByItemId[id] ?? 1;
  bool _extraFor(String id) => _extraByItemId[id] ?? false;

  void _incQty(String id) {
    setState(() {
      _qtyByItemId[id] = _qtyFor(id) + 1;
    });
  }

  void _decQty(String id) {
    final current = _qtyFor(id);
    if (current <= 1) return;
    setState(() {
      _qtyByItemId[id] = current - 1;
    });
  }

  void _toggleExtra(String id, bool value) {
    setState(() {
      _extraByItemId[id] = value;
    });
  }

 Future<String?> _askRemarkIfNeeded({
  required bool extra,
  required String itemName,
}) async {
  if (!extra) return '';

  String remark = '';

  final result = await showDialog<String>(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        title: Text('Extra for $itemName'),
        content: TextField(
          maxLines: 3,
          autofocus: true,
          onChanged: (value) {
            remark = value.trim();
          },
          decoration: const InputDecoration(
            hintText: 'Write remark, e.g. less spicy, no onion',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(null),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(remark),
            child: const Text('OK'),
          ),
        ],
      );
    },
  );

  return result;
}

  Future<void> _addMenuItem(MenuItemModel item) async {
    final quantity = _qtyFor(item.id);
    final extra = _extraFor(item.id);

    final remark = await _askRemarkIfNeeded(
      extra: extra,
      itemName: item.name,
    );

    if (extra && remark == null) return;

    await ref.read(orderProvider.notifier).addToCart(
          item: item,
          quantity: quantity,
          extra: extra,
          remark: remark ?? '',
        );

    if (!mounted) return;

    setState(() {
      _qtyByItemId[item.id] = 1;
      _extraByItemId[item.id] = false;
    });
  }

  // Replace your current build() method inside _FoodAppState with this updated build().

@override
Widget build(BuildContext context) {
  final state = ref.watch(orderProvider);

  ref.listen<OrderState>(orderProvider, (previous, next) {
    if (!mounted) return;

    if (next.message != null && next.message != previous?.message) {
      ref.read(orderProvider.notifier).clearStatus();
    }

    if (next.error != null && next.error != previous?.error) {}
  });

  final query = state.searchQuery.trim().toLowerCase();

  final allGrouped = <String, List<MenuItemModel>>{};

  for (final item in state.menuItems) {
    if (!item.isAvailable) continue;

    allGrouped.putIfAbsent(item.categoryName, () => []).add(item);
  }

  final filteredGrouped = <String, List<MenuItemModel>>{};

  allGrouped.forEach((categoryName, items) {
    final filteredItems = items.where((item) {
      final categoryMatch = state.selectedCategoryId == null ||
          state.selectedCategoryId!.trim().isEmpty ||
          item.categoryId == state.selectedCategoryId;

      final searchMatch = query.isEmpty ||
          item.name.toLowerCase().contains(query) ||
          item.description.toLowerCase().contains(query) ||
          item.categoryName.toLowerCase().contains(query) ||
          item.itemCode.toLowerCase().contains(query);

      return categoryMatch && searchMatch;
    }).toList();

    if (filteredItems.isNotEmpty) {
      filteredGrouped[categoryName] = filteredItems;
    }
  });

  final categories = filteredGrouped.keys.toList()..sort();

  final pageContent = Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _HeaderBanner(tableNo: widget.tableNo),

      Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
        child: TextField(
          onChanged: (value) {
            ref.read(orderProvider.notifier).setSearchQuery(value);
          },
          decoration: InputDecoration(
            hintText: 'Search food...',
            prefixIcon: const Icon(Icons.search),
            filled: true,
            fillColor: Colors.white,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: accent),
            ),
          ),
        ),
      ),

     if (state.categoryMap.isNotEmpty)
  Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ActionChip(
              key: ValueKey(
                state.selectedCategoryId ?? 'all',
              ),
              label: const Text('All'),
              backgroundColor:
                  state.selectedCategoryId == null
                      ? accent.withOpacity(0.15)
                      : Colors.white,
              side: BorderSide(
                color: state.selectedCategoryId == null
                    ? accent
                    : Colors.grey.shade300,
              ),
              onPressed: () {
                final notifier =
                    ref.read(orderProvider.notifier);

                notifier.setCategory(null);
                notifier.setSearchQuery('');
              },
            ),
          ),

          ...state.categoryMap.entries.map(
            (entry) {
              final selected =
                  state.selectedCategoryId == entry.key;

              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: FilterChip(
                  key: ValueKey(
                    '${entry.key}-$selected',
                  ),
                  label: Text(entry.value),
                  selected: selected,
                  selectedColor: accent.withOpacity(0.15),
                  checkmarkColor: accent,
                  side: BorderSide(
                    color: selected
                        ? accent
                        : Colors.grey.shade300,
                  ),
                  onSelected: (_) {
                    final notifier =
                        ref.read(orderProvider.notifier);

                    notifier.setSearchQuery('');

                    if (selected) {
                      notifier.setCategory(null);
                    } else {
                      notifier.setCategory(entry.key);
                    }
                  },
                ),
              );
            },
          ),
        ],
      ),
    ),
  ),

      const SizedBox(height: 12),

      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: _TableSummaryCard(
          tableNo: state.activeTableNo ?? widget.tableNo,
          qty: state.activeTableCartCount,
          total: state.activeTableTotal,
        ),
      ),

      const SizedBox(height: 16),

      if (state.isBootstrapping || state.isLoadingMenu)
        const Padding(
          padding: EdgeInsets.all(30),
          child: Center(child: CircularProgressIndicator()),
        )
      else if (state.menuItems.isEmpty)
        const Padding(
          padding: EdgeInsets.all(30),
          child: Center(child: Text('No menu items found')),
        )
      else if (categories.isEmpty)
        const Padding(
          padding: EdgeInsets.all(30),
          child: Center(child: Text('No matching food found')),
        )
      else
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 130),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final category in categories) ...[
                Padding(
                  padding: const EdgeInsets.only(bottom: 10, top: 6),
                  child: Text(
                    category,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: textDark,
                    ),
                  ),
                ),

                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: filteredGrouped[category]!.length,
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.62,
                  ),
                  itemBuilder: (context, index) {
                    final item = filteredGrouped[category]![index];

                    return _MenuItemCard(
                      item: item,
                      quantity: _qtyFor(item.id),
                      extra: _extraFor(item.id),
                      onInc: () => _incQty(item.id),
                      onDec: () => _decQty(item.id),
                      onToggleExtra: (v) => _toggleExtra(item.id, v),
                      onAdd: () => _addMenuItem(item),
                    );
                  },
                ),

                const SizedBox(height: 14),
              ],
            ],
          ),
        ),
    ],
  );

  final androidBody = RefreshIndicator(
    color: fbBlue,
    onRefresh: _onRefresh,
    child: SingleChildScrollView(
      controller: _scrollController,
      physics: const AlwaysScrollableScrollPhysics(),
      child: pageContent,
    ),
  );

  final iosBody = CustomScrollView(
    controller: _scrollController,
    physics: const AlwaysScrollableScrollPhysics(),
    slivers: [
      CupertinoSliverRefreshControl(onRefresh: _onRefresh),
      SliverToBoxAdapter(child: pageContent),
    ],
  );

  return Scaffold(
    backgroundColor: bg,
    appBar: AppBar(
      backgroundColor: bg,
      elevation: 0,
      iconTheme: const IconThemeData(color: textDark),
      title: Text(
        'Take Order • Table ${widget.tableNo}',
        style: const TextStyle(
          color: accent,
          fontWeight: FontWeight.w900,
        ),
      ),
      actions: [
        IconButton(
          icon: Stack(
            children: [
              const Icon(Icons.shopping_cart_outlined, color: textDark),
              if (state.activeTableCartCount > 0)
                Positioned(
                  right: 0,
                  top: 0,
                  child: CircleAvatar(
                    radius: 8,
                    backgroundColor: Colors.red,
                    child: Text(
                      state.activeTableCartCount.toString(),
                      style: const TextStyle(
                        fontSize: 10,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          onPressed: () async {
            await Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const TableCartPage()),
            );
          },
        ),
        IconButton(
          icon: const Icon(Icons.history, color: textDark),
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const OrderHistoryPage()),
            );
          },
        ),
      ],
    ),
    body: _isIOS ? iosBody : androidBody,
  );
}

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }
}

class _HeaderBanner extends StatelessWidget {
  final String tableNo;

  const _HeaderBanner({required this.tableNo});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 170,
      width: double.infinity,
      decoration: const BoxDecoration(
        image: DecorationImage(
          image: NetworkImage(
            'https://images.unsplash.com/photo-1540189549336-e6e99c3679fe?auto=format&fit=crop&w=1200&q=70',
          ),
          fit: BoxFit.cover,
        ),
      ),
      child: Container(
        color: Colors.black.withOpacity(0.45),
        padding: const EdgeInsets.all(20),
        alignment: Alignment.bottomLeft,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Ready to take order',
              style: TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Serving table $tableNo',
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TableSummaryCard extends StatelessWidget {
  final String tableNo;
  final int qty;
  final double total;

  const _TableSummaryCard({
    required this.tableNo,
    required this.qty,
    required this.total,
  });

  @override
  Widget build(BuildContext context) {
    const textDark = Color(0xFF2E2A1F);
    const muted = Color(0xFF7A6F5A);
    const border = Color(0xFFE7DCC7);
    const cardBg = Color(0xFFFDF9F1);
    const accent = Color(0xFFE07A22);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: accent.withOpacity(0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.table_restaurant, color: accent),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Table $tableNo',
                  style: const TextStyle(
                    color: textDark,
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$qty item(s) • Rs. ${total.toStringAsFixed(0)}',
                  style: const TextStyle(
                    color: muted,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuItemCard extends StatelessWidget {
  final MenuItemModel item;
  final int quantity;
  final bool extra;
  final VoidCallback onInc;
  final VoidCallback onDec;
  final ValueChanged<bool> onToggleExtra;
  final VoidCallback onAdd;

  const _MenuItemCard({
    required this.item,
    required this.quantity,
    required this.extra,
    required this.onInc,
    required this.onDec,
    required this.onToggleExtra,
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    const cardBg = Color(0xFFFDF9F1);
    const border = Color(0xFFE7DCC7);
    const textDark = Color(0xFF2E2A1F);
    const muted = Color(0xFF7A6F5A);
    const accent = Color(0xFFE07A22);

    return Card(
      color: cardBg,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: item.imageUrl != null && item.imageUrl!.trim().isNotEmpty
                    ? Image.network(
                        item.imageUrl!,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          color: Colors.grey.shade300,
                          alignment: Alignment.center,
                          child: const Icon(Icons.broken_image),
                        ),
                      )
                    : Container(
                        color: Colors.grey.shade200,
                        alignment: Alignment.center,
                        child: const Icon(Icons.fastfood, size: 30),
                      ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              item.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: textDark,
                fontWeight: FontWeight.w900,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Rs. ${item.price.toStringAsFixed(0)}',
              style: const TextStyle(
                color: muted,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
            ),
            if (item.preparationTime != null) ...[
              const SizedBox(height: 2),
              Text(
                '${item.preparationTime} min',
                style: const TextStyle(
                  color: muted,
                  fontSize: 11,
                ),
              ),
            ],
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  InkWell(
                    borderRadius: BorderRadius.circular(99),
                    onTap: onDec,
                    child: const Padding(
                      padding: EdgeInsets.all(2),
                      child: Icon(Icons.remove, size: 16),
                    ),
                  ),
                  Text(
                    '$quantity',
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                  InkWell(
                    borderRadius: BorderRadius.circular(99),
                    onTap: onInc,
                    child: const Padding(
                      padding: EdgeInsets.all(2),
                      child: Icon(Icons.add, size: 16),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                const Text(
                  'Extra',
                  style: TextStyle(
                    color: muted,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                Checkbox(
                  value: extra,
                  onChanged: (v) => onToggleExtra(v ?? false),
                  activeColor: accent,
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            const SizedBox(height: 4),
            SizedBox(
              width: double.infinity,
              height: 34,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: accent,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: onAdd,
                child: const Text(
                  'Add to Cart',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class TableCartPage extends ConsumerWidget {
  const TableCartPage({super.key});

  static const bg = Color(0xFFF6F6F6);
  static const cardBg = Color(0xFFFDF9F1);
  static const border = Color(0xFFE7DCC7);
  static const textDark = Color(0xFF2E2A1F);
  static const muted = Color(0xFF7A6F5A);
  static const accent = Color(0xFFE07A22);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(orderProvider);
    final items = state.activeTableItems;
    final tableNo = state.activeTableNo ?? '';

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        elevation: 0,
        iconTheme: const IconThemeData(color: textDark),
        title: Text(
          'Cart • Table $tableNo',
          style: const TextStyle(
            color: textDark,
            fontWeight: FontWeight.w900,
          ),
        ),
        actions: [
          if (items.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_outline, color: textDark),
              onPressed: () async {
                await ref.read(orderProvider.notifier).clearTableCart();
              },
            ),
        ],
      ),
      body: items.isEmpty
          ? const Center(child: Text('No items added for this table'))
          : Column(
              children: [
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.all(12),
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final item = items[index];

                      return Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: cardBg,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: border),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 54,
                              height: 54,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                color: Colors.white,
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: item.imageUrl != null &&
                                      item.imageUrl!.trim().isNotEmpty
                                  ? Image.network(
                                      item.imageUrl!,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) =>
                                          const Icon(Icons.fastfood),
                                    )
                                  : const Icon(Icons.fastfood),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.name,
                                    style: const TextStyle(
                                      color: textDark,
                                      fontWeight: FontWeight.w900,
                                      fontSize: 15,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Qty: ${item.quantity} • Rs. ${item.unitPrice.toStringAsFixed(0)}',
                                    style: const TextStyle(
                                      color: muted,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  if (item.extra || item.remark.trim().isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      item.specialInstructions,
                                      style: const TextStyle(
                                        color: muted,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 6),
                                  Text(
                                    'Line Total: Rs. ${item.lineTotal.toStringAsFixed(0)}',
                                    style: const TextStyle(
                                      color: textDark,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Column(
                              children: [
                                IconButton(
                                  onPressed: () async {
                                    await ref
                                        .read(orderProvider.notifier)
                                        .increaseQty(item);
                                  },
                                  icon: const Icon(Icons.add_circle_outline),
                                ),
                                IconButton(
                                  onPressed: () async {
                                    await ref
                                        .read(orderProvider.notifier)
                                        .decreaseQty(item);
                                  },
                                  icon: const Icon(Icons.remove_circle_outline),
                                ),
                                IconButton(
                                  onPressed: () async {
                                    await ref
                                        .read(orderProvider.notifier)
                                        .removeCartItem(item);
                                  },
                                  icon: const Icon(Icons.delete_outline,
                                      color: Colors.red),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                SafeArea(
                  top: false,
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      border: Border(top: BorderSide(color: border)),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            const Text(
                              'Total',
                              style: TextStyle(
                                color: textDark,
                                fontWeight: FontWeight.w900,
                                fontSize: 16,
                              ),
                            ),
                            const Spacer(),
                            Text(
                              'Rs. ${state.activeTableTotal.toStringAsFixed(0)}',
                              style: const TextStyle(
                                color: textDark,
                                fontWeight: FontWeight.w900,
                                fontSize: 18,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          height: 46,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: accent,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            onPressed: state.isSubmitting
                             ? null
                             : () async {
                                final ok = await ref
                                  .read(orderProvider.notifier)
                                     .submitActiveTableOrder();

                                 if (!context.mounted) return;

                                   if (ok) {
                                      await ref.read(orderProvider.notifier).fetchOrderHistory();

                                Navigator.of(context).popUntil((route) => route.isFirst);
                                }
                            },
                            child: state.isSubmitting
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : Text(
                                    'Submit Order for Table $tableNo',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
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
}

class OrderHistoryPage extends ConsumerWidget {
  const OrderHistoryPage({super.key});

  static const bg = Color(0xFFF6F6F6);
  static const cardBg = Color(0xFFFDF9F1);
  static const border = Color(0xFFE7DCC7);
  static const textDark = Color(0xFF2E2A1F);
  static const muted = Color(0xFF7A6F5A);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(orderProvider).orderHistory;

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        elevation: 0,
        iconTheme: const IconThemeData(color: textDark),
        title: const Text(
          'Order History',
          style: TextStyle(
            color: textDark,
            fontWeight: FontWeight.w900,
          ),
        ),
        actions: [
          if (history.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_forever, color: textDark),
              onPressed: () async {
                await ref.read(orderProvider.notifier).clearHistory();
              },
            ),
        ],
      ),
      body: history.isEmpty
          ? const Center(child: Text('No order history'))
          : ListView.builder(
              itemCount: history.length,
              itemBuilder: (_, index) {
                final order = history[index];

                return Card(
                  color: cardBg,
                  elevation: 0,
                  margin: const EdgeInsets.all(10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: const BorderSide(color: border),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Table ${order.tableNo}',
                          style: const TextStyle(
                            color: textDark,
                            fontWeight: FontWeight.w900,
                            fontSize: 16,
                          ),
                        ),
                        if (order.orderNumber != null &&
                            order.orderNumber!.trim().isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            'Order #: ${order.orderNumber}',
                            style: const TextStyle(color: muted),
                          ),
                        ],
                        const SizedBox(height: 8),
                        ...order.items.map(
                          (item) => Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text(
                              '${item.name} x ${item.quantity}'
                              '${item.specialInstructions.isNotEmpty ? ' - ${item.specialInstructions}' : ''}',
                              style: const TextStyle(color: textDark),
                            ),
                          ),
                        ),
                        const Divider(),
                        Text(
                          'Total: Rs. ${order.total.toStringAsFixed(0)}',
                          style: const TextStyle(
                            color: textDark,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          order.time,
                          style: const TextStyle(
                            color: muted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}