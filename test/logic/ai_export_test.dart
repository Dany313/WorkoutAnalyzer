import 'package:flutter_test/flutter_test.dart';
import 'package:workout_analyzer/features/workout/domain/entities/workout_item.dart';
import 'package:workout_analyzer/features/workout/domain/entities/workout_plan.dart';
import 'package:workout_analyzer/features/workout/domain/entities/workout_session.dart';
import 'package:workout_analyzer/features/workout/domain/logic/ai_export.dart';
import '../helpers.dart';

void main() {
  final plan = WorkoutPlan(id: 'p1', name: 'Forza', sessions: [
    WorkoutSession(id: 's1', name: 'Giorno A', items: [
      WorkoutItem.single(exercise: exercise()),
      WorkoutItem.superset(exercises: [
        exercise(id: 'c', name: 'Croci', reps: [12, 12, 10], rest: 60),
        exercise(id: 'd', name: 'Push down', reps: [12], rest: 60),
      ]),
    ]),
  ]);

  test('contiene istruzioni, scheda, diario e riepilogo', () {
    final text = buildAiExport(
      plans: [plan],
      logs: [
        log(DateTime(2026, 11, 30), [(8, 80, 8), (7, 80, 9.5)], note: 'spalla ok'),
        log(DateTime(2026, 12, 2), [(8, 82.5, null)]),
      ],
      weeks: 4,
      now: DateTime(2026, 12, 2),
      planId: 'p1',
    );

    expect(text, contains('Sei un personal trainer'));
    expect(text, contains('Schede: Forza'));
    expect(text, contains('Panca piana: 4×8, recupero 90 s'));
    expect(text, contains('Superserie: Croci: 3 serie da 12/12/10 rip, recupero 60 s + Push down: 1×12'));
    expect(text, contains('**lun 30/11/2026**'));
    expect(text, contains('8×80 kg (RPE 8) · 7×80 kg (RPE 9.5) — recupero 90 s — nota: spalla ok'));
    expect(text, contains('Panca piana: 2 sedute, massimale stimato 101.3 → 104.5 kg (+3.1%)'));
    expect(text, contains('RPE medio 8.8'));
  });

  test('senza dati produce comunque un testo utilizzabile', () {
    final text = buildAiExport(plans: [plan], logs: [], weeks: 8, now: DateTime(2026, 12, 2));
    expect(text, contains('Schede: tutte'));
    expect(text, contains('Nessun allenamento registrato nel periodo.'));
  });
}
