import 'package:flutter_test/flutter_test.dart';
import 'package:smart_cash_mobile/app.dart';

void main() {
  testWidgets('Bank entry page shows Smart Cash banking onboarding options', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const App());
    await tester.pumpAndSettle();

    expect(find.text('BANCO SMART'), findsOneWidget);
    expect(find.text('Smart Cash'), findsOneWidget);
    expect(find.text('Ativar Conta FAE (1.º Acesso)'), findsOneWidget);
    expect(find.text('Agente de Suporte'), findsOneWidget);
    expect(find.text('Aprovar com OTP'), findsOneWidget);
  });
}
