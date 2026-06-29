import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:login_page/changeorder.dart';
import 'package:login_page/core/order/order_provider.dart';

class ActiveOrderSelectScreen extends ConsumerStatefulWidget {
  const ActiveOrderSelectScreen({super.key});

  @override
  ConsumerState<ActiveOrderSelectScreen> createState() =>
      _ActiveOrderSelectScreenState();
}

class _ActiveOrderSelectScreenState
    extends ConsumerState<ActiveOrderSelectScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(orderProvider.notifier).fetchOrderHistory();
    });
  }

  Future<void> _refresh() async {
    await ref.read(orderProvider.notifier).fetchOrderHistory();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(orderProvider);

    final activeOrders = state.orderHistory.where((order) {
      return order.isActive && (order.orderId?.trim().isNotEmpty ?? false);
    }).toList();

    return Scaffold(
      backgroundColor: const Color(0xfff7f8fa),
      appBar: AppBar(
        title: const Text(
          'Select Active Order',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        backgroundColor: const Color(0xff16a34a),
        foregroundColor: Colors.white,
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: state.isLoadingHistory && activeOrders.isEmpty
            ? const Center(child: CircularProgressIndicator())
            : activeOrders.isEmpty
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: const [
                      SizedBox(height: 140),
                      Center(
                        child: Text(
                          'No active orders found',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  )
                : ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    itemCount: activeOrders.length,
                    itemBuilder: (context, index) {
                      final order = activeOrders[index];

                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: ListTile(
                          contentPadding: const EdgeInsets.all(14),
                          title: Text(
                            order.orderNumber?.trim().isNotEmpty == true
                                ? 'Order #${order.orderNumber}'
                                : 'Order ${order.orderId}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 6),
                              Text('Table: ${order.tableNo}'),
                              Text('Status: ${order.status ?? 'pending'}'),
                              Text(
                                'Total: Rs. ${order.total.toStringAsFixed(2)}',
                              ),
                            ],
                          ),
                          trailing: const Icon(Icons.arrow_forward_ios),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => ChangeOrderScreen(
                                  order: order,
                                ),
                              ),
                            );
                          },
                        ),
                      );
                    },
                  ),
      ),
    );
  }
}