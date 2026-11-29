import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/screens/home_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('customer can open the cart from bottom navigation', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'role': 'customer'});

    await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
    await tester.tap(find.text('Keranjang').last);
    await tester.pump();

    expect(find.text('Keranjang masih kosong'), findsOneWidget);
  });
}
