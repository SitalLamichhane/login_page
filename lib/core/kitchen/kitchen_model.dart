enum KitchenStatus {
  pending,
  preparing,
  ready,
  completed,
}

KitchenStatus kitchenStatusFromString(String? value) {
  switch ((value ?? '').trim().toLowerCase()) {
    case 'pending':
      return KitchenStatus.pending;
    case 'preparing':
    case 'cooking':
    case 'in_progress':
      return KitchenStatus.preparing;
    case 'ready':
      return KitchenStatus.ready;
    case 'completed':
    case 'served':
      return KitchenStatus.completed;
    default:
      return KitchenStatus.pending;
  }
}

class KitchenOrderItem {
  final String id;
  final String name;
  final int quantity;
  final String? notes;

  const KitchenOrderItem({
    required this.id,
    required this.name,
    required this.quantity,
    this.notes,
  });

  factory KitchenOrderItem.fromJson(Map<String, dynamic> json) {
    return KitchenOrderItem(
      id: (json['id'] ?? json['_id'] ?? '').toString(),
      name: (json['name'] ??
              json['item_name'] ??
              json['menu_item_name'] ??
              json['menu_name'] ??
              json['product_name'] ??
              'Unknown Item')
          .toString(),
      quantity: int.tryParse((json['quantity'] ?? 1).toString()) ?? 1,
      notes: (json['notes'] ??
              json['note'] ??
              json['special_note'] ??
              json['special_instructions'])
          ?.toString(),
    );
  }
}

class KitchenOrder {
  final String id;
  final String orderNumber;
  final String? tableId;
  final String? tableNumber;
  final KitchenStatus status;
  final DateTime createdAt;
  final String? customerName;
  final String? customerPhone;
  final String? waiterName;
  final String? kitchenNotes;
  final String? specialInstructions;
  final List<KitchenOrderItem> orderItems;

  const KitchenOrder({
    required this.id,
    required this.orderNumber,
    required this.status,
    required this.createdAt,
    required this.orderItems,
    this.tableId,
    this.tableNumber,
    this.customerName,
    this.customerPhone,
    this.waiterName,
    this.kitchenNotes,
    this.specialInstructions,
  });

  factory KitchenOrder.fromJson(Map<String, dynamic> json) {
    final customer = json['customer'] is Map
        ? Map<String, dynamic>.from(json['customer'] as Map)
        : <String, dynamic>{};

    final rawItems =
    json['order_items'] ?? json['items'] ?? json['products'] ?? [];

final itemMap = <String, KitchenOrderItem>{};

if (rawItems is List) {
  for (final raw in rawItems.whereType<Map>()) {
    final map = Map<String, dynamic>.from(
      raw.map((key, value) => MapEntry(key.toString(), value)),
    );

    final item = KitchenOrderItem.fromJson(map);

    final key = (map['menu_item_id'] ??
            map['item_id'] ??
            map['id'] ??
            item.name)
        .toString()
        .trim();

    if (itemMap.containsKey(key)) {
      final old = itemMap[key]!;

      itemMap[key] = KitchenOrderItem(
        id: old.id,
        name: old.name,
        quantity: item.quantity,
        notes: item.notes ?? old.notes,
      );
    } else {
      itemMap[key] = item;
    }
  }
}

final List<KitchenOrderItem> items = itemMap.values.toList();
    final rawDate = (json['created_at'] ??
            json['createdAt'] ??
            json['time'] ??
            json['updated_at'] ??
            '')
        .toString();

    final createdAt = DateTime.tryParse(rawDate) ?? DateTime.now();

    return KitchenOrder(
      id: (json['id'] ?? json['_id'] ?? '').toString(),
      orderNumber: (json['order_number'] ??
              json['orderNo'] ??
              json['order_id'] ??
              'N/A')
          .toString(),
      tableId: json['table_id']?.toString(),
      tableNumber: (json['table_number'] ?? json['table_no'])?.toString(),
      status: kitchenStatusFromString(json['status']?.toString()),
      createdAt: createdAt,
      customerName: (json['customer_name'] ?? customer['name'])?.toString(),
      customerPhone: (json['customer_phone'] ?? customer['phone'])?.toString(),
      waiterName:
          (json['waiter_name'] ?? json['staff_name'] ?? json['user_name'])
              ?.toString(),
      kitchenNotes:
          (json['kitchen_notes'] ?? json['kitchen_note'])?.toString(),
      specialInstructions:
          (json['special_instructions'] ?? json['specialInstructions'])
              ?.toString(),
      orderItems: items,
    );
  }

  KitchenOrder copyWith({
    String? id,
    String? orderNumber,
    String? tableId,
    String? tableNumber,
    KitchenStatus? status,
    DateTime? createdAt,
    String? customerName,
    String? customerPhone,
    String? waiterName,
    String? kitchenNotes,
    String? specialInstructions,
    List<KitchenOrderItem>? orderItems,
  }) {
    return KitchenOrder(
      id: id ?? this.id,
      orderNumber: orderNumber ?? this.orderNumber,
      tableId: tableId ?? this.tableId,
      tableNumber: tableNumber ?? this.tableNumber,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      customerName: customerName ?? this.customerName,
      customerPhone: customerPhone ?? this.customerPhone,
      waiterName: waiterName ?? this.waiterName,
      kitchenNotes: kitchenNotes ?? this.kitchenNotes,
      specialInstructions: specialInstructions ?? this.specialInstructions,
      orderItems: orderItems ?? this.orderItems,
    );
  }
}