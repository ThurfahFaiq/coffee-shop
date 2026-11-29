import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/models/payment_method.dart';
import 'package:frontend/screens/payment_screen.dart';

void main() {
  test('provides all four requested demo payment methods', () {
    expect(
      PaymentMethodOption.options.map((method) => method.code),
      containsAll(['qris_demo', 'bca_demo', 'card_demo', 'cash_demo']),
    );
  });

  testWidgets('QRIS screen clearly identifies a non-scannable demo', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: PaymentScreen(
          orderId: 7,
          orderCode: 'CF-20261130-007',
          totalPrice: 24000,
          paymentMethodCode: 'qris_demo',
        ),
      ),
    );

    expect(find.text('MODE SIMULASI'), findsOneWidget);
    expect(find.text('KODE DEMO · TIDAK DAPAT DIPINDAI'), findsOneWidget);
    expect(find.text('Simulasikan pembayaran berhasil'), findsOneWidget);
  });
}
