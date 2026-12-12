import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workout_analyzer/features/workout/domain/entities/workout_item.dart';
import 'package:workout_analyzer/features/workout/domain/entities/workout_plan.dart';
import 'package:workout_analyzer/features/workout/domain/entities/workout_session.dart';
import 'package:workout_analyzer/features/workout/presentation/pages/analytics_page.dart';
import '../helpers.dart';
import 'fakes.dart';

void main() {
  final plan = WorkoutPlan(id: 'p1', name: 'Forza', sessions: [
    WorkoutSession(id: 's1', name: 'Giorno A', items: [WorkoutItem.single(exercise: exercise())]),
  ]);

  testWidgets('senza dati mostra lo stato vuoto e disattiva la copia', (tester) async {
    usePhoneScreen(tester);
    await pumpApp(tester, const AnalyticsPage(), plans: FakePlanRepository([plan]), logs: FakeLogRepository());
    expect(find.text('Nessun allenamento nel periodo'), findsOneWidget);
    final button = tester.widget<ElevatedButton>(find.widgetWithText(ElevatedButton, 'Copia per l’AI'));
    expect(button.onPressed, isNull);
  });

  testWidgets('con dati mostra grafici, esercizi e copia il testo per l’AI', (tester) async {
    usePhoneScreen(tester);
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String;
      return null;
    });

    final now = DateTime.now();
    DateTime daysAgo(int d) {
      final x = now.subtract(Duration(days: d));
      return DateTime(x.year, x.month, x.day);
    }

    final logs = FakeLogRepository([
      for (var i = 0; i < 6; i++) log(daysAgo(35 - i * 7), [(8, 70.0 + i * 2.5, 8), (8, 70.0 + i * 2.5, 9)]),
      for (var i = 0; i < 5; i++) log(daysAgo(34 - i * 7), [(12, 0, null)], name: 'Trazioni a corpo libero con nome lungo'),
    ]);
    await pumpApp(tester, const AnalyticsPage(), plans: FakePlanRepository([plan]), logs: logs);

    expect(find.text('Allenamenti a settimana'), findsOneWidget);
    expect(find.text('Volume a settimana'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Panca piana'), 200);
    expect(find.text('+17.9%'), findsOneWidget);

    await tester.ensureVisible(find.text('Panca piana'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Panca piana'));
    await tester.pumpAndSettle();
    expect(find.text('Forza'), findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    final copyButton = find.widgetWithText(ElevatedButton, 'Copia per l’AI');
    await tester.scrollUntilVisible(copyButton, 200);
    await tester.ensureVisible(copyButton);
    await tester.pumpAndSettle();
    await tester.tap(copyButton);
    await tester.pump();
    expect(copied, contains('Sei un personal trainer'));
    expect(copied, contains('Panca piana'));
    expect(find.textContaining('Copiato!'), findsOneWidget);
  });
}
