import 'package:flutter_test/flutter_test.dart';
import 'package:smart_cash_mobile/app.dart';

void main() {
  testWidgets('Bank entry page shows centered Step 1 NUIT screen with copyright', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const App());
    await tester.pumpAndSettle();

    expect(find.text('BANCO SMART'), findsOneWidget);
    expect(find.text('Smart Cash'), findsOneWidget);
    expect(find.text('1. NUIT'), findsOneWidget);
    expect(find.text('2. Reconhecimento Facial'), findsOneWidget);
    expect(find.text('Continuar'), findsOneWidget);
    expect(find.text('© 2026 Banco Smart • Todos os direitos reservados'), findsOneWidget);
  });
}
