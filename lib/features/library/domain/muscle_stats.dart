import '../../workout/domain/entities/workout_log.dart';
import '../../workout/domain/logic/log_queries.dart';
import '../../workout/domain/logic/workout_stats.dart';
import 'exercise_definition.dart';

/// Fascia indicativa di serie settimanali per l'ipertrofia (solo come riferimento).
const hypertrophyBand = (10, 20);

class MuscleSets {
  final MuscleGroup muscle;

  /// Media di serie a settimana nelle settimane complete.
  final double average;

  /// Serie nella settimana in corso.
  final double thisWeek;

  /// Contributo di ogni esercizio (nome → media settimanale), dal più alto.
  final List<(String, double)> exercises;

  const MuscleSets(this.muscle, this.average, this.thisWeek, this.exercises);
}

class MuscleVolume {
  /// Muscoli con almeno una serie, dal più allenato.
  final List<MuscleSets> muscles;

  /// Settimane complete usate per la media (0 = solo la settimana in corso).
  final int completeWeeks;

  /// Media settimanale delle serie di esercizi senza muscolo indicato.
  final double withoutMuscle;

  const MuscleVolume(this.muscles, this.completeWeeks, this.withoutMuscle);

  bool get isEmpty => muscles.isEmpty && withoutMuscle == 0;
}

/// Serie a settimana per muscolo (FR-04 §6.6). Ogni serie registrata vale 1
/// per il muscolo principale e 0,5 per ciascun secondario.
///
/// [logs] sono già filtrati per scheda e periodo. La media usa solo le
/// settimane complete, a partire dalla prima con allenamenti (chi ha appena
/// iniziato non vede medie annacquate); la settimana in corso è a parte.
MuscleVolume muscleVolume(
  Iterable<WorkoutLog> logs,
  Map<String, ExerciseDefinition> definitions, {
  required int weeks,
  required DateTime now,
}) {
  final current = weekStart(now);
  final periodStart = current.subtract(Duration(days: 7 * (weeks - 1)));
  final inPeriod = logs.where((l) => !l.date.isBefore(periodStart)).toList()..sort(compareLogs);
  if (inPeriod.isEmpty) return const MuscleVolume([], 0, 0);

  final firstWeek = weekStart(inPeriod.first.date);
  final completeWeeks = current.difference(firstWeek).inDays ~/ 7;

  final past = <MuscleGroup, double>{}, recent = <MuscleGroup, double>{};
  final byExercise = <MuscleGroup, Map<String, double>>{};
  var noMusclePast = 0.0, noMuscleRecent = 0.0;

  for (final l in inPeriod) {
    final thisWeek = !l.date.isBefore(current);
    final sets = l.sets.length.toDouble();
    if (sets == 0) continue;
    final def = l.definitionId == null ? null : definitions[l.definitionId];
    final primary = def?.primaryMuscle;
    if (primary == null) {
      thisWeek ? noMuscleRecent += sets : noMusclePast += sets;
      continue;
    }
    void add(MuscleGroup m, double value) {
      final target = thisWeek ? recent : past;
      target[m] = (target[m] ?? 0) + value;
      if (!thisWeek) {
        final name = def!.name;
        final map = byExercise.putIfAbsent(m, () => {});
        map[name] = (map[name] ?? 0) + value;
      }
    }

    add(primary, sets);
    for (final m in def!.secondaryMuscles) {
      if (m != primary) add(m, sets * 0.5);
    }
  }

  double avg(double total) => completeWeeks == 0 ? 0 : total / completeWeeks;
  final muscles = [
    for (final m in MuscleGroup.values)
      if ((past[m] ?? 0) > 0 || (recent[m] ?? 0) > 0)
        MuscleSets(
          m,
          avg(past[m] ?? 0),
          recent[m] ?? 0,
          ([for (final e in (byExercise[m] ?? const <String, double>{}).entries) (e.key, avg(e.value))]
            ..sort((a, b) => b.$2.compareTo(a.$2))),
        ),
  ]..sort((a, b) {
      final byAvg = completeWeeks == 0 ? b.thisWeek.compareTo(a.thisWeek) : b.average.compareTo(a.average);
      return byAvg != 0 ? byAvg : a.muscle.index.compareTo(b.muscle.index);
    });
  return MuscleVolume(muscles, completeWeeks, completeWeeks == 0 ? noMuscleRecent : avg(noMusclePast));
}
