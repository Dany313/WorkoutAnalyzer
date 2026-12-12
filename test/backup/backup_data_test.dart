import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:workout_analyzer/features/backup/domain/backup_data.dart';
import 'package:workout_analyzer/features/backup/domain/backup_reminder.dart';
import 'package:workout_analyzer/features/backup/domain/csv_export.dart';
import 'package:workout_analyzer/features/workout/domain/entities/workout_item.dart';
import 'package:workout_analyzer/features/workout/domain/entities/workout_plan.dart';
import 'package:workout_analyzer/features/workout/domain/entities/workout_session.dart';
import '../helpers.dart';

WorkoutPlan plan({String id = 'p1'}) => WorkoutPlan(id: id, name: 'Upper/Lower', sessions: [
      WorkoutSession(id: 's1', name: 'Upper A', items: [
        WorkoutItem.single(exercise: exercise(reps: [8, 8])),
        WorkoutItem.superset(exercises: [exercise(id: 'ex2', name: 'Croci'), exercise(id: 'ex3', name: 'Push down')]),
      ]),
    ]);

BackupData sample() => BackupData(
      appVersion: '1.6.0',
      createdAt: DateTime(2026, 12, 12, 18, 30),
      plans: [plan()],
      logs: [
        log(DateTime(2026, 12, 10), [(8, 60, 8), (8, 62.5, null)], note: 'spalla; ok'),
        log(DateTime(2026, 2, 2), [(10, 0, null)], name: 'Trazioni', exerciseId: 'ex9'),
      ],
    );

void main() {
  group('formato del backup', () {
    test('export → import restituisce esattamente gli stessi dati', () {
      final data = sample();
      final back = parseBackup(data.encode());
      expect(back.formatVersion, 1);
      expect(back.appVersion, '1.6.0');
      expect(back.createdAt, data.createdAt);
      expect(back.plans, data.plans);
      expect(back.logs, data.logs);
      expect(back.logRange, (DateTime(2026, 2, 2), DateTime(2026, 12, 10)));
    });

    test('i campi sconosciuti vengono ignorati', () {
      final json = sample().toJson()..['exercises'] = [];
      expect(parseBackup(jsonEncode(json)).plans, hasLength(1));
    });

    test('file non validi vengono rifiutati senza dati parziali', () {
      final broken = sample().toJson();
      (broken['logs'] as List).add({'id': 'x'});
      for (final text in ['ciao', '{}', '[1,2]', jsonEncode(plan().toJson()), jsonEncode(broken)]) {
        expect(() => parseBackup(text), throwsA(isA<BackupFormatException>().having((e) => e.error, 'error', BackupError.invalid)),
            reason: text);
      }
    });

    test('un formato più recente chiede di aggiornare l\'app', () {
      final json = sample().toJson()..['formatVersion'] = 2;
      expect(() => parseBackup(jsonEncode(json)),
          throwsA(isA<BackupFormatException>().having((e) => e.error, 'error', BackupError.tooNew)));
    });

    test('riconosce un backup scelto da "Importa Piano"', () {
      expect(isBackupJson(sample().toJson()), isTrue);
      expect(isBackupJson(plan().toJson()), isFalse);
    });

    test('nomi dei file', () {
      expect(backupFileName(DateTime(2026, 2, 3)), 'workout-analyzer-backup-2026-02-03.json');
      expect(csvFileName(DateTime(2026, 12, 12)), 'workout-analyzer-storico-2026-12-12.csv');
    });
  });

  group('CSV', () {
    test('una riga per serie, separatore ; e virgola decimale', () {
      final data = sample();
      final lines = buildCsv(data.plans, data.logs).split('\n');
      expect(lines.first, '﻿data;scheda;seduta;esercizio;serie;ripetizioni;peso_kg;rpe;recupero_s;nota');
      expect(lines[1], '2026-02-02;Upper/Lower;Upper A;Trazioni;1;10;0;;90;');
      expect(lines[2], '2026-12-10;Upper/Lower;Upper A;Panca piana;1;8;60;8;90;"spalla; ok"');
      expect(lines[3], '2026-12-10;Upper/Lower;Upper A;Panca piana;2;8;62,5;;90;');
    });

    test('virgolette e a capo nelle note, scheda eliminata', () {
      final csv = buildCsv([], [log(DateTime(2026, 1, 1), [(5, 100, 9.5)], note: 'riga 1\n"forte"', planId: 'gone')]);
      expect(csv, contains('2026-01-01;;;Panca piana;1;5;100;9,5;90;"riga 1\n""forte"""'));
    });
  });

  group('promemoria', () {
    final now = DateTime(2026, 12, 12, 10);
    bool remind({int logs = 10, DateTime? last, DateTime? dismissed}) =>
        shouldRemindBackup(logCount: logs, lastBackupAt: last, dismissedAt: dismissed, now: now);

    test('solo con almeno 10 allenamenti e backup vecchio o mai fatto', () {
      expect(remind(), isTrue);
      expect(remind(logs: 9), isFalse);
      expect(remind(last: DateTime(2026, 11, 12)), isFalse, reason: '30 giorni');
      expect(remind(last: DateTime(2026, 11, 11)), isTrue, reason: '31 giorni');
    });

    test('chiuso: torna dopo 14 giorni', () {
      expect(remind(dismissed: DateTime(2026, 11, 29)), isFalse);
      expect(remind(dismissed: DateTime(2026, 11, 28)), isTrue);
    });
  });
}
