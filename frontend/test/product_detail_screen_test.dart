import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/models/product.dart';
import 'package:frontend/screens/product_detail_screen.dart';
import 'package:frontend/theme/app_theme.dart';

void main() {
  testWidgets('shows product information and adds an available item', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var addCount = 0;
    final product = Product(
      id: 1,
      categoryId: 1,
      name: 'Espresso',
      description: 'Kopi pekat dengan karakter kuat.',
      price: 18000,
      imagePath: null,
      isAvailable: true,
      categoryName: 'Coffee',
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: ProductDetailScreen(
          product: product,
          showAddToCart: true,
          onAddToCart: () => addCount++,
        ),
      ),
    );

    expect(find.text('Espresso'), findsOneWidget);
    expect(find.text('Kopi pekat dengan karakter kuat.'), findsOneWidget);
    expect(find.text('Tersedia'), findsOneWidget);
    await tester.tap(find.textContaining('Tambah ke keranjang'));

    expect(addCount, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows unavailable state and disables adding to cart', (
    tester,
  ) async {
    final product = Product(
      id: 2,
      categoryId: 1,
      name: 'Latte',
      description: null,
      price: 26000,
      imagePath: null,
      isAvailable: false,
      categoryName: 'Coffee',
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: ProductDetailScreen(product: product, showAddToCart: true),
      ),
    );

    final button = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(button.onPressed, isNull);
    expect(find.text('Menu sedang habis'), findsOneWidget);
  });
}
