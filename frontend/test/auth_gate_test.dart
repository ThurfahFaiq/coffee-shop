import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/screens/auth_gate.dart';
import 'package:frontend/screens/home_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;

void main() {
  testWidgets('restores a valid customer session after app startup', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'token': 'valid-token',
      'role': 'customer',
    });

    await tester.pumpWidget(
      MaterialApp(
        home: AuthGate(
          sessionCheck: () async => http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'id': 5,
                'name': 'Ayu',
                'email': 'customer@example.com',
                'role': 'customer',
              },
            }),
            200,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(
      (await SharedPreferences.getInstance()).getString('role'),
      'customer',
    );
  });

  testWidgets('clears an expired session and returns to login', (tester) async {
    SharedPreferences.setMockInitialValues({
      'token': 'expired-token',
      'role': 'admin',
    });

    await tester.pumpWidget(
      MaterialApp(
        home: AuthGate(
          sessionCheck: () async => http.Response(
            jsonEncode({'success': false, 'message': 'Token expired'}),
            401,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Senang melihatmu\nkembali.'), findsOneWidget);
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getString('token'), isNull);
    expect(preferences.getString('role'), isNull);
  });
}
