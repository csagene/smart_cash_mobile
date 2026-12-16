import 'package:flutter_test/flutter_test.dart';
import 'package:smart_cash_mobile/app.dart';

void main() {
  testWidgets('Bank entry page shows clean Navy & Gold login screen', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const App());
    await tester.pumpAndSettle();

    expect(find.text('BANCO SMART'), findsOneWidget);
    expect(find.text('Smart Cash'), findsOneWidget);
    expect(find.text('Entrar na sua Conta'), findsOneWidget);
    expect(find.text('1.º Acesso — Ativar Conta FAE (SCVD)'), findsOneWidget);
    expect(find.text('Modo Agente'), findsOneWidget);
    expect(find.text('Aprovar OTP'), findsOneWidget);
  });
}
