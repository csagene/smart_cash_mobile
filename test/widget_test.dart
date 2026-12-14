import 'package:flutter_test/flutter_test.dart';

import 'package:smart_cash_mobile/app.dart';

void main() {
  testWidgets('Home page shows the Smart Cash summary', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const App());
    await tester.pumpAndSettle();

    expect(find.text('Smart Cash'), findsOneWidget);
    expect(find.text('Resumo financeiro'), findsOneWidget);
    expect(find.text('Saldo disponível'), findsOneWidget);
    expect(find.textContaining('1250.75'), findsOneWidget);
  });
}
