import '../../workout/domain/entities/workout_log.dart';
import '../../workout/domain/entities/workout_plan.dart';

const _header = ['data', 'scheda', 'seduta', 'esercizio', 'serie', 'ripetizioni', 'peso_kg', 'rpe', 'recupero_s', 'nota'];

/// Storico in CSV, una riga per serie, nel formato di Excel in italiano:
/// separatore `;`, decimali con la virgola, BOM UTF-8 per gli accenti.
String buildCsv(List<WorkoutPlan> plans, List<WorkoutLog> logs) {
  final planNames = {for (final p in plans) p.id: p.name};
  final sessionNames = {
    for (final p in plans)
      for (final s in p.sessions) '${p.id}/${s.id}': s.name,
  };
  final sorted = [...logs]..sort((a, b) {
      final byDate = a.date.compareTo(b.date);
      return byDate != 0 ? byDate : a.createdAt.compareTo(b.createdAt);
    });

  final buffer = StringBuffer('﻿')..writeln(_header.join(';'));
  for (final log in sorted) {
    for (var i = 0; i < log.sets.length; i++) {
      final set = log.sets[i];
      final row = [
        _isoDay(log.date),
        planNames[log.planId] ?? '',
        sessionNames['${log.planId}/${log.sessionId}'] ?? '',
        log.exerciseName,
        '${i + 1}',
        '${set.reps}',
        _decimal(set.weight),
        set.rpe == null ? '' : _decimal(set.rpe!),
        '${log.restSeconds}',
        // La nota è della registrazione: la si scrive solo sulla prima serie.
        i == 0 ? (log.note ?? '') : '',
      ];
      buffer.writeln(row.map(_escape).join(';'));
    }
  }
  return buffer.toString();
}

String _isoDay(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

String _decimal(double v) {
  final text = v == v.roundToDouble() ? v.toInt().toString() : v.toString();
  return text.replaceAll('.', ',');
}

String _escape(String value) {
  if (!value.contains(RegExp('[;"\n\r]'))) return value;
  return '"${value.replaceAll('"', '""')}"';
}

