import 'package:flutter_test/flutter_test.dart';
import 'package:smart_cash_mobile/app.dart';

void main() {
  testWidgets('Welcome page shows Smart Cash entry options', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const App());
    await tester.pumpAndSettle();

    expect(find.text('Smart Cash'), findsOneWidget);
    expect(find.text('Sou Funcionário Público (FAE)'), findsOneWidget);
    expect(find.text('Sou Agente de Suporte'), findsOneWidget);
    expect(find.text('Aprovar Pedido (Link Seguro + OTP)'), findsOneWidget);
  });
}
