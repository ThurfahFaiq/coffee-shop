import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/screens/home_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('customer can open profile from the home app bar', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'role': 'customer',
      'user_name': 'Ayu',
      'user_email': 'ayu@example.com',
    });

    await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
    await tester.tap(find.byTooltip('Profil'));
    await tester.pumpAndSettle();

    expect(find.text('Profil'), findsOneWidget);
    expect(find.text('ayu@example.com'), findsNWidgets(2));
  });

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
