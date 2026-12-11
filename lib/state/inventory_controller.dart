import 'package:material_ui/material_ui.dart';

import '../data/inventory_database.dart';
import '../data/inventory_repository.dart';
import '../logic/inventory_engine.dart';
import '../models/inventory_models.dart';
import '../reports/report_builder.dart';

enum AppPage {
  dashboard,
  inventory,
  purchases,
  issuances,
  offices,
  rpci,
  reports,
  settings,
  backup,
  account,
}

class InventoryController extends ChangeNotifier {
  InventoryController(this._repository);

  final InventoryRepository _repository;
  InventoryState? state;
  SessionUser? session;
  String? storagePath;
  Object? loadError;
  bool ready = false;
  bool needsAccount = false;
  String? message;
  bool messageIsError = false;
  int messageToken = 0;
  AppPage page = AppPage.dashboard;

  Future<void> init() async {
    try {
      await _repository.open();
      storagePath = _repository.path;
      needsAccount = _repository.needsAccount;
      loadError = null;
    } catch (error) {
      loadError = error;
    }
    ready = true;
    notifyListeners();
  }

  Future<void> createAdmin(String name, String username, String password) async {
    session = await _repository.createAdmin(name, username, password);
    needsAccount = false;
    state = _repository.load();
    notifyListeners();
  }

  Future<void> signIn(String username, String password) async {
    session = await _repository.signIn(username, password);
    state = _repository.load();
    notifyListeners();
  }

  void signOut() {
    _repository.signOut();
    session = null;
    state = null;
    page = AppPage.dashboard;
    notifyListeners();
  }

  Future<bool> changePassword(String current, String next, String confirm) async {
    if (next != confirm) {
      _message('The new passwords do not match.', error: true);
      return false;
    }
    try {
      await _repository.changePassword(current, next);
    } on InventoryException catch (error) {
      _message(error.message, error: true);
      return false;
    }
    return update((state) => InventoryEngine.addAudit(state, 'Password changed', 'The administrator password was changed.'), 'Password changed.');
  }

  void go(AppPage next) {
    page = next;
    notifyListeners();
  }

  Future<bool> update(void Function(InventoryState state) change, String success) async {
    final current = state;
    if (current == null) return false;
    final next = InventoryState.fromJson(current.toJson());
    try {
      change(next);
    } on InventoryException catch (error) {
      _message(error.message, error: true);
      return false;
    } catch (error) {
      _message(error.toString(), error: true);
      return false;
    }
    state = next;
    _message(success);
    try {
      await _repository.save(next);
    } catch (error) {
      _message('The change is on screen, but the database could not be written. $error', error: true);
    }
    return true;
  }

  Future<bool> savePhysicalCount(Map<String, dynamic> report) async {
    final current = state;
    if (current == null || session == null) return false;
    if (!ReportBuilder.isMonthlyCount(report) || !ReportBuilder.isOpenMonth('${report['periodStart'] ?? ''}', '${report['periodEnd'] ?? ''}')) {
      _message('This month is closed or unavailable. Only the current month can accept physical counts.', error: true);
      return false;
    }
    final next = InventoryState.fromJson(current.toJson());
    next.reports.insert(0, report);
    InventoryEngine.addAudit(next, report['previousCountId'] == null ? 'Physical count saved' : 'Physical count corrected', '${report['title']} · ${report['asOf']}');
    try {
      await _repository.save(next);
    } catch (error) {
      _message('Physical count could not be saved: $error', error: true);
      return false;
    }
    state = next;
    _message('Physical count saved. Inventory balances were not changed.');
    return true;
  }

  Future<void> resetSample() async {
    final current = state;
    if (current == null) return;
    final copy = await _repository.writeSafetyCopy(current);
    final seeded = InventoryEngine.seed();
    state = seeded;
    loadError = null;
    await _repository.save(seeded);
    _message('Sample records restored. A safety copy was saved at ${copy.path}.');
  }

  Future<String> createBackup(String folder) async {
    if (state == null || session == null) throw InventoryException('Sign in before creating a backup.');
    final saved = _repository.createBackup(folder);
    state!.lastBackup = _repository.lastBackup;
    _message('Backup saved to $saved');
    return saved;
  }

  Future<void> restoreBackup(String path, String password) async {
    final account = session;
    if (account == null) throw InventoryException('Sign in before restoring a backup.');
    await _repository.confirmAdminPassword(account.id, password);
    final safety = _repository.restoreDatabase(path);
    _repository.signOut();
    session = null;
    state = null;
    page = AppPage.dashboard;
    _message('Backup restored. Sign in with the account saved in the backup. A safety copy is at $safety.');
  }

  void _message(String text, {bool error = false}) {
    message = text;
    messageIsError = error;
    messageToken++;
    notifyListeners();
  }
}
