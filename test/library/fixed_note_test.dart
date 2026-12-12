import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workout_analyzer/features/library/presentation/library_cubit.dart';
import 'package:workout_analyzer/features/workout/domain/entities/workout_item.dart';
import 'package:workout_analyzer/features/workout/domain/logic/ai_export.dart';
import 'package:workout_analyzer/features/workout/presentation/pages/workout_item_detail_page.dart';
import 'package:workout_analyzer/features/workout/presentation/pages/workout_session_page.dart';
import '../helpers.dart';
import '../widgets/fakes.dart';
import 'exercise_picker_test.dart' show planOf;

final bench = exercise(id: 'e1', name: 'Panca piana con bilanciere', reps: [8, 8, 8]).copyWith(definitionId: 'seed.bench');
final squat = exercise(id: 'e2', name: 'Squat con bilanciere', reps: [5]).copyWith(definitionId: 'seed.squat');

LibraryCubit library(WidgetTester tester) => tester.element(find.byType(Scaffold).first).read<LibraryCubit>();

Future<void> pumpItem(WidgetTester tester, WorkoutItem item, {FakeLogRepository? logs}) async {
  usePhoneScreen(tester);
  final plan = planOf([bench, squat]);
  await pumpApp(tester, WorkoutItemDetailPage(item: item, planId: 'p1', sessionId: 's1', itemIndex: 0),
      plans: FakePlanRepository([plan]), logs: logs ?? FakeLogRepository([]));
}

Future<void> writeNote(WidgetTester tester, String text, {Finder? add}) async {
  final target = add ?? find.byKey(const Key('note-add'));
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
  await tester.enterText(find.byKey(const Key('note-field')), text);
  await tester.ensureVisible(find.byKey(const Key('note-save')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('note-save')));
  await tester.pumpAndSettle();
  await tester.drag(find.byType(ListView).first, const Offset(0, 3000));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('"+ Nota fissa" → scrivi → Salva: la nota resta in cima e vale per l\'esercizio', (tester) async {
    await pumpItem(tester, WorkoutItem.single(exercise: bench));
    expect(find.byKey(const Key('note-box')), findsNothing);

    await writeNote(tester, '  Sedile tacca 4\n\n\nPresa larga  ');
    expect(find.text('Sedile tacca 4\n\nPresa larga'), findsOneWidget);
    expect(find.text('Nota salvata'), findsOneWidget);
    expect(library(tester).state.byId['seed.bench']!.note, 'Sedile tacca 4\n\nPresa larga');

    // Modifica sul posto; Annulla non cambia nulla.
    await tester.tap(find.byKey(const Key('note-box')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('note-field')), 'altro');
    await tester.tap(find.text('Annulla'));
    await tester.pumpAndSettle();
    expect(library(tester).state.byId['seed.bench']!.note, 'Sedile tacca 4\n\nPresa larga');
  });

  testWidgets('svuotare e salvare elimina la nota, con Annulla', (tester) async {
    await pumpItem(tester, WorkoutItem.single(exercise: bench));
    await writeNote(tester, 'Sedile 4');
    await writeNote(tester, '', add: find.byKey(const Key('note-box')));
    expect(find.byKey(const Key('note-add')), findsOneWidget);
    expect(find.text('Nota eliminata'), findsOneWidget);
    await tester.tap(find.text('Annulla'));
    await tester.pumpAndSettle();
    expect(find.text('Sedile 4'), findsOneWidget);
  });

  testWidgets("la nota dell'ultima volta si rende fissa con un tocco, annullabile", (tester) async {
    final logs = FakeLogRepository([
      log(DateTime(2026, 12, 10), [(8, 60, null)], name: bench.name, note: 'spalla fastidiosa')
          .copyWith(definitionId: 'seed.bench', exerciseId: 'e1'),
    ]);
    await pumpItem(tester, WorkoutItem.single(exercise: bench), logs: logs);
    expect(find.text('L’ultima volta (10/12): «spalla fastidiosa»'), findsOneWidget);
    // Lo storico mostra la nota della seduta.
    final list = find.byType(ListView).first;
    await tester.dragUntilVisible(find.textContaining('“spalla fastidiosa”'), list, const Offset(0, -200));
    await tester.drag(list, const Offset(0, 3000));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('note-make-fixed')));
    await tester.pumpAndSettle();
    expect(library(tester).state.byId['seed.bench']!.note, 'spalla fastidiosa');
    expect(find.textContaining('L’ultima volta'), findsNothing, reason: 'già nella nota fissa');

    await tester.tap(find.text('Annulla'));
    await tester.pumpAndSettle();
    expect(library(tester).state.byId['seed.bench']!.note, isNull);
    expect(find.textContaining('L’ultima volta'), findsOneWidget);
  });

  testWidgets('superserie: nota e indicazioni per ciascun esercizio', (tester) async {
    await pumpItem(tester, WorkoutItem.superset(exercises: [bench, squat.copyWith(description: 'Scendi sotto il parallelo')]));
    expect(find.byKey(const Key('note-add')), findsNWidgets(2));
    expect(find.text('Indicazioni scheda'), findsOneWidget);
    expect(find.text('Scendi sotto il parallelo'), findsOneWidget);
    await writeNote(tester, 'Cavo altezza 7', add: find.byKey(const Key('note-add')).last);
    expect(library(tester).state.byId['seed.squat']!.note, 'Cavo altezza 7');
  });

  testWidgets('uscire con una nota non salvata chiede conferma', (tester) async {
    await pumpItem(tester, WorkoutItem.single(exercise: bench));
    await tester.tap(find.byKey(const Key('note-add')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('note-field')), 'bozza');
    await tester.pump();
    await tester.tap(find.byTooltip('Back').evaluate().isEmpty ? find.byIcon(Icons.arrow_back) : find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Esci senza salvare'), findsOneWidget);
  });

  testWidgets('la lista della seduta mostra la prima riga della nota', (tester) async {
    usePhoneScreen(tester);
    final plan = planOf([bench, squat]);
    await pumpApp(tester, WorkoutSessionPage(session: plan.sessions.single, planId: 'p1'),
        plans: FakePlanRepository([plan]), logs: FakeLogRepository([]));
    final cubit = library(tester);
    await cubit.update(cubit.state.byId['seed.bench']!.copyWith(note: 'Sedile tacca 4\nPresa larga'));
    await tester.pumpAndSettle();
    expect(find.text('Sedile tacca 4'), findsOneWidget);
    expect(find.text('Presa larga'), findsNothing);
  });

  test("export per l'AI: nota fissa accanto all'esercizio", () {
    final text = buildAiExport(
      plans: [planOf([bench])],
      logs: const [],
      weeks: 4,
      now: DateTime(2026, 12, 12),
      definitions: {
        'seed.bench': testCatalog.first.copyWith(note: 'Spalla sinistra delicata\nPresa stretta'),
      },
    );
    expect(text, contains('nota fissa: Spalla sinistra delicata / Presa stretta'));
  });
}
