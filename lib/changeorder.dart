import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:login_page/core/order/order_provider.dart';
import 'package:login_page/core/socket/socket_provider.dart';

class ChangeOrderScreen extends ConsumerStatefulWidget {
  final OrderHistoryItem order;

  const ChangeOrderScreen({
    super.key,
    required this.order,
  });

  @override
  ConsumerState<ChangeOrderScreen> createState() => _ChangeOrderScreenState();
}

class _ChangeOrderScreenState extends ConsumerState<ChangeOrderScreen> {
  final TextEditingController searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    Future.microtask(_loadOrder);
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }
  Future<void> _cancelOrder() async {
  final orderId = widget.order.orderId?.trim() ?? '';

  if (orderId.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Invalid order ID')),
    );
    return;
  }

  final confirm = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        title: const Text('Are you sure to cancel?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('OK'),
          ),
        ],
      );
    },
  );

  if (confirm != true) return;

  final ok = await ref.read(orderProvider.notifier).cancelOrder(orderId);

  if (!mounted) return;

  if (ok) Navigator.pop(context);
}

  Future<void> _loadOrder() async {
    await ref.read(orderProvider.notifier).initForTable(
          tableId: widget.order.tableId,
          tableNo: widget.order.tableNo,
        );

    await ref.read(orderProvider.notifier).loadExistingOrderToCart(widget.order);
  }

  // Replace your _updateOrder() with this:

Future<void> _updateOrder() async {
  final orderId = widget.order.orderId?.trim() ?? '';

  if (orderId.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Invalid order ID')),
    );
    return;
  }

  final confirm = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        title: const Text('Are you sure to update?'),
        content: const Text('This will save the current changes to this order.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Color(0xff16a34a),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('OK'),
          ),
        ],
      );
    },
  );

  if (confirm != true) return;

  final ok = await ref
      .read(orderProvider.notifier)
      .updateExistingOrderItems(orderId);

  if (!mounted) return;

  

  if (ok) Navigator.pop(context);
}

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(orderProvider);
    final socketState = ref.watch(socketProvider);

    ref.listen(socketProvider, (previous, next) {
      if (previous?.lastEventType == next.lastEventType &&
          previous?.lastEventData == next.lastEventData) {
        return;
      }

      if (next.lastEventType == 'order_updated' ||
          next.lastEventType == 'order_created' ||
          next.lastEventType == 'socket_reconnected') {
        final data = next.lastEventData;
        final payload = data is Map ? data : {};

        final eventOrderId =
            (payload['order_id'] ?? payload['id'] ?? '').toString();

        final eventTableId = (payload['table_id'] ?? '').toString();

        final currentOrderId = widget.order.orderId ?? '';
        final currentTableId = widget.order.tableId;

        if (eventOrderId == currentOrderId || eventTableId == currentTableId) {
          _loadOrder();
        }
      }
    });

    final orderedItems = state.activeTableItems;
    final menuItems = state.filteredMenuItems;
    final subtotal = state.activeTableTotal;
    final tax = subtotal * 0.05;
    final grandTotal = subtotal + tax;

    return Scaffold(
      backgroundColor: const Color(0xfff7f8fa),
      body: SafeArea(
        child: Column(
          children: [
            _header(socketState.isConnected),
            if (state.isBootstrapping)
              const Expanded(
                child: Center(child: CircularProgressIndicator()),
              )
            else
              Expanded(
                child: RefreshIndicator(
                  onRefresh: _loadOrder,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                    child: Column(
                      children: [
                        if (state.error != null) _errorBox(state.error!),
                        _orderedItemsCard(orderedItems),
                        const SizedBox(height: 16),
                        _addItemsCard(menuItems),
                        const SizedBox(height: 16),
                        _summaryCard(subtotal, tax, grandTotal),
                      ],
                    ),
                  ),
                ),
              ),
            _updateButton(state.isSubmitting),
          ],
        ),
      ),
    );
  }

  Widget _header(bool connected) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 14, 16, 8),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Change Order",
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 2),
                Text(
                  widget.order.orderNumber?.trim().isNotEmpty == true
                      ? "Order #${widget.order.orderNumber}"
                      : "Order ${widget.order.orderId}",
                  style: const TextStyle(
                    fontSize: 15,
                    color: Color(0xff6b7280),
                  ),
                ),
                Text(
                  connected ? "Live sync connected" : "Live sync disconnected",
                  style: TextStyle(
                    fontSize: 12,
                    color: connected ? Colors.green : Colors.red,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: const Color(0xfffff7ed),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xffffc078)),
            ),
            child: const Text(
              "ACTIVE",
              style: TextStyle(
                color: Color(0xffea580c),
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _orderedItemsCard(List<OrderCartItem> items) {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Ordered Items",
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          if (items.isEmpty)
            const Padding(
              padding: EdgeInsets.all(12),
              child: Text("No items in this order"),
            )
          else
            ...items.map(_orderedItemTile),
        ],
      ),
    );
  }

  Widget _orderedItemTile(OrderCartItem item) {
    final itemTotal = item.unitPrice * item.quantity;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xffe5e7eb)),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          InkWell(
            onTap: () {
              ref.read(orderProvider.notifier).removeCartItem(item);
            },
            child: const CircleAvatar(
              radius: 14,
              backgroundColor: Color(0xffef4444),
              child: Icon(Icons.remove, color: Colors.white, size: 18),
            ),
          ),
          const SizedBox(width: 12),
          _itemImage(item.imageUrl, 62),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _qtyButton(
                      Icons.remove,
                      () => ref.read(orderProvider.notifier).decreaseQty(item),
                    ),
                    Container(
                      width: 38,
                      height: 34,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        border: Border.symmetric(
                          horizontal: BorderSide(color: Color(0xffe5e7eb)),
                        ),
                      ),
                      child: Text(
                        "${item.quantity}",
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    _qtyButton(
                      Icons.add,
                      () => ref.read(orderProvider.notifier).increaseQty(item),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Text(
            "Rs. ${itemTotal.toStringAsFixed(2)}",
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }

  Widget _addItemsCard(List<MenuItemModel> menuItems) {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Add Items",
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: searchController,
            onChanged: (value) {
              ref.read(orderProvider.notifier).setSearchQuery(value);
            },
            decoration: InputDecoration(
              hintText: "Search menu...",
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: const Color(0xfff9fafb),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xffe5e7eb)),
              ),
            ),
          ),
          const SizedBox(height: 14),
          if (menuItems.isEmpty)
            const Padding(
              padding: EdgeInsets.all(12),
              child: Text("No menu items found"),
            )
          else
            ...menuItems.map(_menuItemTile),
        ],
      ),
    );
  }

  Widget _menuItemTile(MenuItemModel item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xffe5e7eb)),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          _itemImage(item.imageUrl, 56),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  "Rs. ${item.price.toStringAsFixed(2)}",
                  style: const TextStyle(color: Color(0xff6b7280)),
                ),
              ],
            ),
          ),
          InkWell(
            onTap: () {
              ref.read(orderProvider.notifier).addToCart(
                    item: item,
                    quantity: 1,
                    extra: false,
                    remark: '',
                  );
            },
            child: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                border: Border.all(color: const Color(0xff22c55e)),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.add, color: Color(0xff16a34a)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryCard(double subtotal, double tax, double grandTotal) {
    return _card(
      child: Column(
        children: [
          _summaryRow("Subtotal", subtotal),
          const SizedBox(height: 10),
          _summaryRow("Tax (5%)", tax),
          const Divider(height: 28),
          Row(
            children: [
              const Expanded(
                child: Text(
                  "Total",
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
                ),
              ),
              Text(
                "Rs. ${grandTotal.toStringAsFixed(2)}",
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: Color(0xff16a34a),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _summaryRow(String label, double amount) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
        ),
        Text(
          "Rs. ${amount.toStringAsFixed(2)}",
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ],
    );
  }

Widget _updateButton(bool isSubmitting) {
  return Padding(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 18),
    child: Column(
      children: [
        SizedBox(
          width: double.infinity,
          height: 58,
          child: ElevatedButton(
            onPressed: isSubmitting ? null : _updateOrder,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xff16a34a),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: Text(
              isSubmitting ? "Updating..." : "Update Order",
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton(
            onPressed: isSubmitting ? null : _cancelOrder,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: const Text(
              "Cancel Order",
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
          ),
        ),
      ],
    ),
  );
}

  Widget _qtyButton(IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 34,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: const Color(0xfff9fafb),
          border: Border.all(color: const Color(0xffe5e7eb)),
        ),
        child: Icon(icon, size: 18),
      ),
    );
  }

  Widget _itemImage(String? url, double size) {
    if (url == null || url.trim().isEmpty) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: const Color(0xffe5e7eb),
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Icon(Icons.restaurant),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Image.network(
        url,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) {
          return Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: const Color(0xffe5e7eb),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.restaurant),
          );
        },
      ),
    );
  }

  Widget _errorBox(String message) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xffffebee),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(message),
    );
  }

  Widget _card({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xffe5e7eb)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
  }
}