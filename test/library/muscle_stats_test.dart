import 'package:flutter_test/flutter_test.dart';
import 'package:workout_analyzer/features/library/domain/exercise_definition.dart';
import 'package:workout_analyzer/features/library/domain/muscle_stats.dart';
import 'package:workout_analyzer/features/workout/domain/entities/workout_log.dart';
import '../helpers.dart';

const bench = ExerciseDefinition(
    id: 'bench', name: 'Panca', primaryMuscle: MuscleGroup.petto, secondaryMuscles: [MuscleGroup.tricipiti]);
const fly = ExerciseDefinition(id: 'fly', name: 'Croci', primaryMuscle: MuscleGroup.petto);
const pushdown = ExerciseDefinition(id: 'pd', name: 'Push down', primaryMuscle: MuscleGroup.tricipiti);
const mystery = ExerciseDefinition(id: 'x', name: 'Boh', isCustom: true);
final defs = {for (final d in [bench, fly, pushdown, mystery]) d.id: d};

// Sabato 12 dicembre 2026: la settimana in corso parte lunedì 7.
final now = DateTime(2026, 12, 12);

WorkoutLog sets(DateTime day, ExerciseDefinition d, int n) =>
    log(day, [for (var i = 0; i < n; i++) (8, 50, null)], id: '${d.id}-$day', name: d.name).copyWith(definitionId: d.id);

void main() {
  test('1 per il principale, 0,5 per i secondari, media sulle settimane complete', () {
    final logs = [
      sets(DateTime(2026, 11, 16), bench, 4), // 3 settimane complete: 16/11, 23/11, 30/11
      sets(DateTime(2026, 11, 23), bench, 4),
      sets(DateTime(2026, 11, 30), bench, 4),
      sets(DateTime(2026, 12, 1), fly, 3),
      sets(DateTime(2026, 12, 2), pushdown, 3),
      sets(DateTime(2026, 12, 8), bench, 5), // settimana in corso
    ];
    final v = muscleVolume(logs, defs, weeks: 4, now: now);
    expect(v.completeWeeks, 3);
    final petto = v.muscles.firstWhere((m) => m.muscle == MuscleGroup.petto);
    expect(petto.average, 5); // (12 + 3) / 3
    expect(petto.thisWeek, 5);
    expect(petto.exercises, [('Panca', 4.0), ('Croci', 1.0)]);
    final tricipiti = v.muscles.firstWhere((m) => m.muscle == MuscleGroup.tricipiti);
    expect(tricipiti.average, 3); // (12 × 0,5 + 3) / 3
    expect(tricipiti.thisWeek, 2.5);
    expect(v.muscles.map((m) => m.muscle), [MuscleGroup.petto, MuscleGroup.tricipiti]);
  });

  test('chi ha iniziato da poco: la media parte dalla prima settimana con allenamenti', () {
    final v = muscleVolume([sets(DateTime(2026, 12, 1), fly, 6)], defs, weeks: 12, now: now);
    expect(v.completeWeeks, 1);
    expect(v.muscles.single.average, 6);
  });

  test('solo la settimana in corso: niente media, si ordina per questa settimana', () {
    final v = muscleVolume([sets(DateTime(2026, 12, 8), fly, 2), sets(DateTime(2026, 12, 9), pushdown, 4)], defs,
        weeks: 4, now: now);
    expect(v.completeWeeks, 0);
    expect(v.muscles.map((m) => (m.muscle, m.thisWeek)), [(MuscleGroup.tricipiti, 4.0), (MuscleGroup.petto, 2.0)]);
  });

  test('esercizi senza muscolo o non collegati vanno in "Senza muscolo indicato"', () {
    final unlinked = log(DateTime(2026, 11, 30), [(8, 50, null), (8, 50, null)], name: 'Vecchio');
    final v = muscleVolume([sets(DateTime(2026, 11, 30), mystery, 4), unlinked], defs, weeks: 4, now: now);
    expect(v.muscles, isEmpty);
    expect(v.withoutMuscle, 6);
    expect(v.isEmpty, isFalse);
  });

  test('fuori dal periodo non conta', () {
    final v = muscleVolume([sets(DateTime(2026, 9, 1), fly, 6)], defs, weeks: 4, now: now);
    expect(v.isEmpty, isTrue);
  });
}
