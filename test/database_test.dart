import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:inventory_ncsc_r1/data/inventory_backup.dart';
import 'package:inventory_ncsc_r1/data/inventory_database.dart';
import 'package:inventory_ncsc_r1/logic/inventory_engine.dart';
import 'package:inventory_ncsc_r1/models/inventory_models.dart';
import 'package:path/path.dart' as p;

void main() {
  test('sample records live in SQLite and the admin account is separate', () async {
    final db = InventoryDatabase.open(':memory:');
    addTearDown(db.close);
    db.save(InventoryEngine.seed());
    expect(db.needsAccount, isTrue);
    expect(db.isEmptyInventory, isFalse);

    final user = await db.createAdmin('Ada Admin', 'ada', 'correct-horse');
    final state = db.load(user);
    expect(state.items, hasLength(14));
    expect(state.purchases, isNotEmpty);
    expect(state.requests, isNotEmpty);
    expect(state.account.name, 'Ada Admin');
    expect(state.purchases.first.lines.first.unitCost, isNotNull);

    state.account.email = 'ada@ncsc.gov.ph';
    db.save(state, userId: user.id);
    expect(db.userById(user.id).email, 'ada@ncsc.gov.ph');
    expect(db.load(db.userById(user.id)).items, hasLength(14));

    await expectLater(db.signIn('ada', 'wrong-password'), throwsA(isA<InventoryException>()));
    expect((await db.signIn('Ada', 'correct-horse')).username, 'ada');
  });

  test('a database backup restores records and the administrator account', () async {
    final root = Directory.systemTemp.createTempSync('inv-backup-');
    addTearDown(() {
      if (root.existsSync()) root.deleteSync(recursive: true);
    });
    final db = InventoryDatabase.open(p.join(root.path, 'inventory.db'));
    addTearDown(db.close);
    db.save(InventoryEngine.seed());
    final user = await db.createAdmin('Ada Admin', 'ada', 'correct-horse');
    final original = db.load(user).items.first.description;
    final backup = InventoryBackup(db);
    final folder = Directory(p.join(root.path, 'backups'))..createSync();
    final saved = backup.create(folder.path);
    expect(File(saved).existsSync(), isTrue);
    expect(backup.lastBackup, isNotNull);

    final changed = db.load(user);
    changed.items.first.description = 'Changed after backup';
    db.save(changed, userId: user.id);
    expect(db.load(user).items.first.description, 'Changed after backup');

    await expectLater(db.confirmAdminPassword(user.id, 'wrong-password'), throwsA(isA<InventoryException>()));
    final junk = File(p.join(root.path, 'notes.db'))..writeAsStringSync('not a database');
    expect(() => backup.restore(junk.path), throwsA(isA<InventoryException>()));

    final safety = backup.restore(saved);
    expect(File(safety).existsSync(), isTrue);
    final restored = db.load(db.userById(user.id));
    expect(restored.items.first.description, original);
    expect(restored.items, hasLength(14));
    expect((await db.signIn('ada', 'correct-horse')).name, 'Ada Admin');
  });
}
