import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/models/product.dart';
import 'package:frontend/screens/cart_screen.dart';
import 'package:frontend/services/cart_controller.dart';

void main() {
  testWidgets('checkout action lays out on a phone-width viewport', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final cart = CartController()
      ..add(
        Product(
          id: 1,
          categoryId: 1,
          name: 'Kopi Susu',
          description: null,
          price: 18000,
          imagePath: null,
          isAvailable: true,
          categoryName: 'Coffee',
        ),
      );
    addTearDown(cart.dispose);

    await tester.pumpWidget(MaterialApp(home: CartScreen(cart: cart)));

    expect(tester.takeException(), isNull);
    expect(find.text('Lanjut ke pembayaran'), findsOneWidget);
  });

  testWidgets('dine-in checkout requires a table number', (tester) async {
    final cart = CartController()
      ..add(
        Product(
          id: 1,
          categoryId: 1,
          name: 'Kopi Susu',
          description: null,
          price: 18000,
          imagePath: null,
          isAvailable: true,
          categoryName: 'Coffee',
        ),
      );
    addTearDown(cart.dispose);

    await tester.pumpWidget(MaterialApp(home: CartScreen(cart: cart)));
    await tester.tap(find.text('Dine-in'));
    await tester.pump();
    await tester.tap(find.text('Lanjut ke pembayaran'));
    await tester.pump();

    expect(find.text('Nomor meja wajib diisi untuk dine-in'), findsOneWidget);
  });
}
