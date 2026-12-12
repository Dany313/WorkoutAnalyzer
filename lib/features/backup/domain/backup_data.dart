import 'dart:convert';

import '../../library/domain/exercise_definition.dart';
import '../../training/domain/training.dart';
import '../../workout/domain/entities/workout_log.dart';
import '../../workout/domain/entities/workout_plan.dart';

/// Contenuto di un file di backup: tutte le schede e tutto lo storico.
class BackupData {
  static const format = 'workout_analyzer_backup';
  static const currentFormatVersion = 1;

  final int formatVersion;
  final String appVersion;
  final DateTime createdAt;
  final List<WorkoutPlan> plans;
  final List<WorkoutLog> logs;

  /// Libreria degli esercizi (FR-04); assente nei backup più vecchi.
  final List<ExerciseDefinition> exercises;

  /// Allenamenti (FR-05); assenti nei backup più vecchi.
  final List<Training> trainings;

  const BackupData({
    this.exercises = const [],
    this.trainings = const [],
    this.formatVersion = currentFormatVersion,
    required this.appVersion,
    required this.createdAt,
    required this.plans,
    required this.logs,
  });

  bool get isEmpty => plans.isEmpty && logs.isEmpty;

  /// Primo e ultimo giorno di allenamento registrato (null se non ce ne sono).
  (DateTime, DateTime)? get logRange {
    if (logs.isEmpty) return null;
    var first = logs.first.date, last = logs.first.date;
    for (final l in logs) {
      if (l.date.isBefore(first)) first = l.date;
      if (l.date.isAfter(last)) last = l.date;
    }
    return (first, last);
  }

  Map<String, dynamic> toJson() => {
        'format': format,
        'formatVersion': formatVersion,
        'appVersion': appVersion,
        'createdAt': createdAt.toIso8601String(),
        'plans': [for (final p in plans) p.toJson()],
        'logs': [for (final l in logs) l.toJson()],
        'exercises': [for (final e in exercises) e.toJson()],
        'trainings': [for (final t in trainings) t.toJson()],
      };

  String encode() => jsonEncode(toJson());
}

enum BackupError {
  /// Il file non è JSON, non è un backup o contiene dati non validi.
  invalid,

  /// Creato da una versione dell'app più recente.
  tooNew,
}

class BackupFormatException implements Exception {
  final BackupError error;
  const BackupFormatException(this.error);

  String get message => switch (error) {
        BackupError.invalid => 'Il file è danneggiato o non è un backup di WorkoutAnalyzer.',
        BackupError.tooNew =>
          "Questo backup è stato creato da una versione più recente dell'app. Aggiorna l'app e riprova.",
      };

  @override
  String toString() => message;
}

/// Vero se [json] (già decodificato) è un backup completo e non una scheda.
bool isBackupJson(Object? json) => json is Map && json['format'] == BackupData.format;

/// Legge e valida tutto il file. Se anche un solo elemento non è valido
/// lancia [BackupFormatException] senza restituire dati parziali.
BackupData parseBackup(String text) {
  final Object? json;
  try {
    json = jsonDecode(text);
  } catch (_) {
    throw const BackupFormatException(BackupError.invalid);
  }
  if (!isBackupJson(json)) throw const BackupFormatException(BackupError.invalid);
  final map = json as Map<String, dynamic>;
  final version = map['formatVersion'];
  if (version is! int || version < 1) throw const BackupFormatException(BackupError.invalid);
  if (version > BackupData.currentFormatVersion) throw const BackupFormatException(BackupError.tooNew);
  try {
    return BackupData(
      formatVersion: version,
      appVersion: map['appVersion'] as String? ?? '',
      createdAt: DateTime.parse(map['createdAt'] as String),
      plans: [
        for (final p in map['plans'] as List? ?? const []) WorkoutPlan.fromJson(Map<String, dynamic>.from(p as Map))
      ],
      logs: [
        for (final l in map['logs'] as List? ?? const []) WorkoutLog.fromJson(Map<String, dynamic>.from(l as Map))
      ],
      exercises: [
        for (final e in map['exercises'] as List? ?? const [])
          ExerciseDefinition.fromJson(Map<String, dynamic>.from(e as Map))
      ],
      trainings: [
        for (final t in map['trainings'] as List? ?? const []) Training.fromJson(Map<String, dynamic>.from(t as Map))
      ],
    );
  } catch (_) {
    throw const BackupFormatException(BackupError.invalid);
  }
}

/// Nome file proposto: workout-analyzer-backup-2026-12-12.json
String backupFileName(DateTime now) => 'workout-analyzer-backup-${_day(now)}.json';

/// Nome file proposto: workout-analyzer-storico-2026-12-12.csv
String csvFileName(DateTime now) => 'workout-analyzer-storico-${_day(now)}.csv';

String _day(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
