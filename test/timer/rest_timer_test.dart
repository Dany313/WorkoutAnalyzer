import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workout_analyzer/features/timer/rest_timer_cubit.dart';
import 'package:workout_analyzer/features/timer/rest_timer_platform.dart';
import 'package:workout_analyzer/features/workout/domain/entities/workout_item.dart';
import 'package:workout_analyzer/features/workout/domain/entities/workout_plan.dart';
import 'package:workout_analyzer/features/workout/domain/entities/workout_session.dart';
import 'package:workout_analyzer/features/workout/presentation/pages/workout_item_detail_page.dart';
import '../helpers.dart';
import '../widgets/fakes.dart';

void main() {
  group('RestTimerCubit', () {
    late DateTime now;
    late FakeTimerPlatform platform;
    late RestTimerCubit cubit;

    setUp(() {
      now = DateTime(2026, 12, 12, 10);
      platform = FakeTimerPlatform();
      cubit = RestTimerCubit(platform: platform, clock: () => now, isForeground: () => true);
    });
    tearDown(() => cubit.close());

    test('conto alla rovescia, notifica programmata e avviso a fine recupero', () {
      cubit.start('panca', 'Panca piana', 90);
      expect(platform.permissionRequests, 1);
      expect(platform.scheduled[alarmIdFor('panca')], now.add(const Duration(seconds: 90)));

      now = now.add(const Duration(seconds: 30));
      cubit.tick();
      expect(cubit.state.timerFor('panca')!.remainingSeconds(cubit.state.now), 60);
      expect(platform.alerts, 0);

      now = now.add(const Duration(seconds: 60));
      cubit.tick();
      cubit.tick();
      expect(cubit.state.timerFor('panca')!.isFinished(cubit.state.now), isTrue);
      expect(platform.alerts, 1, reason: 'un solo avviso');

      now = now.add(RestTimerCubit.finishedVisibleFor);
      cubit.tick();
      expect(cubit.state.timers, isEmpty, reason: 'dopo un minuto sparisce');
    });

    test('i timer di esercizi diversi sono indipendenti', () {
      cubit.start('panca', 'Panca piana', 90);
      now = now.add(const Duration(seconds: 20));
      cubit.start('squat', 'Squat', 120);
      cubit.adjust('squat', 15);
      cubit.stop('panca');

      expect(cubit.state.timers.keys, ['squat']);
      expect(cubit.state.timerFor('squat')!.remainingSeconds(now), 135);
      expect(platform.scheduled.keys, [alarmIdFor('squat')], reason: 'fermare la panca non tocca lo squat');
    });

    test('riavviare lo stesso esercizio riparte da capo; −15 non va sotto zero', () {
      cubit.start('panca', 'Panca piana', 90);
      now = now.add(const Duration(seconds: 80));
      cubit.adjust('panca', -15);
      expect(cubit.state.timerFor('panca')!.remainingSeconds(now), 1);
      cubit.start('panca', 'Panca piana', 90);
      expect(cubit.state.timerFor('panca')!.remainingSeconds(now), 90);
      expect(platform.permissionRequests, 1, reason: 'il permesso si chiede una volta');
    });

    test('in background niente vibrazione in app (c’è la notifica)', () {
      final bg = RestTimerCubit(platform: platform, clock: () => now, isForeground: () => false);
      addTearDown(bg.close);
      bg.start('panca', 'Panca piana', 10);
      now = now.add(const Duration(seconds: 11));
      bg.tick();
      expect(platform.alerts, 0);
    });

    test('la barra mostra solo i timer di esercizi non sullo schermo', () {
      cubit.start('panca', 'Panca piana', 90);
      cubit.start('squat', 'Squat', 60);
      cubit.setOnScreen('panca', true);
      expect(cubit.state.barTimers.map((t) => t.exerciseId), ['squat']);
    });
  });

  testWidgets('il timer resta attivo tornando indietro e compare nella barra', (tester) async {
    usePhoneScreen(tester);
    final bench = exercise(id: 'ex1', reps: [8, 8, 8], weight: 60);
    final session = WorkoutSession(id: 's1', name: 'Giorno A', items: [WorkoutItem.single(exercise: bench)]);
    final plan = WorkoutPlan(id: 'p1', name: 'Forza', sessions: [session]);
    final timers = RestTimerCubit(platform: FakeTimerPlatform(), isForeground: () => true);

    await pumpApp(
      tester,
      Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => WorkoutItemDetailPage(
                    item: session.items.first, planId: 'p1', sessionId: 's1', itemIndex: 0),
              )),
              child: const Text('apri'),
            ),
          ),
        ),
      ),
      plans: FakePlanRepository([plan]),
      logs: FakeLogRepository(),
      timers: timers,
    );

    await tester.tap(find.text('apri'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Avvia recupero 1:30'));
    await tester.pump();
    expect(find.text('1:30'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    // Fuori dalla pagina il timer è nella barra in basso.
    expect(find.text('Panca piana'), findsOneWidget);
    expect(timers.state.timerFor('ex1'), isNotNull);

    timers.stop('ex1');
    await tester.pumpAndSettle();
    expect(find.text('Panca piana'), findsNothing);
  });
}
