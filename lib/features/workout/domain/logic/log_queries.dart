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

/// Storico di un esercizio, dal più vecchio al più recente: per esercizio
/// della libreria se [definitionId] è noto, altrimenti per nome (come prima
/// di FR-04). Le registrazioni non ancora collegate si uniscono per nome.
List<WorkoutLog> logsForExercise(Iterable<WorkoutLog> logs, String exerciseName, {String? definitionId}) {
  final key = WorkoutLog.exerciseKeyFor(exerciseName);
  bool matches(WorkoutLog l) =>
      definitionId != null && l.definitionId != null ? l.definitionId == definitionId : l.exerciseKey == key;
  return logs.where(matches).toList()..sort(compareLogs);
}

/// Ultima registrazione dell'esercizio, escludendo eventualmente un log
/// (utile quando si modifica una registrazione esistente).
WorkoutLog? lastLogForExercise(
  Iterable<WorkoutLog> logs,
  String exerciseName, {
  String? definitionId,
  String? excludeId,
  DateTime? before,
}) {
  final history = logsForExercise(logs, exerciseName, definitionId: definitionId).where((l) {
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
