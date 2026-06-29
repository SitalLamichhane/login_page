import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:login_page/core/table/table_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:login_page/core/api/api_call.dart';
import 'package:login_page/core/auth/auth_provider.dart';

class MenuItemModel {
  final String id;
  final String itemCode;
  final String name;
  final String description;
  final String categoryId;
  final String categoryName;
  final double price;
  final String? imageUrl;
  final bool isAvailable;
  final bool isPopular;
  final bool isVegetarian;
  final int? preparationTime;

  const MenuItemModel({
    required this.id,
    required this.itemCode,
    required this.name,
    required this.description,
    required this.categoryId,
    required this.categoryName,
    required this.price,
    required this.imageUrl,
    required this.isAvailable,
    required this.isPopular,
    required this.isVegetarian,
    required this.preparationTime,
  });

  factory MenuItemModel.fromJson(Map<String, dynamic> json) {
    return MenuItemModel(
      id: (json['id'] ?? '').toString(),
      itemCode: (json['item_code'] ?? '').toString(),
      name: (json['name'] ?? '').toString().trim(),
      description: (json['description'] ?? '').toString(),
      categoryId: (json['category_id'] ?? '').toString(),
      categoryName: (json['category_name'] ?? 'Other').toString().trim().isEmpty
          ? 'Other'
          : (json['category_name'] ?? 'Other').toString().trim(),
      price: _toDouble(json['price']),
      imageUrl: json['image_url']?.toString(),
      isAvailable: json['is_available'] == true,
      isPopular: json['is_popular'] == true,
      isVegetarian: json['is_vegetarian'] == true,
      preparationTime: json['preparation_time'] == null
          ? null
          : int.tryParse(json['preparation_time'].toString()),
    );
  }

  static double _toDouble(dynamic value) {
    if (value is double) return value;
    if (value is int) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }
}

class OrderCartItem {
  final String menuItemId;
  final String itemCode;
  final String name;
  final String categoryId;
  final String categoryName;
  final double unitPrice;
  final int quantity;
  final bool extra;
  final String remark;
  final String tableId;
  final String tableNo;
  final String? imageUrl;

  const OrderCartItem({
    required this.menuItemId,
    required this.itemCode,
    required this.name,
    required this.categoryId,
    required this.categoryName,
    required this.unitPrice,
    required this.quantity,
    required this.extra,
    required this.remark,
    required this.tableId,
    required this.tableNo,
    required this.imageUrl,
  });

  double get lineTotal => unitPrice * quantity;

  String get specialInstructions {
    if (!extra && remark.trim().isEmpty) return '';
    if (extra && remark.trim().isEmpty) return 'Extra';
    if (!extra && remark.trim().isNotEmpty) return remark.trim();
    return 'Extra - ${remark.trim()}';
  }

  OrderCartItem copyWith({
    String? menuItemId,
    String? itemCode,
    String? name,
    String? categoryId,
    String? categoryName,
    double? unitPrice,
    int? quantity,
    bool? extra,
    String? remark,
    String? tableId,
    String? tableNo,
    String? imageUrl,
  }) {
    return OrderCartItem(
      menuItemId: menuItemId ?? this.menuItemId,
      itemCode: itemCode ?? this.itemCode,
      name: name ?? this.name,
      categoryId: categoryId ?? this.categoryId,
      categoryName: categoryName ?? this.categoryName,
      unitPrice: unitPrice ?? this.unitPrice,
      quantity: quantity ?? this.quantity,
      extra: extra ?? this.extra,
      remark: remark ?? this.remark,
      tableId: tableId ?? this.tableId,
      tableNo: tableNo ?? this.tableNo,
      imageUrl: imageUrl ?? this.imageUrl,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'menu_item_id': menuItemId,
      'item_code': itemCode,
      'name': name,
      'category_id': categoryId,
      'category_name': categoryName,
      'unit_price': unitPrice,
      'quantity': quantity,
      'extra': extra,
      'remark': remark,
      'table_id': tableId,
      'table_no': tableNo,
      'image_url': imageUrl,
      'line_total': lineTotal,
      'special_instructions':
          specialInstructions.isEmpty ? null : specialInstructions,
    };
  }

  Map<String, dynamic> toBackendItem() {
  return {
    'menu_item_id': menuItemId,
    'quantity': quantity,
    if (specialInstructions.isNotEmpty)
      'special_instructions': specialInstructions,
  };
}

  factory OrderCartItem.fromJson(Map<String, dynamic> json) {
    final specialInstructions =
        (json['special_instructions'] ?? json['remark'] ?? '')
            .toString()
            .trim();

    return OrderCartItem(
      menuItemId: (json['menu_item_id'] ?? json['id'] ?? '').toString(),
      itemCode: (json['item_code'] ?? '').toString(),
      name: (json['name'] ?? json['item_name'] ?? json['menu_item_name'] ?? '')
          .toString(),
      categoryId: (json['category_id'] ?? '').toString(),
      categoryName: (json['category_name'] ?? 'Other').toString(),
      unitPrice:
          _toDouble(json['unit_price'] ?? json['price'] ?? json['subtotal']),
      quantity: _toInt(json['quantity'], fallback: 1),
      extra: specialInstructions.toLowerCase().contains('extra'),
      remark: specialInstructions,
      tableId: (json['table_id'] ?? '').toString(),
      tableNo: (json['table_no'] ?? json['table_number'] ?? '').toString(),
      imageUrl: json['image_url']?.toString(),
    );
  }

  static double _toDouble(dynamic value) {
    if (value is double) return value;
    if (value is int) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  static int _toInt(dynamic value, {int fallback = 0}) {
    if (value is int) return value;
    if (value is double) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? fallback;
  }
}

class OrderHistoryItem {
  final String? orderId;
  final String? orderNumber;
  final String tableId;
  final String tableNo;
  final double total;
  final String time;
  final String? status;
  final List<OrderCartItem> items;

  const OrderHistoryItem({
    required this.orderId,
    required this.orderNumber,
    required this.tableId,
    required this.tableNo,
    required this.total,
    required this.time,
    required this.status,
    required this.items,
  });

  bool get isActive {
    final s = (status ?? '').toLowerCase().trim();
    return s == 'pending' ||
        s == 'confirmed' ||
        s == 'preparing' ||
        s == 'ready' ||
        s == 'served';
  }

  Map<String, dynamic> toJson() {
    return {
      'order_id': orderId,
      'order_number': orderNumber,
      'table_id': tableId,
      'table_no': tableNo,
      'total': total,
      'time': time,
      'status': status,
      'items': items.map((e) => e.toJson()).toList(),
    };
  }

  factory OrderHistoryItem.fromJson(Map<String, dynamic> json) {
    final rawItems = (json['order_items'] as List?) ??
        ((json['items'] is List) ? json['items'] as List : null) ??
        (json['orderItems'] as List?) ??
        const [];

    return OrderHistoryItem(
      orderId: (json['order_id'] ?? json['id'] ?? '').toString(),
      orderNumber: (json['order_number'] ?? '').toString(),
      tableId: (json['table_id'] ?? '').toString(),
      tableNo: (json['table_no'] ?? json['table_number'] ?? '').toString(),
      total: _toDouble(
        json['total'] ??
            json['total_amount'] ??
            json['amount'] ??
            json['grand_total'],
      ),
      time: (json['time'] ?? json['created_at'] ?? json['ordered_at'] ?? '')
          .toString(),
      status: (json['status'] ?? 'pending').toString(),
      items: rawItems
          .whereType<Map>()
          .map(
            (e) => OrderCartItem.fromJson(
              {
                ...e.map((k, v) => MapEntry(k.toString(), v)),
                'table_id': json['table_id'],
                'table_no': json['table_number'] ?? json['table_no'],
              },
            ),
          )
          .toList(),
    );
  }

  static double _toDouble(dynamic value) {
    if (value is double) return value;
    if (value is int) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }
}

class OrderState {
  final String? activeTableId;
  final String? activeTableNo;
  final List<MenuItemModel> menuItems;
  final List<OrderCartItem> cartItems;
  final List<OrderHistoryItem> orderHistory;
  final bool isBootstrapping;
  final bool isLoadingMenu;
  final bool isLoadingHistory;
  final bool isSubmitting;
  final String searchQuery;
  final String? selectedCategoryId;
  final String? error;
  final String? message;

  const OrderState({
    required this.activeTableId,
    required this.activeTableNo,
    required this.menuItems,
    required this.cartItems,
    required this.orderHistory,
    required this.isBootstrapping,
    required this.isLoadingMenu,
    required this.isLoadingHistory,
    required this.isSubmitting,
    required this.searchQuery,
    required this.selectedCategoryId,
    required this.error,
    required this.message,
  });

  factory OrderState.initial() {
    return const OrderState(
      activeTableId: null,
      activeTableNo: null,
      menuItems: [],
      cartItems: [],
      orderHistory: [],
      isBootstrapping: false,
      isLoadingMenu: false,
      isLoadingHistory: false,
      isSubmitting: false,
      searchQuery: '',
      selectedCategoryId: null,
      error: null,
      message: null,
    );
  }

  OrderState copyWith({
    String? activeTableId,
    String? activeTableNo,
    List<MenuItemModel>? menuItems,
    List<OrderCartItem>? cartItems,
    List<OrderHistoryItem>? orderHistory,
    bool? isBootstrapping,
    bool? isLoadingMenu,
    bool? isLoadingHistory,
    bool? isSubmitting,
    String? searchQuery,
    String? selectedCategoryId,
    String? error,
    String? message,
    bool clearError = false,
    bool clearMessage = false,
    bool clearSelectedCategory = false,
  }) {
    return OrderState(
      activeTableId: activeTableId ?? this.activeTableId,
      activeTableNo: activeTableNo ?? this.activeTableNo,
      menuItems: menuItems ?? this.menuItems,
      cartItems: cartItems ?? this.cartItems,
      orderHistory: orderHistory ?? this.orderHistory,
      isBootstrapping: isBootstrapping ?? this.isBootstrapping,
      isLoadingMenu: isLoadingMenu ?? this.isLoadingMenu,
      isLoadingHistory: isLoadingHistory ?? this.isLoadingHistory,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      searchQuery: searchQuery ?? this.searchQuery,
      selectedCategoryId: clearSelectedCategory
          ? null
          : (selectedCategoryId ?? this.selectedCategoryId),
      error: clearError ? null : (error ?? this.error),
      message: clearMessage ? null : (message ?? this.message),
    );
  }

  List<OrderCartItem> get activeTableItems {
    final tableId = activeTableId?.trim() ?? '';
    if (tableId.isEmpty) return [];
    return cartItems.where((e) => e.tableId.trim() == tableId).toList();
  }

  double get activeTableTotal {
    return activeTableItems.fold(0, (sum, item) => sum + item.lineTotal);
  }

  int get activeTableCartCount {
    return activeTableItems.fold(0, (sum, item) => sum + item.quantity);
  }

  Map<String, String> get categoryMap {
    final map = <String, String>{};
    for (final item in menuItems) {
      if (item.categoryId.trim().isNotEmpty) {
        map[item.categoryId] = item.categoryName;
      }
    }
    return map;
  }

  List<MenuItemModel> get filteredMenuItems {
    final q = searchQuery.trim().toLowerCase();

    return menuItems.where((item) {
      if (!item.isAvailable) return false;

      final categoryMatch = selectedCategoryId == null ||
          selectedCategoryId!.trim().isEmpty ||
          item.categoryId == selectedCategoryId;

      final searchMatch = q.isEmpty ||
          item.name.toLowerCase().contains(q) ||
          item.description.toLowerCase().contains(q) ||
          item.categoryName.toLowerCase().contains(q) ||
          item.itemCode.toLowerCase().contains(q);

      return categoryMatch && searchMatch;
    }).toList();
  }
}

final orderProvider =
    StateNotifierProvider<OrderController, OrderState>((ref) {
  return OrderController(ref);
});

class OrderController extends StateNotifier<OrderState> {
  OrderController(this.ref) : super(OrderState.initial());

  final Ref ref;

  static const String _menuPath = '/hotel/data/menu/items/phone';
  static const String _ordersPath = '/hotel/data/orders';

  static const String _cartStorageKey = 'draft_order_cart_v3';
  static const String _historyStorageKey = 'order_history_v5';

  Future<void> initForTable({
    required String tableId,
    required String tableNo,
  }) async {
    state = state.copyWith(
      activeTableId: tableId.trim(),
      activeTableNo: tableNo.trim(),
      isBootstrapping: true,
      clearError: true,
      clearMessage: true,
    );

    await _loadPersistedCart();
    await fetchMenu();
    await fetchOrderHistory();

    state = state.copyWith(isBootstrapping: false);
  }

  Future<void> fetchMenu() async {
    state = state.copyWith(
      isLoadingMenu: true,
      clearError: true,
    );

    try {
      final response = await ApiCall.getJson(
        _menuPath,
        queryParameters: {
          'available_only': 'true',
          'page': 1,
          'limit': 200,
        },
      );

      final categories = response['categories'];
      final items = <MenuItemModel>[];

      if (categories is List) {
        for (final category in categories) {
          if (category is Map) {
            final categoryId = category['category_id']?.toString() ?? '';
            final categoryName =
                category['category_name']?.toString() ?? 'Other';

            final categoryItems = category['items'];

            if (categoryItems is List) {
              for (final item in categoryItems) {
                if (item is Map) {
                  final mapped = {
                    ...item,
                    'category_id': categoryId,
                    'category_name': categoryName,
                  };

                  items.add(
                    MenuItemModel.fromJson(
                      mapped.map((k, v) => MapEntry(k.toString(), v)),
                    ),
                  );
                }
              }
            }
          }
        }
      }

      state = state.copyWith(
        menuItems: items,
        isLoadingMenu: false,
        clearError: true,
      );
    } catch (e) {
      state = state.copyWith(
        isLoadingMenu: false,
        error: e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  Future<void> fetchOrderHistory() async {
    final auth = ref.read(authProvider);
    final waiterId = auth.staffId?.trim() ?? '';

    if (!auth.isAuthenticated) {
      state = state.copyWith(
        isLoadingHistory: false,
        error: 'Session expired. Please login again.',
      );
      return;
    }

    if (waiterId.isEmpty) {
      state = state.copyWith(
        isLoadingHistory: false,
        error: 'Waiter ID missing from session.',
      );
      return;
    }

    state = state.copyWith(
      isLoadingHistory: true,
      clearError: true,
    );

    try {
      final res = await ApiCall.getJson(
        _ordersPath,
        queryParameters: {
          'waiter_id': waiterId,
        },
      );

      final rawOrders = _extractOrdersList(res);
      final history = <OrderHistoryItem>[];

      for (final order in rawOrders) {
        if (order is Map) {
          history.add(
            OrderHistoryItem.fromJson(
              order.map((k, v) => MapEntry(k.toString(), v)),
            ),
          );
        }
      }

      state = state.copyWith(
        orderHistory: history,
        isLoadingHistory: false,
        clearError: true,
      );

      await _persistHistory();
    } catch (e) {
      state = state.copyWith(
        isLoadingHistory: false,
        error: e.toString().replaceFirst('Exception: ', ''),
      );
      await _loadHistory();
    }
  }

  List<dynamic> _extractOrdersList(Map<String, dynamic> res) {
    if (res['orders'] is List) return res['orders'] as List;
    if (res['data'] is List) return res['data'] as List;
    if (res['history'] is List) return res['history'] as List;
    if (res['results'] is List) return res['results'] as List;

    if (res['data'] is Map<String, dynamic>) {
      final data = res['data'] as Map<String, dynamic>;
      if (data['orders'] is List) return data['orders'] as List;
      if (data['history'] is List) return data['history'] as List;
      if (data['results'] is List) return data['results'] as List;
    }

    return const [];
  }

  void setSearchQuery(String value) {
    state = state.copyWith(searchQuery: value);
  }

  void setCategory(String? categoryId) {
  final cleanId = categoryId?.trim();

  if (cleanId == null || cleanId.isEmpty) {
    state = state.copyWith(clearSelectedCategory: true);
  } else {
    state = state.copyWith(selectedCategoryId: cleanId);
  }
}

  Future<void> loadExistingOrderToCart(OrderHistoryItem order) async {
  final tableId = order.tableId.trim();
  final tableNo = order.tableNo.trim();

  if (tableId.isEmpty || tableNo.isEmpty) {
    state = state.copyWith(error: 'Invalid table info for order');
    return;
  }

  final remaining =
      state.cartItems.where((e) => e.tableId.trim() != tableId).toList();

  final existingItems = order.items.map((item) {
    return item.copyWith(
      tableId: tableId,
      tableNo: tableNo,
    );
  }).toList();

  state = state.copyWith(
    activeTableId: tableId,
    activeTableNo: tableNo,
    cartItems: [...remaining, ...existingItems],
    clearError: true,
    clearMessage: true,
  );

  await _persistCart();
}

  Future<void> addToCart({
    required MenuItemModel item,
    required int quantity,
    required bool extra,
    required String remark,
  }) async {
    final tableId = state.activeTableId?.trim() ?? '';
    final tableNo = state.activeTableNo?.trim() ?? '';

    if (tableId.isEmpty || tableNo.isEmpty) {
      state = state.copyWith(error: 'No active table selected');
      return;
    }

    if (quantity <= 0) {
      state = state.copyWith(error: 'Quantity must be at least 1');
      return;
    }

    final normalizedRemark = remark.trim();
    final updated = [...state.cartItems];

    final index = updated.indexWhere((e) {
      return e.tableId == tableId &&
          e.menuItemId == item.id &&
          e.extra == extra &&
          e.remark.trim().toLowerCase() == normalizedRemark.toLowerCase();
    });

    if (index >= 0) {
      final current = updated[index];
      updated[index] = current.copyWith(quantity: current.quantity + quantity);
    } else {
      updated.add(
        OrderCartItem(
          menuItemId: item.id,
          itemCode: item.itemCode,
          name: item.name,
          categoryId: item.categoryId,
          categoryName: item.categoryName,
          unitPrice: item.price,
          quantity: quantity,
          extra: extra,
          remark: normalizedRemark,
          tableId: tableId,
          tableNo: tableNo,
          imageUrl: item.imageUrl,
        ),
      );
    }

    state = state.copyWith(
      cartItems: updated,
      message: '${item.name} added to cart',
      clearError: true,
    );

    await _persistCart();
  }

  Future<void> removeCartItem(OrderCartItem item) async {
    final updated = [...state.cartItems]..remove(item);
    state = state.copyWith(cartItems: updated, clearError: true);
    await _persistCart();
  }

  Future<void> increaseQty(OrderCartItem item) async {
    final updated = state.cartItems.map((e) {
      if (identical(e, item)) {
        return e.copyWith(quantity: e.quantity + 1);
      }
      return e;
    }).toList();

    state = state.copyWith(cartItems: updated, clearError: true);
    await _persistCart();
  }

  Future<void> decreaseQty(OrderCartItem item) async {
    final updated = <OrderCartItem>[];

    for (final e in state.cartItems) {
      if (identical(e, item)) {
        final nextQty = e.quantity - 1;
        if (nextQty > 0) {
          updated.add(e.copyWith(quantity: nextQty));
        }
      } else {
        updated.add(e);
      }
    }

    state = state.copyWith(cartItems: updated, clearError: true);
    await _persistCart();
  }

  Future<void> clearTableCart() async {
    final tableId = state.activeTableId?.trim() ?? '';
    if (tableId.isEmpty) return;

    final updated =
        state.cartItems.where((e) => e.tableId.trim() != tableId).toList();

    state = state.copyWith(
      cartItems: updated,
      clearError: true,
      clearMessage: true,
    );

    await _persistCart();
  }

  Future<bool> submitActiveTableOrder() async {
    final auth = ref.read(authProvider);
    final tableId = state.activeTableId?.trim() ?? '';
    final tableNo = state.activeTableNo?.trim() ?? '';
    final items = state.activeTableItems;

    if (!auth.isAuthenticated) {
      state = state.copyWith(error: 'Session expired. Please login again.');
      return false;
    }

    if (tableId.isEmpty) {
      state = state.copyWith(error: 'Table ID missing.');
      return false;
    }

    if (auth.staffId == null || auth.staffId!.trim().isEmpty) {
      state = state.copyWith(error: 'Waiter ID missing from session.');
      return false;
    }

    if (items.isEmpty) {
      state = state.copyWith(error: 'No items in cart for table $tableNo');
      return false;
    }

    state = state.copyWith(
      isSubmitting: true,
      clearError: true,
      clearMessage: true,
    );

    try {
    final payload = {
  'table_id': tableId,
  'waiter_id': auth.staffId,
  'items': items.map((e) => e.toBackendItem()).toList(),
};

      String? existingOrderId;

      for (final order in state.orderHistory) {
        if (order.tableId.trim() == tableId &&
            order.isActive &&
            order.orderId != null &&
            order.orderId!.trim().isNotEmpty) {
          existingOrderId = order.orderId!.trim();
          break;
        }
      }

      Map<String, dynamic> response;

      print('ORDER PAYLOAD: ${jsonEncode(payload)}');

if (existingOrderId != null) {
  response = await ApiCall.postJson(
    '$_ordersPath/$existingOrderId/items',
    payload,
  );
} else {
  response = await ApiCall.postJson(_ordersPath, payload);
}
print('ORDER RESPONSE: $response');
      final success = response['success'] != false;

      if (!success) {
        state = state.copyWith(
          isSubmitting: false,
          error: (response['message'] ?? 'Failed to submit order').toString(),
        );
        return false;
      }

      ref.read(tableProvider.notifier).markTableOccupied(tableId);

      String? orderId = existingOrderId;
      String? orderNumber;
      double total = state.activeTableTotal;

      if (response['order'] is Map) {
        final order = response['order'] as Map;
        orderId = order['id']?.toString() ?? orderId;
        orderNumber = order['order_number']?.toString();
        total = double.tryParse(
              order['total_amount']?.toString() ??
                  order['amount']?.toString() ??
                  '',
            ) ??
            total;
      }

      final historyEntry = OrderHistoryItem(
        orderId: orderId,
        orderNumber: orderNumber,
        tableId: tableId,
        tableNo: tableNo,
        total: total,
        time: DateTime.now().toIso8601String(),
        status: existingOrderId != null ? 'confirmed' : 'pending',
        items: items,
      );

      final remaining =
          state.cartItems.where((e) => e.tableId.trim() != tableId).toList();

      final oldHistory = state.orderHistory.where((order) {
  return order.orderId != orderId && order.tableId != tableId;
}).toList();

final newHistory = [historyEntry, ...oldHistory];

      state = state.copyWith(
        cartItems: remaining,
        orderHistory: newHistory,
        isSubmitting: false,
        message: existingOrderId != null
            ? 'Items added to existing order'
            : (response['message'] ?? 'Order submitted successfully')
                .toString(),
        clearError: true,
      );

      await _persistCart();
      await _persistHistory();

      return true;
    } catch (e) {
      state = state.copyWith(
        isSubmitting: false,
        error: e.toString().replaceFirst('Exception: ', ''),
      );
      return false;
    }
  }

 Future<bool> updateExistingOrderItems(String orderId) async {
  final cleanOrderId = orderId.trim();
  final tableId = state.activeTableId?.trim() ?? '';
  final tableNo = state.activeTableNo?.trim() ?? '';
  final items = state.activeTableItems;

  if (cleanOrderId.isEmpty) {
    state = state.copyWith(error: 'Order ID missing.');
    return false;
  }

  if (tableId.isEmpty) {
    state = state.copyWith(error: 'Table ID missing.');
    return false;
  }

  if (items.isEmpty) {
    state = state.copyWith(error: 'No items found to update.');
    return false;
  }

  state = state.copyWith(
    isSubmitting: true,
    clearError: true,
    clearMessage: true,
  );

  try {
    final payload = {
      'items': items.map((e) => e.toBackendItem()).toList(),
    };

    final response = await ApiCall.postJson(
      '$_ordersPath/$cleanOrderId/items',
      payload,
    );

    final success = response['success'] != false;

    if (!success) {
      state = state.copyWith(
        isSubmitting: false,
        error: (response['message'] ?? 'Failed to update order').toString(),
      );
      return false;
    }

    final oldOrder = state.orderHistory.firstWhere(
      (order) => order.orderId == cleanOrderId,
      orElse: () => OrderHistoryItem(
        orderId: cleanOrderId,
        orderNumber: null,
        tableId: tableId,
        tableNo: tableNo,
        total: 0,
        time: DateTime.now().toIso8601String(),
        status: 'confirmed',
        items: const [],
      ),
    );

    OrderHistoryItem updatedOrder;

    if (response['order'] is Map) {
      updatedOrder = OrderHistoryItem.fromJson(
        (response['order'] as Map).map(
          (k, v) => MapEntry(k.toString(), v),
        ),
      );
    } else {
      updatedOrder = OrderHistoryItem(
        orderId: cleanOrderId,
        orderNumber: oldOrder.orderNumber,
        tableId: tableId,
        tableNo: tableNo.isNotEmpty ? tableNo : oldOrder.tableNo,
        total: items.fold(0, (sum, item) => sum + item.lineTotal),
        time: DateTime.now().toIso8601String(),
        status: oldOrder.status ?? 'confirmed',
        items: items,
      );
    }

    final remainingCart = state.cartItems.where((item) {
      return item.tableId.trim() != tableId;
    }).toList();

    final oldHistory = state.orderHistory.where((order) {
      return order.orderId != cleanOrderId;
    }).toList();

    state = state.copyWith(
      cartItems: remainingCart,
      orderHistory: [updatedOrder, ...oldHistory],
      isSubmitting: false,
      message: (response['message'] ?? 'Order updated successfully').toString(),
      clearError: true,
    );

    await _persistCart();
    await _persistHistory();

    return true;
  } catch (e) {
    state = state.copyWith(
      isSubmitting: false,
      error: e.toString().replaceFirst('Exception: ', ''),
    );
    return false;
  }
}

Future<bool> cancelOrder(String orderId) async {
  final cleanOrderId = orderId.trim();

  if (cleanOrderId.isEmpty) {
    state = state.copyWith(error: 'Order ID missing.');
    return false;
  }

  final order = state.orderHistory.firstWhere(
    (e) => e.orderId == cleanOrderId,
    orElse: () => OrderHistoryItem(
      orderId: cleanOrderId,
      orderNumber: null,
      tableId: '',
      tableNo: '',
      total: 0,
      time: DateTime.now().toIso8601String(),
      status: 'pending',
      items: const [],
    ),
  );

  final orderTableId = order.tableId.trim();

  state = state.copyWith(
    isSubmitting: true,
    clearError: true,
    clearMessage: true,
  );

  try {
    final response = await ApiCall.putJson(
      '$_ordersPath/$cleanOrderId/status',
      {
        'status': 'cancelled',
      },
    );

    final success = response['success'] != false;

    if (!success) {
      state = state.copyWith(
        isSubmitting: false,
        error: (response['message'] ?? 'Failed to cancel order').toString(),
      );
      return false;
    }

    if (orderTableId.isNotEmpty) {
      ref.read(tableProvider.notifier).markTableAvailable(orderTableId);
    }

    final updatedHistory = state.orderHistory.where((order) {
      return order.orderId != cleanOrderId;
    }).toList();

    final updatedCart = state.cartItems.where((item) {
      return item.tableId.trim() != orderTableId;
    }).toList();

    state = state.copyWith(
      cartItems: updatedCart,
      orderHistory: updatedHistory,
      isSubmitting: false,
      message: 'Order cancelled successfully',
      clearError: true,
    );

    await _persistCart();
    await _persistHistory();

    return true;
  } catch (e) {
    state = state.copyWith(
      isSubmitting: false,
      error: e.toString().replaceFirst('Exception: ', ''),
    );
    return false;
  }
}

  Future<void> clearHistory() async {
    state = state.copyWith(orderHistory: []);
    await _persistHistory();
  }

  void clearStatus() {
    state = state.copyWith(clearError: true, clearMessage: true);
  }

  Future<void> _persistCart() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(state.cartItems.map((e) => e.toJson()).toList());
    await prefs.setString(_cartStorageKey, encoded);
  }

  Future<void> _loadPersistedCart() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_cartStorageKey);

    if (raw == null || raw.trim().isEmpty) {
      state = state.copyWith(cartItems: []);
      return;
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        state = state.copyWith(cartItems: []);
        return;
      }

      final items = decoded
          .whereType<Map>()
          .map(
            (e) => OrderCartItem.fromJson(
              e.map((k, v) => MapEntry(k.toString(), v)),
            ),
          )
          .toList();

      state = state.copyWith(cartItems: items);
    } catch (_) {
      state = state.copyWith(cartItems: []);
    }
  }

  Future<void> _persistHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded =
        jsonEncode(state.orderHistory.map((e) => e.toJson()).toList());
    await prefs.setString(_historyStorageKey, encoded);
  }

  Future<void> _loadHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_historyStorageKey);

    if (raw == null || raw.trim().isEmpty) {
      state = state.copyWith(orderHistory: []);
      return;
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        state = state.copyWith(orderHistory: []);
        return;
      }

      final history = decoded
          .whereType<Map>()
          .map(
            (e) => OrderHistoryItem.fromJson(
              e.map((k, v) => MapEntry(k.toString(), v)),
            ),
          )
          .toList();

      state = state.copyWith(orderHistory: history);
    } catch (_) {
      state = state.copyWith(orderHistory: []);
    }
  }
}