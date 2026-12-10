import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

import '../models/inventory_models.dart';
import 'inventory_database.dart';

/// Consistent SQLite snapshots. The live database file is never replaced in place.
class InventoryBackup {
  InventoryBackup(this.db);

  final InventoryDatabase db;

  static const lastBackupKey = 'lastBackup';

  String? get lastBackup {
    final rows = db.connection.select('SELECT value FROM settings WHERE key = ?', [lastBackupKey]);
    return rows.isEmpty ? null : rows.single['value'] as String;
  }

  String create(String folder, {bool safety = false}) {
    if (db.path == ':memory:') {
      throw InventoryException('Backups require the database file on this computer.');
    }
    final stamp = DateTime.now().toIso8601String().replaceAll(':', '-').replaceAll('.', '-');
    final name = 'NCSC-R1-Inventory-${safety ? 'Before-Restore' : 'Backup'}-$stamp.db';
    final temporary = Directory(folder).createTempSync('.ncsc-backup-');
    File? destination;
    try {
      final snapshot = p.join(temporary.path, 'snapshot.db');
      db.connection.execute('VACUUM INTO ?', [snapshot]);
      final source = sqlite3.open(snapshot, mode: OpenMode.readOnly);
      try {
        _validate(source);
      } finally {
        source.close();
      }
      final output = File(p.join(folder, name));
      output.createSync(exclusive: true);
      destination = output;
      File(snapshot).copySync(output.path);
      final handle = output.openSync(mode: FileMode.append);
      try {
        handle.flushSync();
      } finally {
        handle.closeSync();
      }
      if (!safety) {
        db.connection.execute(
          'INSERT INTO settings(key, value) VALUES (?, ?) ON CONFLICT(key) DO UPDATE SET value = excluded.value',
          [lastBackupKey, DateTime.now().toIso8601String()],
        );
      }
      return output.path;
    } on InventoryException {
      if (destination != null) {
        try {
          destination.deleteSync();
        } on FileSystemException {
          // Keep the original error.
        }
      }
      rethrow;
    } catch (_) {
      if (destination != null) {
        try {
          destination.deleteSync();
        } on FileSystemException {
          // Keep the original error.
        }
      }
      throw InventoryException('Backup failed. Check the destination and available disk space.');
    } finally {
      try {
        temporary.deleteSync(recursive: true);
      } on FileSystemException {
        // Cleanup is best effort.
      }
    }
  }

  /// Copies every table inside one transaction. A failed import rolls back the live database.
  String restore(String path) {
    if (db.path == ':memory:' || !File(path).existsSync()) {
      throw InventoryException('Select an existing backup database.');
    }
    if (FileSystemEntity.identicalSync(path, db.path)) {
      throw InventoryException('Select a backup, not the active database.');
    }
    late final Database source;
    try {
      source = sqlite3.open(path, mode: OpenMode.readOnly);
    } on SqliteException {
      throw InventoryException('The backup is damaged or unreadable.');
    }
    try {
      source.execute('PRAGMA trusted_schema = OFF');
      source.execute('BEGIN');
      _validate(source);
      final folder = Directory(p.join(p.dirname(db.path), 'restore-safety'));
      folder.createSync(recursive: true);
      final safetyPath = create(folder.path, safety: true);
      db.connection.execute('BEGIN');
      try {
        for (final table in InventoryDatabase.tables.reversed) {
          db.connection.execute('DELETE FROM "$table"');
        }
        for (final table in InventoryDatabase.tables) {
          final columns = db.connection.select('PRAGMA table_info($table)').map((row) => '"${row['name']}"').join(',');
          final count = db.connection.select('PRAGMA table_info($table)').length;
          final placeholders = List.filled(count, '?').join(',');
          for (final row in source.select('SELECT $columns FROM "$table"')) {
            db.connection.execute('INSERT INTO "$table" ($columns) VALUES ($placeholders)', row.values.toList());
          }
        }
        db.connection.execute(
          'INSERT INTO settings(key, value) VALUES (?, ?) ON CONFLICT(key) DO UPDATE SET value = excluded.value',
          [lastBackupKey, DateTime.now().toIso8601String()],
        );
        if (db.connection.select('PRAGMA quick_check').any((row) => row.values.first != 'ok')) {
          throw InventoryException('The restored database failed the integrity check.');
        }
        db.connection.execute('COMMIT');
      } catch (error) {
        db.connection.execute('ROLLBACK');
        if (error is InventoryException) rethrow;
        throw InventoryException('The backup could not be restored.');
      }
      return safetyPath;
    } finally {
      source.close();
    }
  }

  void _validate(Database source) {
    late final List<Row> check;
    try {
      check = source.select('PRAGMA quick_check');
    } on SqliteException {
      throw InventoryException('The backup is damaged or unreadable.');
    }
    if (check.any((row) => row.values.first != 'ok')) {
      throw InventoryException('The backup is damaged or unreadable.');
    }
    final tables = source.select("SELECT name FROM sqlite_master WHERE type = 'table' AND name NOT LIKE 'sqlite_%'").map((row) => row['name']).toSet();
    if (tables.length != InventoryDatabase.tables.length || !tables.containsAll(InventoryDatabase.tables)) {
      throw InventoryException('This is not a compatible NCSC inventory backup.');
    }
    for (final table in InventoryDatabase.tables) {
      final expected = db.connection.select('PRAGMA table_info($table)').map((row) => '${row['name']}:${row['type']}').join('|');
      final actual = source.select('PRAGMA table_info($table)').map((row) => '${row['name']}:${row['type']}').join('|');
      if (actual != expected) {
        throw InventoryException('The backup uses an incompatible database version.');
      }
    }
    final admins = source.select("SELECT password_hash FROM users WHERE role = 'Admin' AND active = 1");
    if (!admins.any((row) {
      final hash = row['password_hash'];
      return hash is String && RegExp(r'^[0-9a-fA-F]+\$[0-9a-fA-F]{64}$').hasMatch(hash);
    })) {
      throw InventoryException('The backup has no valid active administrator account.');
    }
  }
}
