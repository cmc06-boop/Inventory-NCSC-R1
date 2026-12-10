import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

import '../logic/inventory_engine.dart';
import '../models/inventory_models.dart';
import 'passwords.dart';

class SessionUser {
  SessionUser({required this.id, required this.username, required this.name, required this.email, required this.designation});

  final int id;
  final String username;
  final String name;
  final String email;
  final String designation;
}

class InventoryDatabase {
  InventoryDatabase._(this.connection, this.path);

  final Database connection;
  final String path;

  static const tables = [
    'users',
    'items',
    'offices',
    'purchases',
    'purchase_lines',
    'ris_requests',
    'request_lines',
    'releases',
    'release_lines',
    'reports',
    'audit_log',
    'settings',
  ];

  static InventoryDatabase open(String path) {
    if (path != ':memory:') Directory(p.dirname(path)).createSync(recursive: true);
    final db = InventoryDatabase._(sqlite3.open(path), path);
    db.connection.execute('PRAGMA foreign_keys = ON');
    db.connection.execute('PRAGMA journal_mode = WAL');
    db.connection.execute(_schema);
    return db;
  }

  static String defaultPath() {
    final local = Platform.environment['LOCALAPPDATA'] ?? Directory.current.path;
    return p.join(local, 'NCSC Region I Supply Inventory', 'inventory.db');
  }

  void close() => connection.close();

  bool get needsAccount => connection.select('SELECT id FROM users LIMIT 1').isEmpty;

  bool get isEmptyInventory => connection.select('SELECT id FROM items LIMIT 1').isEmpty;

  Future<SessionUser> createAdmin(String name, String username, String password) async {
    if (!needsAccount) throw InventoryException('An administrator account already exists. Sign in instead.');
    final cleanName = name.trim();
    final cleanUser = username.trim();
    if (cleanName.isEmpty || cleanName.length > 120) throw InventoryException('Enter the administrator name.');
    if (cleanUser.length > 64 || !RegExp(r'^[A-Za-z0-9][A-Za-z0-9._-]*$').hasMatch(cleanUser)) {
      throw InventoryException('Use a username with letters, numbers, dots, or dashes.');
    }
    if (password.length < 12) throw InventoryException('Use at least 12 characters for the password.');
    final hash = await Passwords.hash(password);
    connection.execute(
      "INSERT INTO users(name, username, password_hash, email, designation, role, active) VALUES (?, ?, ?, '', '', 'Admin', 1)",
      [cleanName, cleanUser, hash],
    );
    return signIn(cleanUser, password);
  }

  Future<SessionUser> signIn(String username, String password) async {
    final rows = connection.select('SELECT * FROM users WHERE username = ? COLLATE NOCASE', [username.trim()]);
    if (rows.isEmpty || rows.first['active'] != 1 || !await Passwords.verify(password, rows.first['password_hash'] as String)) {
      throw InventoryException('The username or password is not correct.');
    }
    return _user(rows.first);
  }

  SessionUser userById(int id) {
    final rows = connection.select('SELECT * FROM users WHERE id = ? AND active = 1', [id]);
    if (rows.isEmpty) throw InventoryException('The signed-in account is no longer available.');
    return _user(rows.first);
  }

  Future<void> confirmAdminPassword(int userId, String password) async {
    final rows = connection.select(
      "SELECT password_hash FROM users WHERE id = ? AND active = 1 AND role = 'Admin'",
      [userId],
    );
    if (rows.isEmpty || !await Passwords.verify(password, rows.first['password_hash'] as String)) {
      throw InventoryException('The current administrator password is not correct.');
    }
    final fresh = connection.select(
      "SELECT password_hash FROM users WHERE id = ? AND active = 1 AND role = 'Admin'",
      [userId],
    );
    if (fresh.isEmpty || fresh.first['password_hash'] != rows.first['password_hash']) {
      throw InventoryException('Your account changed. Sign in again.');
    }
  }

  Future<void> changePassword(int userId, String current, String next) async {
    final rows = connection.select('SELECT password_hash FROM users WHERE id = ? AND active = 1', [userId]);
    if (rows.isEmpty || !await Passwords.verify(current, rows.first['password_hash'] as String)) {
      throw InventoryException('The current password is not correct.');
    }
    if (next.length < 12) throw InventoryException('Use at least 12 characters for the new password.');
    if (await Passwords.verify(next, rows.first['password_hash'] as String)) {
      throw InventoryException('Choose a new password that is different from the current one.');
    }
    connection.execute('UPDATE users SET password_hash = ? WHERE id = ?', [await Passwords.hash(next), userId]);
  }

  void updateProfile(int userId, AccountProfile account) {
    connection.execute(
      'UPDATE users SET name = ?, email = ?, designation = ? WHERE id = ?',
      [account.name, account.email, account.designation, userId],
    );
  }

  InventoryState load(SessionUser user) {
    final settings = _settings();
    final state = InventoryState(
      schema: int.tryParse(settings['schema'] ?? '') ?? 4,
      items: [
        for (final row in connection.select('SELECT * FROM items ORDER BY position'))
          SupplyItem(
            id: row['id'] as String,
            stockNo: row['stock_no'] as String,
            article: row['article'] as String,
            description: row['description'] as String,
            unit: row['unit'] as String,
            reorder: row['reorder'] as int,
            openingQty: row['opening_qty'] as int,
            openingCost: (row['opening_cost'] as num).toDouble(),
            openingDate: row['opening_date'] as String,
          ),
      ],
      offices: [
        for (final row in connection.select('SELECT * FROM offices ORDER BY position'))
          Office(
            id: row['id'] as String,
            code: row['code'] as String,
            name: row['name'] as String,
            contact: row['contact'] as String,
            active: row['active'] == 1,
          ),
      ],
      purchases: [
        for (final row in connection.select('SELECT * FROM purchases ORDER BY position'))
          Purchase(
            id: row['id'] as String,
            reference: row['reference'] as String,
            date: row['date'] as String,
            supplier: row['supplier'] as String,
            invoice: row['invoice'] as String,
            notes: row['notes'] as String,
            createdAt: row['created_at'] as String,
            active: row['active'] == 1,
            sequence: row['sequence'] as int,
            lines: _lines('purchase_lines', 'purchase_id', row['id'] as String, withCost: true),
          ),
      ],
      requests: [
        for (final row in connection.select('SELECT * FROM ris_requests ORDER BY position'))
          RisRequest(
            id: row['id'] as String,
            reference: row['reference'] as String,
            date: row['date'] as String,
            officeId: row['office_id'] as String,
            createdAt: row['created_at'] as String,
            active: row['active'] == 1,
            legacy: row['legacy'] == 1,
            lines: _lines('request_lines', 'request_id', row['id'] as String, withCost: false),
          ),
      ],
      issuances: [
        for (final row in connection.select('SELECT * FROM releases ORDER BY position'))
          Issuance(
            id: row['id'] as String,
            requestId: row['request_id'] as String,
            reference: row['reference'] as String,
            officeId: row['office_id'] as String,
            date: row['date'] as String,
            receivedBy: row['received_by'] as String,
            purpose: row['purpose'] as String,
            notes: row['notes'] as String,
            createdAt: row['created_at'] as String,
            sequence: row['sequence'] as int,
            active: row['active'] == 1,
            lines: _lines('release_lines', 'release_id', row['id'] as String, withCost: false),
          ),
      ],
      reports: [
        for (final row in connection.select('SELECT body FROM reports ORDER BY position'))
          Map<String, dynamic>.from(jsonDecode(row['body'] as String) as Map),
      ],
      audit: [
        for (final row in connection.select('SELECT * FROM audit_log ORDER BY position'))
          AuditEntry(
            id: row['id'] as String,
            at: row['at'] as String,
            action: row['action'] as String,
            details: row['details'] as String,
            user: row['user_name'] as String,
          ),
      ],
      account: AccountProfile(name: user.name, email: user.email, designation: user.designation),
      settings: OrgSettings(
        entity: settings['entity'] ?? '',
        fundCluster: settings['fundCluster'] ?? '',
        inventoryType: settings['inventoryType'] ?? '',
        accountableOfficer: settings['accountableOfficer'] ?? '',
        designation: settings['designation'] ?? '',
        assumptionDate: settings['assumptionDate'] ?? '',
        committee: settings['committee'] ?? '',
        head: settings['head'] ?? '',
        coa: settings['coa'] ?? '',
        compact: settings['compact'] == '1',
      ),
      lastBackup: settings['lastBackup'],
    );
    InventoryEngine.validate(state);
    return state;
  }

  void save(InventoryState state, {int? userId}) {
    connection.execute('BEGIN');
    try {
      for (final table in ['purchase_lines', 'request_lines', 'release_lines', 'purchases', 'ris_requests', 'releases', 'items', 'offices', 'reports', 'audit_log']) {
        connection.execute('DELETE FROM $table');
      }
      for (var index = 0; index < state.items.length; index++) {
        final item = state.items[index];
        connection.execute(
          'INSERT INTO items(id, position, stock_no, article, description, unit, reorder, opening_qty, opening_cost, opening_date) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
          [item.id, index, item.stockNo, item.article, item.description, item.unit, item.reorder, item.openingQty, item.openingCost, item.openingDate],
        );
      }
      for (var index = 0; index < state.offices.length; index++) {
        final office = state.offices[index];
        connection.execute(
          'INSERT INTO offices(id, position, code, name, contact, active) VALUES (?, ?, ?, ?, ?, ?)',
          [office.id, index, office.code, office.name, office.contact, office.active ? 1 : 0],
        );
      }
      for (var index = 0; index < state.purchases.length; index++) {
        final row = state.purchases[index];
        connection.execute(
          'INSERT INTO purchases(id, position, reference, date, supplier, invoice, notes, created_at, active, sequence) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
          [row.id, index, row.reference, row.date, row.supplier, row.invoice, row.notes, row.createdAt, row.active ? 1 : 0, row.sequence],
        );
        _insertLines('purchase_lines', 'purchase_id', row.id, row.lines, withCost: true);
      }
      for (var index = 0; index < state.requests.length; index++) {
        final row = state.requests[index];
        connection.execute(
          'INSERT INTO ris_requests(id, position, reference, date, office_id, created_at, active, legacy) VALUES (?, ?, ?, ?, ?, ?, ?, ?)',
          [row.id, index, row.reference, row.date, row.officeId, row.createdAt, row.active ? 1 : 0, row.legacy ? 1 : 0],
        );
        _insertLines('request_lines', 'request_id', row.id, row.lines, withCost: false);
      }
      for (var index = 0; index < state.issuances.length; index++) {
        final row = state.issuances[index];
        connection.execute(
          'INSERT INTO releases(id, position, request_id, reference, office_id, date, received_by, purpose, notes, created_at, sequence, active) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
          [row.id, index, row.requestId, row.reference, row.officeId, row.date, row.receivedBy, row.purpose, row.notes, row.createdAt, row.sequence, row.active ? 1 : 0],
        );
        _insertLines('release_lines', 'release_id', row.id, row.lines, withCost: false);
      }
      for (var index = 0; index < state.reports.length; index++) {
        final report = state.reports[index];
        connection.execute(
          'INSERT INTO reports(id, position, kind, title, created_at, body) VALUES (?, ?, ?, ?, ?, ?)',
          [report['id'] ?? 'report-$index', index, report['kind'] ?? '', report['title'] ?? '', report['createdAt'] ?? '', jsonEncode(report)],
        );
      }
      for (var index = 0; index < state.audit.length; index++) {
        final row = state.audit[index];
        connection.execute(
          'INSERT INTO audit_log(id, position, at, action, details, user_name) VALUES (?, ?, ?, ?, ?, ?)',
          [row.id, index, row.at, row.action, row.details, row.user],
        );
      }
      final settings = state.settings;
      _put('schema', '${state.schema}');
      _put('entity', settings.entity);
      _put('fundCluster', settings.fundCluster);
      _put('inventoryType', settings.inventoryType);
      _put('accountableOfficer', settings.accountableOfficer);
      _put('designation', settings.designation);
      _put('assumptionDate', settings.assumptionDate);
      _put('committee', settings.committee);
      _put('head', settings.head);
      _put('coa', settings.coa);
      _put('compact', settings.compact ? '1' : '0');
      if (state.lastBackup == null) {
        connection.execute("DELETE FROM settings WHERE key = 'lastBackup'");
      } else {
        _put('lastBackup', state.lastBackup!);
      }
      if (userId != null) updateProfile(userId, state.account);
      connection.execute('COMMIT');
    } catch (error) {
      connection.execute('ROLLBACK');
      rethrow;
    }
  }

  List<ItemLine> _lines(String table, String parentColumn, String parentId, {required bool withCost}) {
    return [
      for (final row in connection.select('SELECT * FROM $table WHERE $parentColumn = ? ORDER BY position', [parentId]))
        ItemLine(
          itemId: row['item_id'] as String,
          qty: row['qty'] as int,
          unitCost: withCost && row['unit_cost'] != null ? (row['unit_cost'] as num).toDouble() : null,
        ),
    ];
  }

  void _insertLines(String table, String parentColumn, String parentId, List<ItemLine> lines, {required bool withCost}) {
    for (var index = 0; index < lines.length; index++) {
      final line = lines[index];
      if (withCost) {
        connection.execute(
          'INSERT INTO $table(position, $parentColumn, item_id, qty, unit_cost) VALUES (?, ?, ?, ?, ?)',
          [index, parentId, line.itemId, line.qty, line.unitCost],
        );
      } else {
        connection.execute(
          'INSERT INTO $table(position, $parentColumn, item_id, qty) VALUES (?, ?, ?, ?)',
          [index, parentId, line.itemId, line.qty],
        );
      }
    }
  }

  Map<String, String> _settings() {
    return {for (final row in connection.select('SELECT key, value FROM settings')) row['key'] as String: row['value'] as String};
  }

  void _put(String key, String value) {
    connection.execute('INSERT INTO settings(key, value) VALUES (?, ?) ON CONFLICT(key) DO UPDATE SET value = excluded.value', [key, value]);
  }

  SessionUser _user(Row row) => SessionUser(
        id: row['id'] as int,
        username: row['username'] as String,
        name: row['name'] as String,
        email: row['email'] as String,
        designation: row['designation'] as String,
      );
}

const _schema = '''
CREATE TABLE IF NOT EXISTS users (
  id INTEGER PRIMARY KEY,
  name TEXT NOT NULL,
  username TEXT NOT NULL UNIQUE COLLATE NOCASE,
  password_hash TEXT NOT NULL,
  email TEXT NOT NULL DEFAULT '',
  designation TEXT NOT NULL DEFAULT '',
  role TEXT NOT NULL DEFAULT 'Admin',
  active INTEGER NOT NULL DEFAULT 1
);
CREATE TABLE IF NOT EXISTS items (
  id TEXT PRIMARY KEY,
  position INTEGER NOT NULL,
  stock_no TEXT NOT NULL,
  article TEXT NOT NULL,
  description TEXT NOT NULL,
  unit TEXT NOT NULL,
  reorder INTEGER NOT NULL,
  opening_qty INTEGER NOT NULL,
  opening_cost REAL NOT NULL,
  opening_date TEXT NOT NULL
);
CREATE TABLE IF NOT EXISTS offices (
  id TEXT PRIMARY KEY,
  position INTEGER NOT NULL,
  code TEXT NOT NULL,
  name TEXT NOT NULL,
  contact TEXT NOT NULL,
  active INTEGER NOT NULL
);
CREATE TABLE IF NOT EXISTS purchases (
  id TEXT PRIMARY KEY,
  position INTEGER NOT NULL,
  reference TEXT NOT NULL,
  date TEXT NOT NULL,
  supplier TEXT NOT NULL,
  invoice TEXT NOT NULL,
  notes TEXT NOT NULL,
  created_at TEXT NOT NULL,
  active INTEGER NOT NULL,
  sequence INTEGER NOT NULL
);
CREATE TABLE IF NOT EXISTS purchase_lines (
  id INTEGER PRIMARY KEY,
  position INTEGER NOT NULL,
  purchase_id TEXT NOT NULL REFERENCES purchases(id) ON DELETE CASCADE,
  item_id TEXT NOT NULL,
  qty INTEGER NOT NULL,
  unit_cost REAL
);
CREATE TABLE IF NOT EXISTS ris_requests (
  id TEXT PRIMARY KEY,
  position INTEGER NOT NULL,
  reference TEXT NOT NULL,
  date TEXT NOT NULL,
  office_id TEXT NOT NULL,
  created_at TEXT NOT NULL,
  active INTEGER NOT NULL,
  legacy INTEGER NOT NULL
);
CREATE TABLE IF NOT EXISTS request_lines (
  id INTEGER PRIMARY KEY,
  position INTEGER NOT NULL,
  request_id TEXT NOT NULL REFERENCES ris_requests(id) ON DELETE CASCADE,
  item_id TEXT NOT NULL,
  qty INTEGER NOT NULL
);
CREATE TABLE IF NOT EXISTS releases (
  id TEXT PRIMARY KEY,
  position INTEGER NOT NULL,
  request_id TEXT NOT NULL,
  reference TEXT NOT NULL,
  office_id TEXT NOT NULL,
  date TEXT NOT NULL,
  received_by TEXT NOT NULL,
  purpose TEXT NOT NULL,
  notes TEXT NOT NULL,
  created_at TEXT NOT NULL,
  sequence INTEGER NOT NULL,
  active INTEGER NOT NULL
);
CREATE TABLE IF NOT EXISTS release_lines (
  id INTEGER PRIMARY KEY,
  position INTEGER NOT NULL,
  release_id TEXT NOT NULL REFERENCES releases(id) ON DELETE CASCADE,
  item_id TEXT NOT NULL,
  qty INTEGER NOT NULL
);
CREATE TABLE IF NOT EXISTS reports (
  id TEXT PRIMARY KEY,
  position INTEGER NOT NULL,
  kind TEXT NOT NULL,
  title TEXT NOT NULL,
  created_at TEXT NOT NULL,
  body TEXT NOT NULL
);
CREATE TABLE IF NOT EXISTS audit_log (
  id TEXT PRIMARY KEY,
  position INTEGER NOT NULL,
  at TEXT NOT NULL,
  action TEXT NOT NULL,
  details TEXT NOT NULL,
  user_name TEXT NOT NULL
);
CREATE TABLE IF NOT EXISTS settings (
  key TEXT PRIMARY KEY,
  value TEXT NOT NULL
);
''';
