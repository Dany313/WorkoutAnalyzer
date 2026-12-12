import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  static const int dbVersion = 5;
  static const String defaultFileName = 'workout_analyzer.db';

  static final DatabaseHelper instance = DatabaseHelper._init();

  /// Percorso completo del database; se nullo usa la cartella standard
  /// dell'app. I test lo impostano per lavorare su un file temporaneo.
  final String? _path;
  final DatabaseFactory? _factory;
  Database? _database;

  DatabaseHelper._init()
      : _path = null,
        _factory = null;

  DatabaseHelper.forTesting({required String path, required DatabaseFactory factory})
      : _path = path,
        _factory = factory;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB();
    return _database!;
  }

  Future<Database> _initDB() async {
    final factory = _factory ?? databaseFactory;
    final path = _path ?? join(await factory.getDatabasesPath(), defaultFileName);

    return factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: dbVersion,
        onCreate: _createDB,
        onUpgrade: _upgradeDB,
      ),
    );
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE workout_plans (
        id TEXT PRIMARY KEY,
        data TEXT NOT NULL
      )
    ''');
    await _createLogsTable(db);
    await _createSettingsTable(db);
    await _createLibrary(db);
    await _createTrainings(db);
  }

  /// Le migrazioni aggiungono solo tabelle: i dati esistenti
  /// (le schede in `workout_plans`) non vengono mai toccati.
  Future<void> _upgradeDB(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await _createLogsTable(db);
    }
    if (oldVersion < 3) {
      await _createSettingsTable(db);
    }
    if (oldVersion < 4) {
      await _createLibrary(db);
    }
    if (oldVersion < 5) {
      await _createTrainings(db);
    }
  }

  /// Allenamenti (FR-05): i log esistenti restano senza allenamento.
  static Future<void> _createTrainings(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS trainings (
        id TEXT PRIMARY KEY,
        session_id TEXT,
        started_at TEXT,
        ended_at TEXT,
        data TEXT NOT NULL
      )
    ''');
    await db.execute('ALTER TABLE workout_logs ADD COLUMN training_id TEXT');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_logs_training ON workout_logs(training_id)');
  }

  /// Libreria degli esercizi (FR-04) e collegamento dello storico.
  /// Il collegamento dei dati esistenti avviene all'avvio (LibraryCubit.start),
  /// perché ha bisogno del catalogo negli asset.
  static Future<void> _createLibrary(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS exercise_library (
        id TEXT PRIMARY KEY,
        data TEXT NOT NULL
      )
    ''');
    await db.execute('ALTER TABLE workout_logs ADD COLUMN definition_id TEXT');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_logs_definition ON workout_logs(definition_id)');
  }

  /// Piccole impostazioni dell'app (es. data dell'ultimo backup).
  static Future<void> _createSettingsTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS app_settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');
  }

  static Future<void> _createLogsTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS workout_logs (
        id TEXT PRIMARY KEY,
        exercise_id TEXT NOT NULL,
        exercise_key TEXT NOT NULL,
        plan_id TEXT NOT NULL,
        session_id TEXT NOT NULL,
        date TEXT NOT NULL,
        data TEXT NOT NULL
      )
    ''');
    await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_logs_exercise_key ON workout_logs(exercise_key)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_logs_plan ON workout_logs(plan_id)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_logs_date ON workout_logs(date)');
  }

  Future<void> close() async {
    final db = _database;
    _database = null;
    await db?.close();
  }
}
