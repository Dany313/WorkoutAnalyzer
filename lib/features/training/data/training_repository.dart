import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../../core/database/database_helper.dart';
import '../domain/training.dart';

abstract class TrainingRepository {
  Future<List<Training>> getAll();
  Future<void> save(Training training);
  Future<void> delete(String id);
}

class SqliteTrainingRepository implements TrainingRepository {
  final DatabaseHelper dbHelper;
  SqliteTrainingRepository({required this.dbHelper});

  static const table = 'trainings';

  static Map<String, Object?> toRow(Training t) => {
        'id': t.id,
        'session_id': t.sessionId,
        'started_at': t.startedAt.toUtc().toIso8601String(),
        'ended_at': t.endedAt?.toUtc().toIso8601String(),
        'data': jsonEncode(t.toJson()),
      };

  static Training fromRow(Map<String, Object?> row) =>
      Training.fromJson(jsonDecode(row['data'] as String) as Map<String, dynamic>);

  @override
  Future<List<Training>> getAll() async {
    final db = await dbHelper.database;
    return (await db.query(table, orderBy: 'started_at ASC')).map(fromRow).toList();
  }

  @override
  Future<void> save(Training training) async {
    final db = await dbHelper.database;
    await db.insert(table, toRow(training), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<void> delete(String id) async {
    final db = await dbHelper.database;
    await db.delete(table, where: 'id = ?', whereArgs: [id]);
  }
}
