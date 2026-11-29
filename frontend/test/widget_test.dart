import 'package:flutter_test/flutter_test.dart';

import 'package:frontend/main.dart';

void main() {
  testWidgets('shows the login screen', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('Selamat Datang!'), findsOneWidget);
    expect(find.text('LOGIN'), findsOneWidget);
  });
}
