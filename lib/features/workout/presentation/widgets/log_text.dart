import '../../../../core/utils/format.dart';
import '../../domain/entities/workout_log.dart';
import '../../domain/logic/workout_stats.dart';

/// "4×8 @ 80 kg" se tutte le serie sono uguali, altrimenti "8×80 · 7×80 · 6×82.5".
String describeSets(List<LoggedSet> sets) {
  if (sets.isEmpty) return 'nessuna serie';
  final first = sets.first;
  final allSame = sets.every((s) => s.reps == first.reps && s.weight == first.weight);
  if (allSame) {
    final base = '${sets.length}×${first.reps}';
    return first.weight > 0 ? '$base @ ${formatNumber(first.weight)} kg' : base;
  }
  return sets.map((s) => s.weight > 0 ? '${s.reps}×${formatNumber(s.weight)}' : '${s.reps}').join(' · ');
}

/// "4×8 @ 80 kg · RPE 8.5"
String describeLog(WorkoutLog log) {
  final rpe = averageRpe(log);
  final base = describeSets(log.sets);
  return rpe == null ? base : '$base · RPE ${formatNumber((rpe * 2).roundToDouble() / 2)}';
}

/// Target della scheda: "4×8 · rec 90 s" oppure "4 serie (8/8/6/6) · rec 90 s".
String describePlanTarget(List<int> reps, int restSeconds) {
  if (reps.isEmpty) return 'Nessuna serie impostata';
  final allSame = reps.every((r) => r == reps.first);
  final sets = allSame ? '${reps.length}×${reps.first}' : '${reps.length} serie (${reps.join('/')})';
  return '$sets · rec ${formatRest(restSeconds)}';
}
