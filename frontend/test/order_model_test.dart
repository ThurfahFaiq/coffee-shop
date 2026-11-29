import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/models/order.dart';

void main() {
  test('parses order totals and item values returned as numeric strings', () {
    final order = Order.fromJson({
      'id': 12,
      'order_code': 'CF-20261130-012',
      'order_type': 'dine_in',
      'table_number': 4,
      'status': 'menunggu',
      'total_price': '36000.00',
      'created_at': '2026-11-30T00:00:00.000Z',
      'items': [
        {'product_name': 'Kopi Susu', 'quantity': '2', 'subtotal': '36000.00'},
      ],
    });

    expect(order.totalPrice, 36000);
    expect(order.tableNumber, '4');
    expect(order.items.single.quantity, 2);
    expect(order.items.single.subtotal, 36000);
  });
}
