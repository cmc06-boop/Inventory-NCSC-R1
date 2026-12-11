import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../logic/inventory_engine.dart';
import '../models/inventory_models.dart';
import 'inventory_backup.dart';
import 'inventory_database.dart';

class InventoryRepository {
  InventoryDatabase? _database;
  int? userId;

  InventoryDatabase get database {
    final current = _database;
    if (current == null) throw InventoryException('The inventory database is not open.');
    return current;
  }

  String get path => database.path;

  bool get needsAccount => database.needsAccount;

  Future<void> open() async {
    final db = InventoryDatabase.open(InventoryDatabase.defaultPath());
    _database = db;
    if (!db.isEmptyInventory) return;
    final legacy = await _legacyFile();
    if (legacy != null) {
      final decoded = jsonDecode(await legacy.readAsString());
      if (decoded is! Map) throw InventoryException('The saved inventory file is not valid.');
      final state = InventoryEngine.migrate(InventoryState.fromJson(decoded.map((key, value) => MapEntry(key.toString(), value))));
      InventoryEngine.retireObsoleteOffice(state);
      InventoryEngine.normalizeReorderPoints(state);
      InventoryEngine.validate(state);
      db.save(state);
      final imported = File('${legacy.path}.imported');
      if (await imported.exists()) await imported.delete();
      await legacy.rename(imported.path);
      return;
    }
    db.save(InventoryEngine.seed());
  }

  Future<SessionUser> createAdmin(String name, String username, String password) async {
    final user = await database.createAdmin(name, username, password);
    userId = user.id;
    return user;
  }

  Future<SessionUser> signIn(String username, String password) async {
    final user = await database.signIn(username, password);
    userId = user.id;
    return user;
  }

  void signOut() => userId = null;

  InventoryState load() {
    final id = userId;
    if (id == null) throw InventoryException('Sign in before opening the records.');
    final state = database.load(database.userById(id));
    final officeChanged = InventoryEngine.retireObsoleteOffice(state);
    final reorderChanged = InventoryEngine.normalizeReorderPoints(state);
    if (officeChanged || reorderChanged) {
      InventoryEngine.validate(state);
      database.save(state, userId: id);
    }
    return state;
  }

  Future<void> save(InventoryState state) async {
    InventoryEngine.normalizeReorderPoints(state);
    database.save(state, userId: userId);
  }

  Future<void> changePassword(String current, String next) async {
    final id = userId;
    if (id == null) throw InventoryException('Sign in before changing the password.');
    await database.changePassword(id, current, next);
  }

  Future<void> confirmAdminPassword(int userId, String password) => database.confirmAdminPassword(userId, password);

  String? get lastBackup => InventoryBackup(database).lastBackup;

  String createBackup(String folder) => InventoryBackup(database).create(folder);

  String restoreDatabase(String path) => InventoryBackup(database).restore(path);

  Future<void> saveTo(String path, InventoryState state) async {
    await writeFile(File(path), state);
  }

  Future<void> writeFile(File target, InventoryState state) async {
    await target.parent.create(recursive: true);
    final temporary = File('${target.path}.tmp');
    await temporary.writeAsString(const JsonEncoder.withIndent('  ').convert(state.toJson()));
    if (await target.exists()) await target.delete();
    await temporary.rename(target.path);
  }

  Future<File> writeSafetyCopy(InventoryState state) async {
    final stamp = DateTime.now().toIso8601String().replaceAll(':', '-');
    final copy = File(p.join(p.dirname(path), 'inventory-before-reset-$stamp.json'));
    await writeFile(copy, state);
    return copy;
  }

  Future<File?> _legacyFile() async {
    final directory = await getApplicationSupportDirectory();
    final file = File(p.join(directory.path, 'ncsc-region-i-inventory.json'));
    if (await file.exists()) return file;
    return null;
  }
}
