import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/models/product.dart';
import 'package:frontend/services/cart_controller.dart';

Product _product({int id = 1, int price = 12000}) {
  return Product(
    id: id,
    categoryId: 1,
    name: 'Kopi Susu',
    description: null,
    price: price,
    imagePath: null,
    isAvailable: true,
    categoryName: 'Coffee',
  );
}

void main() {
  test('adding the same product increases its quantity and total', () {
    final cart = CartController();
    final product = _product();

    cart.add(product);
    cart.add(product);

    expect(cart.itemCount, 2);
    expect(cart.items.single.quantity, 2);
    expect(cart.totalPrice, 24000);
  });

  test('decrementing the last unit removes the product', () {
    final cart = CartController();
    final product = _product();

    cart.add(product);
    cart.decrement(product);

    expect(cart.items, isEmpty);
    expect(cart.totalPrice, 0);
  });
}
