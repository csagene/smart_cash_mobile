import 'package:flutter_test/flutter_test.dart';
import 'package:smart_cash_mobile/app.dart';

void main() {
  testWidgets('Bank entry page shows direct FAE NUIT + Face SCVD login', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const App());
    await tester.pumpAndSettle();

    expect(find.text('BANCO SMART'), findsOneWidget);
    expect(find.text('Smart Cash'), findsOneWidget);
    expect(find.text('Acesso Direto FAE (NUIT + Face)'), findsOneWidget);
    expect(find.text('Entrar com Face (SCVD)'), findsOneWidget);
    expect(find.text('Modo Agente'), findsOneWidget);
    expect(find.text('Aprovar OTP'), findsOneWidget);
  });
}
