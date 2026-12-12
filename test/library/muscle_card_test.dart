import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../helpers.dart';
import '../widgets/fakes.dart';

void main() {
  testWidgets('Analisi: serie per muscolo, dettaglio e "Completa" verso gli esercizi senza muscolo', (tester) async {
    usePhoneScreen(tester);
    final today = DateTime.now();
    DateTime daysAgo(int d) => DateTime(today.year, today.month, today.day).subtract(Duration(days: d));
    final logs = FakeLogRepository([
      // Collegato per nome a "Panca piana con bilanciere" (Petto) del catalogo di test.
      log(daysAgo(8), [(8, 60, null), (8, 60, null), (8, 60, null)], id: 'a', name: 'Panca piana con bilanciere'),
      // Esercizio nuovo, senza muscolo.
      log(daysAgo(8), [(10, 0, null), (10, 0, null)], id: 'b', name: 'Esercizio misterioso'),
    ]);
    await pumpRouter(tester, '/analytics', plans: FakePlanRepository([]), logs: logs);

    final card = find.text('Serie a settimana per muscolo');
    await tester.scrollUntilVisible(card, 200);
    expect(find.text('Petto'), findsOneWidget);
    expect(find.text('Senza muscolo indicato: 2 serie'), findsOneWidget);

    await tester.ensureVisible(find.text('Petto'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Petto'));
    await tester.pumpAndSettle();
    expect(find.text('Esercizi che contribuiscono (media a settimana)'), findsOneWidget);
    expect(find.text('Panca piana con bilanciere'), findsWidgets);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Completa ›'));
    await tester.tap(find.text('Completa ›'));
    await tester.pumpAndSettle();
    expect(find.text('Esercizio misterioso'), findsOneWidget);
    expect(find.text('Panca piana con bilanciere'), findsNothing);
    final chip = tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Senza muscolo'));
    expect(chip.selected, isTrue);
  });
}
