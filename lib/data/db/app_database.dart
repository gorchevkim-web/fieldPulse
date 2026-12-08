import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Local SQLite database. Two tables:
///  * check_ins: the offline queue AND the history of today's visits.
///  * cache:     simple key/value store for stores, incentives, config and settings,
///               so the app works when there is no network.
class AppDatabase {
  static const fileName = 'fieldpulse.db';
  static const version = 1;

  /// Opens (and creates on first run) the database file on the phone.
  static Future<Database> open({String? path, DatabaseFactory? factory}) async {
    final f = factory ?? databaseFactory;
    final dbPath = path ?? p.join(await f.getDatabasesPath(), fileName);
    return f.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: version,
        onCreate: (db, _) => createSchema(db),
        // onUpgrade: add ALTER TABLE steps here when version goes to 2, 3, ...
      ),
    );
  }

  static Future<void> createSchema(Database db) async {
    // id = idempotency key. PRIMARY KEY means the same check-in can never be stored twice.
    await db.execute('''
      CREATE TABLE check_ins (
        id              TEXT PRIMARY KEY,
        rep_id          TEXT NOT NULL,
        store_id        TEXT NOT NULL,
        store_name      TEXT NOT NULL,
        lat             REAL NOT NULL,
        lng             REAL NOT NULL,
        accuracy_m      REAL NOT NULL,
        distance_m      REAL NOT NULL,
        checked_in_at   INTEGER NOT NULL,
        status          TEXT NOT NULL,
        attempts        INTEGER NOT NULL DEFAULT 0,
        next_attempt_at INTEGER,
        last_error      TEXT,
        server_id       TEXT,
        synced_at       INTEGER
      )''');
    await db.execute('CREATE INDEX idx_checkins_status ON check_ins(status)');
    await db.execute(
      'CREATE INDEX idx_checkins_rep_time ON check_ins(rep_id, checked_in_at)',
    );
    await db.execute('''
      CREATE TABLE cache (
        key        TEXT PRIMARY KEY,
        value      TEXT NOT NULL,
        updated_at INTEGER NOT NULL
      )''');
  }
}
