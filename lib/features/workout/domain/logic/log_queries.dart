import '../entities/workout_log.dart';

/// Normalizza una data a mezzanotte locale (solo giorno).
DateTime dayOf(DateTime d) => DateTime(d.year, d.month, d.day);

bool isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// Ordina dal più vecchio al più recente.
int compareLogs(WorkoutLog a, WorkoutLog b) {
  final byDate = a.date.compareTo(b.date);
  return byDate != 0 ? byDate : a.createdAt.compareTo(b.createdAt);
}

/// Storico di un esercizio, unito per nome tra schede diverse,
/// dal più vecchio al più recente.
List<WorkoutLog> logsForExercise(Iterable<WorkoutLog> logs, String exerciseName) {
  final key = WorkoutLog.exerciseKeyFor(exerciseName);
  return logs.where((l) => l.exerciseKey == key).toList()..sort(compareLogs);
}

/// Ultima registrazione dell'esercizio, escludendo eventualmente un log
/// (utile quando si modifica una registrazione esistente).
WorkoutLog? lastLogForExercise(
  Iterable<WorkoutLog> logs,
  String exerciseName, {
  String? excludeId,
  DateTime? before,
}) {
  final history = logsForExercise(logs, exerciseName).where((l) {
    if (excludeId != null && l.id == excludeId) return false;
    if (before != null && !l.date.isBefore(dayOf(before))) return false;
    return true;
  }).toList();
  return history.isEmpty ? null : history.last;
}

/// Registrazione dell'esercizio (questa istanza della scheda) nel giorno dato.
WorkoutLog? logForDay(Iterable<WorkoutLog> logs, String exerciseId, DateTime day) {
  final matches = logs
      .where((l) => l.exerciseId == exerciseId && isSameDay(l.date, day))
      .toList()
    ..sort(compareLogs);
  return matches.isEmpty ? null : matches.last;
}
