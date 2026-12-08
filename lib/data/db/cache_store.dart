import 'dart:convert';

import 'package:sqflite/sqflite.dart';

/// Tiny key/value cache on top of SQLite. Stores JSON strings.
/// Used for: last stores list, last incentives, last app-config, language, demo settings.
class CacheStore {
  CacheStore(this._db);
  final Database _db;

  Future<void> putJson(String key, Object value) =>
      putString(key, jsonEncode(value));

  Future<Object?> getJson(String key) async {
    final s = await getString(key);
    return s == null ? null : jsonDecode(s);
  }

  Future<void> putString(String key, String value) => _db.insert('cache', {
    'key': key,
    'value': value,
    'updated_at': DateTime.now().millisecondsSinceEpoch,
  }, conflictAlgorithm: ConflictAlgorithm.replace);

  Future<String?> getString(String key) async {
    final rows = await _db.query('cache', where: 'key = ?', whereArgs: [key]);
    return rows.isEmpty ? null : rows.first['value'] as String;
  }

  Future<void> remove(String key) =>
      _db.delete('cache', where: 'key = ?', whereArgs: [key]);
}
