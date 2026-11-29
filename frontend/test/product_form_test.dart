import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/screens/add_product_screen.dart';

void main() {
  testWidgets('product form validates name and price, not the optional image', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: AddProductScreen()));

    await tester.drag(find.byType(ListView), const Offset(0, -600));
    await tester.pumpAndSettle();
    await tester.tap(find.text('SIMPAN PRODUK'));
    await tester.pump();

    expect(find.text('Nama produk wajib diisi'), findsOneWidget);
    expect(
      find.text('Masukkan harga berupa angka lebih dari 0'),
      findsOneWidget,
    );
    expect(
      find.text(
        'Foto produk opsional. Jika tidak memilih foto baru, foto lama tetap digunakan saat edit.',
      ),
      findsOneWidget,
    );
  });
}
