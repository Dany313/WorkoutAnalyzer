import '../../../core/utils/format.dart';
import '../../workout/domain/entities/workout_item.dart';
import '../../workout/domain/entities/workout_log.dart';
import '../../workout/domain/entities/workout_session.dart';
import '../../workout/domain/logic/log_queries.dart';
import '../../workout/domain/logic/workout_stats.dart';
import 'training.dart';

/// Un record personale battuto.
class RecordBroken {
  final String exerciseName;

  /// "peso massimo", "massimale stimato", "forza" o "ripetizioni".
  final String label;
  final double value;
  final double previous;
  final bool isWeight;

  const RecordBroken(this.exerciseName, this.label, this.value, this.previous, {this.isWeight = true});

  String _fmt(double v) => isWeight ? '${formatNumber(_round(v))} kg' : formatNumber(v);
  String get valueText => _fmt(value);
  String get previousText => isWeight ? formatNumber(_round(previous)) : formatNumber(previous);

  /// "Peso massimo 82.5 kg (prima 80)"
  String get message => '${label[0].toUpperCase()}${label.substring(1)} $valueText (prima $previousText)';

  @override
  bool operator ==(Object other) =>
      other is RecordBroken &&
      other.exerciseName == exerciseName &&
      other.label == label &&
      other.value == value &&
      other.previous == previous;

  @override
  int get hashCode => Object.hash(exerciseName, label, value, previous);

  @override
  String toString() => '$exerciseName: $message';
}

double _round(double v) => (v * 10).roundToDouble() / 10;

int _maxReps(Iterable<WorkoutLog> logs) =>
    logs.fold(0, (m, l) => l.sets.fold(m, (mm, s) => s.reps > mm ? s.reps : mm));

/// Record battuto da [current] rispetto a [previous] (tutte le sedute precedenti
/// dello stesso esercizio). Uno solo: peso massimo, poi massimale stimato, poi
/// forza; per il corpo libero le ripetizioni in una serie. La prima seduta
/// di un esercizio non conta.
RecordBroken? recordBroken(List<WorkoutLog> previous, WorkoutLog current) =>
    recordBrokenBy(previous, [current]);

RecordBroken? recordBrokenBy(List<WorkoutLog> previous, List<WorkoutLog> current) {
  if (previous.isEmpty || current.isEmpty) return null;
  final name = current.last.exerciseName;
  final before = personalRecords(previous)!, now = personalRecords(current)!;
  const eps = 1e-9;
  if (now.topWeight > 0) {
    if (now.topWeight > before.topWeight + eps) {
      return RecordBroken(name, 'peso massimo', now.topWeight, before.topWeight);
    }
    if (now.oneRepMax > before.oneRepMax + 0.05) {
      return RecordBroken(name, 'massimale stimato', now.oneRepMax, before.oneRepMax);
    }
    if (now.strength > before.strength + 0.05) {
      return RecordBroken(name, 'forza', now.strength, before.strength);
    }
    return null;
  }
  final reps = _maxReps(current), prevReps = _maxReps(previous);
  if (before.topWeight == 0 && reps > prevReps) {
    return RecordBroken(name, 'ripetizioni', reps.toDouble(), prevReps.toDouble(), isWeight: false);
  }
  return null;
}

class TrainingSummary {
  final Training training;
  final List<WorkoutLog> logs;
  final Duration duration;
  final int exercises;
  final int sets;

  /// kg × ripetizioni, solo esercizi con carico.
  final double volume;

  /// Ultimo allenamento della stessa seduta, se esiste.
  final Training? previous;

  /// Variazione di volume rispetto a [previous] (null se non confrontabile).
  final double? volumeChange;
  final List<RecordBroken> records;

  const TrainingSummary({
    required this.training,
    required this.logs,
    required this.duration,
    required this.exercises,
    required this.sets,
    required this.volume,
    required this.previous,
    required this.volumeChange,
    required this.records,
  });

  bool get isEmpty => logs.isEmpty;
}

/// Momento dell'ultima registrazione dell'allenamento (o l'inizio se vuoto).
DateTime lastActivity(Training t, Iterable<WorkoutLog> logs) {
  var last = t.startedAt;
  for (final l in logs) {
    if (l.trainingId == t.id && l.createdAt.isAfter(last)) last = l.createdAt;
  }
  return last;
}

double _volumeOf(Iterable<WorkoutLog> logs) => logs.fold(0.0, (s, l) => s + volume(l));

/// Riepilogo di un allenamento (FR-05 §5.5): tutto si ricalcola dai log,
/// così modifiche successive alle registrazioni restano coerenti.
TrainingSummary summarizeTraining(
  Training t,
  List<WorkoutLog> allLogs,
  List<Training> allTrainings, {
  DateTime? now,
}) {
  final logs = allLogs.where((l) => l.trainingId == t.id).toList()..sort(compareLogs);
  final end = t.endedAt ?? now ?? DateTime.now();
  final duration = end.toUtc().difference(t.startedAt.toUtc());

  final previous = (allTrainings
          .where((o) =>
              o.id != t.id &&
              o.sessionId == t.sessionId &&
              o.endedAt != null &&
              o.startedAt.isBefore(t.startedAt) &&
              allLogs.any((l) => l.trainingId == o.id))
          .toList()
        ..sort((a, b) => a.startedAt.compareTo(b.startedAt)))
      .lastOrNull;

  final vol = _volumeOf(logs);
  double? change;
  if (previous != null) {
    final prevVol = _volumeOf(allLogs.where((l) => l.trainingId == previous.id));
    if (prevVol > 0 && vol > 0) change = (vol - prevVol) / prevVol * 100;
  }

  // Record: per ogni esercizio, i log dell'allenamento contro tutti quelli precedenti.
  final byKey = <String, List<WorkoutLog>>{};
  for (final l in logs) {
    byKey.putIfAbsent(l.historyKey, () => []).add(l);
  }
  final records = <RecordBroken>[];
  for (final entry in byKey.entries) {
    final mine = entry.value;
    final firstDate = mine.first.date;
    final before = allLogs
        .where((l) =>
            l.trainingId != t.id &&
            l.historyKey == entry.key &&
            (l.date.isBefore(firstDate) || (l.date == firstDate && l.createdAt.isBefore(t.startedAt))))
        .toList();
    final r = recordBrokenBy(before, mine);
    if (r != null) records.add(r);
  }

  return TrainingSummary(
    training: t,
    logs: logs,
    duration: duration.isNegative ? Duration.zero : duration,
    exercises: byKey.length,
    sets: logs.fold(0, (s, l) => s + l.sets.length),
    volume: vol,
    previous: previous,
    volumeChange: change,
    records: records,
  );
}

/// Allenamento dimenticato aperto (§5.7): iniziato da più di 4 ore o in un giorno precedente.
bool isForgotten(Training t, DateTime now) =>
    t.isActive && (now.difference(t.startedAt) > const Duration(hours: 4) || dayOf(t.startedAt) != dayOf(now));

/// Fine stimata di un allenamento dimenticato: ultima registrazione + 5 minuti.
DateTime estimatedEnd(Training t, Iterable<WorkoutLog> logs) =>
    lastActivity(t, logs).add(const Duration(minutes: 5));

/// Esercizi di un elemento della seduta.
List<String> _ids(WorkoutItem item) =>
    item.map(single: (s) => [s.exercise.id], superset: (s) => [for (final e in s.exercises) e.id]);

/// Un elemento è fatto quando tutti i suoi esercizi sono registrati oggi
/// (una superserie vuota non conta).
bool isItemDone(WorkoutItem item, Iterable<WorkoutLog> logs, DateTime now) {
  final ids = _ids(item);
  return ids.isNotEmpty && ids.every((id) => logForDay(logs, id, now) != null);
}

/// Primo elemento non ancora fatto oggi, a partire da [after] (escluso) e poi
/// dall'inizio; null se sono tutti fatti.
int? nextItemIndex(WorkoutSession session, Iterable<WorkoutLog> logs, DateTime now, {int? after}) {
  final items = session.items;
  final order = [
    for (var i = (after ?? -1) + 1; i < items.length; i++) i,
    for (var i = 0; i <= (after ?? -1) && i < items.length; i++) i,
  ];
  for (final i in order) {
    if (_ids(items[i]).isNotEmpty && !isItemDone(items[i], logs, now)) return i;
  }
  return null;
}

/// Nomi degli elementi non ancora fatti ("Curl", "Plank").
List<String> missingItems(WorkoutSession session, Iterable<WorkoutLog> logs, DateTime now) => [
      for (final item in session.items)
        if (_ids(item).isNotEmpty && !isItemDone(item, logs, now))
          item.map(single: (s) => s.exercise.name, superset: (s) => s.exercises.map((e) => e.name).join(' + ')),
    ];

/// "58 min", "1 h 05 min"
String formatDuration(Duration d) {
  final minutes = d.inMinutes;
  if (minutes < 60) return '$minutes min';
  return '${minutes ~/ 60} h ${(minutes % 60).toString().padLeft(2, '0')} min';
}

/// "23:41" o "1:05:12" per il cronometro.
String formatClock(Duration d) {
  final h = d.inHours, m = d.inMinutes % 60, s = d.inSeconds % 60;
  final mm = m.toString().padLeft(2, '0'), ss = s.toString().padLeft(2, '0');
  return h > 0 ? '$h:$mm:$ss' : '${d.inMinutes}:$ss';
}
