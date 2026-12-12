import '../entities/exercise.dart';
import '../entities/workout_log.dart';

const int defaultRestSeconds = 90;
const int defaultReps = 10;

/// Valori iniziali della card "Oggi".
class LogDraft {
  final List<LoggedSet> sets;
  final int restSeconds;

  const LogDraft({required this.sets, required this.restSeconds});
}

/// Precompila una nuova registrazione:
/// - numero di serie dalla scheda;
/// - ripetizioni: il target fisso della scheda; con un intervallo (es. 8–12)
///   quelle fatte l'ultima volta in quella serie, limitate all'intervallo,
///   oppure il minimo se non c'è storico;
/// - peso dall'ultima registrazione, oppure dal vecchio peso della scheda;
/// - recupero dall'ultima registrazione, oppure dalla scheda.
/// L'RPE parte sempre vuoto.
LogDraft prefillDraft(Exercise exercise, WorkoutLog? lastLog) {
  final planSets = exercise.sets;

  if (planSets.isEmpty) {
    if (lastLog != null && lastLog.sets.isNotEmpty) {
      return LogDraft(
        sets: lastLog.sets.map((s) => s.copyWith(rpe: null)).toList(),
        restSeconds: lastLog.restSeconds,
      );
    }
    return const LogDraft(
      sets: [LoggedSet(reps: defaultReps, weight: 0)],
      restSeconds: defaultRestSeconds,
    );
  }

  final sets = <LoggedSet>[];
  for (var i = 0; i < planSets.length; i++) {
    final planSet = planSets[i];
    double weight = planSet.weight;
    var reps = planSet.reps;
    if (lastLog != null && lastLog.sets.isNotEmpty) {
      final previous = i < lastLog.sets.length ? lastLog.sets[i] : lastLog.sets.last;
      weight = previous.weight;
      if (planSet.isRange) reps = previous.reps.clamp(planSet.reps, planSet.maxReps!);
    }
    sets.add(LoggedSet(reps: reps, weight: weight));
  }

  return LogDraft(
    sets: sets,
    restSeconds: lastLog?.restSeconds ?? planSets.first.restTimeSeconds,
  );
}

/// Cambia il peso della serie [index]; le serie successive che avevano
/// lo stesso peso di partenza vengono aggiornate insieme.
List<LoggedSet> propagateWeight(List<LoggedSet> sets, int index, double newWeight) {
  final old = sets[index].weight;
  return [
    for (var i = 0; i < sets.length; i++)
      if (i == index || (i > index && sets[i].weight == old))
        sets[i].copyWith(weight: newWeight)
      else
        sets[i],
  ];
}

/// Come [propagateWeight], per le ripetizioni.
List<LoggedSet> propagateReps(List<LoggedSet> sets, int index, int newReps) {
  final old = sets[index].reps;
  return [
    for (var i = 0; i < sets.length; i++)
      if (i == index || (i > index && sets[i].reps == old))
        sets[i].copyWith(reps: newReps)
      else
        sets[i],
  ];
}
