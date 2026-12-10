import 'package:material_ui/material_ui.dart';

import '../format.dart';
import '../state/inventory_controller.dart';
import '../theme/app_theme.dart';
import 'account_page.dart';
import 'backup_page.dart';
import 'dashboard_page.dart';
import 'inventory_page.dart';
import 'issuances_page.dart';
import 'offices_page.dart';
import 'purchases_page.dart';
import 'reports_page.dart';
import 'settings_page.dart';

class InventoryShell extends StatefulWidget {
  const InventoryShell({super.key, required this.controller});

  final InventoryController controller;

  @override
  State<InventoryShell> createState() => _InventoryShellState();
}

class _InventoryShellState extends State<InventoryShell> {
  late int _seenMessage;

  @override
  void initState() {
    super.initState();
    _seenMessage = widget.controller.messageToken;
    widget.controller.addListener(_onChange);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onChange);
    super.dispose();
  }

  void _onChange() {
    final token = widget.controller.messageToken;
    if (token == _seenMessage || !mounted) return;
    _seenMessage = token;
    final text = widget.controller.message;
    if (text == null) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(text),
        backgroundColor: widget.controller.messageIsError ? const Color(0xFF912018) : const Color(0xFF1B4F8A),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final state = controller.state!;
    final page = switch (controller.page) {
      AppPage.dashboard => DashboardPage(controller: controller),
      AppPage.inventory => InventoryPage(controller: controller),
      AppPage.purchases => PurchasesPage(controller: controller),
      AppPage.issuances => IssuancesPage(controller: controller),
      AppPage.offices => OfficesPage(controller: controller),
      AppPage.reports => ReportsPage(controller: controller),
      AppPage.settings => SettingsPage(controller: controller),
      AppPage.backup => BackupPage(controller: controller),
      AppPage.account => AccountPage(controller: controller),
    };

    return Scaffold(
      body: Row(
        children: [
          _Sidebar(controller: controller),
          Expanded(
            child: Column(
              children: [
                Container(
                  height: 64,
                  padding: const EdgeInsets.symmetric(horizontal: 28),
                  decoration: const BoxDecoration(color: Colors.white, border: Border(bottom: BorderSide(color: line))),
                  child: Row(
                    children: [
                      Text('Supply Inventory  /  ${_label(controller.page)}', style: const TextStyle(color: muted, fontWeight: FontWeight.w600)),
                      const Spacer(),
                      const Icon(Icons.calendar_today_outlined, size: 16, color: muted),
                      const SizedBox(width: 8),
                      Text(formatDate(todayIso()), style: const TextStyle(color: ink, fontWeight: FontWeight.w600)),
                      const SizedBox(width: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(color: const Color(0xFFE8F5EE), borderRadius: BorderRadius.circular(999)),
                        child: const Text('Offline', style: TextStyle(color: Color(0xFF067647), fontWeight: FontWeight.w700, fontSize: 12)),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Theme(
                    data: Theme.of(context).copyWith(
                      dataTableTheme: Theme.of(context).dataTableTheme.copyWith(
                            dataRowMinHeight: state.settings.compact ? 36 : 48,
                            dataRowMaxHeight: state.settings.compact ? 44 : 64,
                          ),
                    ),
                    child: page,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _label(AppPage page) => switch (page) {
        AppPage.dashboard => 'Dashboard',
        AppPage.inventory => 'Inventory',
        AppPage.purchases => 'Purchases',
        AppPage.issuances => 'Issuances',
        AppPage.offices => 'Office Reference',
        AppPage.reports => 'Reports',
        AppPage.settings => 'Settings',
        AppPage.backup => 'Backup & Restore',
        AppPage.account => 'My Account',
      };
}

class _Sidebar extends StatelessWidget {
  const _Sidebar({required this.controller});

  final InventoryController controller;

  @override
  Widget build(BuildContext context) {
    final account = controller.state!.account.name;
    return Container(
      width: 272,
      decoration: const BoxDecoration(color: Colors.white, border: Border(right: BorderSide(color: line))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 12),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: Image.asset('assets/ncsc-logo.png', width: 46, height: 46, fit: BoxFit.contain),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('NCSC REGION I', style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 0.3, color: ink)),
                      Text('Supply Inventory', style: TextStyle(color: muted, fontSize: 12)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.only(bottom: 8),
              children: [
                const _NavLabel('Workspace'),
                _NavButton(controller: controller, page: AppPage.dashboard, icon: Icons.space_dashboard_outlined, label: 'Dashboard'),
                _NavButton(controller: controller, page: AppPage.inventory, icon: Icons.inventory_2_outlined, label: 'Inventory'),
                _NavButton(controller: controller, page: AppPage.purchases, icon: Icons.shopping_bag_outlined, label: 'Purchases'),
                _NavButton(controller: controller, page: AppPage.issuances, icon: Icons.outbox_outlined, label: 'Issuances'),
                _NavButton(controller: controller, page: AppPage.offices, icon: Icons.account_balance_outlined, label: 'Office Reference'),
                _NavButton(controller: controller, page: AppPage.reports, icon: Icons.description_outlined, label: 'Reports'),
                const _NavLabel('Management'),
                _NavButton(controller: controller, page: AppPage.settings, icon: Icons.settings_outlined, label: 'Settings'),
                _NavButton(controller: controller, page: AppPage.backup, icon: Icons.backup_outlined, label: 'Backup & Restore'),
                const SizedBox(height: 18),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20),
                  child: Text('National Commission\nof Senior Citizens', style: TextStyle(color: muted, fontSize: 12, height: 1.35)),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 14),
            child: _AccountButton(controller: controller, name: account),
          ),
        ],
      ),
    );
  }
}

class _NavLabel extends StatelessWidget {
  const _NavLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 6),
      child: Text(text.toUpperCase(), style: const TextStyle(color: muted, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.6)),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({required this.controller, required this.page, required this.icon, required this.label});

  final InventoryController controller;
  final AppPage page;
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final selected = controller.page == page;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      child: Material(
        color: selected ? const Color(0xFFE8F0FB) : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () => controller.go(page),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                Icon(icon, size: 18, color: selected ? const Color(0xFF1B4F8A) : const Color(0xFF475467)),
                const SizedBox(width: 10),
                Text(label, style: TextStyle(fontWeight: selected ? FontWeight.w700 : FontWeight.w600, color: selected ? const Color(0xFF1B4F8A) : ink)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AccountButton extends StatelessWidget {
  const _AccountButton({required this.controller, required this.name});

  final InventoryController controller;
  final String name;

  @override
  Widget build(BuildContext context) {
    final selected = controller.page == AppPage.account;
    return Material(
      color: selected ? const Color(0xFFE8F0FB) : const Color(0xFFF8FAFC),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => controller.go(AppPage.account),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              const CircleAvatar(radius: 16, backgroundColor: Color(0xFF1B4F8A), child: Icon(Icons.person, size: 16, color: Colors.white)),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('My Account', style: TextStyle(fontSize: 12, color: muted)),
                    Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, color: ink)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
