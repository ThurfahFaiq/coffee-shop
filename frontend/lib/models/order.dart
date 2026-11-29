class OrderItem {
  const OrderItem({
    required this.productName,
    required this.quantity,
    required this.subtotal,
  });

  final String productName;
  final int quantity;
  final int subtotal;

  factory OrderItem.fromJson(Map<String, dynamic> json) {
    return OrderItem(
      productName: json['product_name']?.toString() ?? 'Produk',
      quantity: _toInt(json['quantity']),
      subtotal: _toInt(json['subtotal']),
    );
  }
}

class Order {
  const Order({
    required this.id,
    required this.code,
    required this.type,
    required this.status,
    required this.totalPrice,
    required this.items,
    this.paymentMethodCode,
    this.paymentStatus,
    this.paymentReference,
    this.tableNumber,
    this.customerName,
    this.notes,
    this.createdAt,
  });

  final int id;
  final String code;
  final String type;
  final String status;
  final int totalPrice;
  final List<OrderItem> items;
  final String? paymentMethodCode;
  final String? paymentStatus;
  final String? paymentReference;
  final String? tableNumber;
  final String? customerName;
  final String? notes;
  final DateTime? createdAt;

  factory Order.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    final items = rawItems is List
        ? rawItems
              .whereType<Map<String, dynamic>>()
              .map(OrderItem.fromJson)
              .toList()
        : <OrderItem>[];

    return Order(
      id: _toInt(json['id']),
      code: json['order_code']?.toString() ?? 'Pesanan',
      type: json['order_type']?.toString() ?? 'takeaway',
      status: json['status']?.toString() ?? 'menunggu',
      totalPrice: _toInt(json['total_price']),
      items: items,
      paymentMethodCode: json['payment_method_code']?.toString(),
      paymentStatus: json['payment_status']?.toString(),
      paymentReference: json['payment_reference']?.toString(),
      tableNumber: json['table_number']?.toString(),
      customerName: json['customer_name']?.toString(),
      notes: json['notes']?.toString(),
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
    );
  }
}

int _toInt(dynamic value) {
  if (value is num) return value.round();
  return num.tryParse(value?.toString() ?? '')?.round() ?? 0;
}
