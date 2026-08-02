import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  static const String dbName = 'construction_reports.db';
  static const int dbVersion = 2;
  static const String tableProjects = 'projects';
  static const String tableDailyReports = 'daily_reports';
  static const String tableReportImages = 'report_images';

  static Database? _database;

  static Future<Database> get database async {
    _database ??= await _initDatabase();
    return _database!;
  }

  static Future<Database> _initDatabase() async {
    final String path = join(await getDatabasesPath(), dbName);
    return openDatabase(
      path,
      version: dbVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  static Future<void> _onUpgrade(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 2) {
      await db.execute('''
        CREATE TABLE $tableReportImages (
          id TEXT PRIMARY KEY,
          report_id TEXT NOT NULL,
          local_path TEXT NOT NULL,
          FOREIGN KEY (report_id)
            REFERENCES $tableDailyReports (id) ON DELETE CASCADE
        )
      ''');
    }
  }

  static Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $tableProjects (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE $tableDailyReports (
        id TEXT PRIMARY KEY,
        project_id INTEGER NOT NULL,
        report_date TEXT NOT NULL,
        workers_count INTEGER NOT NULL,
        progress_percentage INTEGER NOT NULL CHECK (progress_percentage BETWEEN 0 AND 100),
        notes TEXT,
        sync_status TEXT NOT NULL DEFAULT 'pending'
          CHECK (sync_status IN ('pending', 'synced')),
        FOREIGN KEY (project_id) REFERENCES $tableProjects (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE $tableReportImages (
        id TEXT PRIMARY KEY,
        report_id TEXT NOT NULL,
        local_path TEXT NOT NULL,
        FOREIGN KEY (report_id)
          REFERENCES $tableDailyReports (id) ON DELETE CASCADE
      )
    ''');

    await db.insert(tableProjects, {'name': 'Barrage Tamri'});
  }

  static Future<int> insertProject(String name) async {
    final Database db = await database;
    return db.insert(tableProjects, {'name': name});
  }

  static Future<Map<String, dynamic>?> getFirstProject() async {
    final Database db = await database;
    final List<Map<String, dynamic>> rows = await db.query(
      tableProjects,
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  static Future<List<Map<String, dynamic>>> getPendingReports() async {
    final Database db = await database;
    return db.query(
      tableDailyReports,
      where: "sync_status = 'pending'",
    );
  }

  static Future<void> updateReportSyncStatus({
    required String reportId,
    required String syncStatus,
  }) async {
    final Database db = await database;
    await db.update(
      tableDailyReports,
      {'sync_status': syncStatus},
      where: 'id = ?',
      whereArgs: [reportId],
    );
  }

  static Future<void> insertReportImage(
    String reportId,
    String localPath,
  ) async {
    final Database db = await database;
    await db.insert(tableReportImages, {
      'id': DateTime.now().microsecondsSinceEpoch.toString(),
      'report_id': reportId,
      'local_path': localPath,
    });
  }

  static Future<String> insertDailyReport({
    required int projectId,
    required DateTime reportDate,
    required int workersCount,
    required int progressPercentage,
    String? notes,
    String syncStatus = 'pending',
  }) async {
    final Database db = await database;

    if (progressPercentage < 0 || progressPercentage > 100) {
      throw ArgumentError.value(
        progressPercentage,
        'progressPercentage',
        'Must be between 0 and 100',
      );
    }

    final String id = DateTime.now().microsecondsSinceEpoch.toString();
    await db.insert(tableDailyReports, {
      'id': id,
      'project_id': projectId,
      'report_date': reportDate.toIso8601String(),
      'workers_count': workersCount,
      'progress_percentage': progressPercentage,
      'notes': notes,
      'sync_status': syncStatus,
    });

    return id;
  }
}
