import 'package:freezed_annotation/freezed_annotation.dart';

part 'workout_log.freezed.dart';
part 'workout_log.g.dart';

/// Una serie eseguita realmente in un allenamento.
@freezed
abstract class LoggedSet with _$LoggedSet {
  const factory LoggedSet({
    required int reps,
    required double weight,
    double? rpe,
  }) = _LoggedSet;

  factory LoggedSet.fromJson(Map<String, dynamic> json) =>
      _$LoggedSetFromJson(json);
}

/// Registrazione di un esercizio svolto in un determinato giorno.
@freezed
abstract class WorkoutLog with _$WorkoutLog {
  const WorkoutLog._();

  const factory WorkoutLog({
    required String id,
    required String exerciseId,
    required String exerciseName,
    required String planId,
    required String sessionId,

    /// Giorno dell'allenamento (solo data, ora a mezzanotte locale).
    required DateTime date,
    required int restSeconds,
    required List<LoggedSet> sets,
    String? note,
    required DateTime createdAt,

    /// Esercizio della libreria (FR-04); null per i dati non ancora collegati.
    String? definitionId,

    /// Allenamento a cui appartiene (FR-05); null per le registrazioni sciolte.
    String? trainingId,
  }) = _WorkoutLog;

  factory WorkoutLog.fromJson(Map<String, dynamic> json) =>
      _$WorkoutLogFromJson(json);

  /// Chiave usata per unire lo storico di esercizi con lo stesso nome
  /// in schede diverse.
  String get exerciseKey => exerciseKeyFor(exerciseName);

  /// Chiave dello storico: l'esercizio della libreria se collegato,
  /// altrimenti il nome (dati vecchi o importati).
  String get historyKey => definitionId ?? exerciseKey;

  static String exerciseKeyFor(String name) =>
      name.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
}
