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
        backgroundColor: widget.controller.messageIsError ? deepRed : navy,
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
                  color: cream,
                  child: Row(
                    children: [
                      const Spacer(),
                      const Icon(Icons.calendar_today_outlined, size: 16, color: muted),
                      const SizedBox(width: 8),
                      Text(formatDate(todayIso()), style: const TextStyle(color: ink, fontWeight: FontWeight.w600)),
                      const SizedBox(width: 18),
                      _HeaderAction(
                        controller: controller,
                        page: AppPage.settings,
                        tooltip: 'Settings',
                        icon: Icons.settings_outlined,
                      ),
                      const SizedBox(width: 8),
                      _HeaderAction(
                        controller: controller,
                        page: AppPage.account,
                        tooltip: 'My Account: ${state.account.name}',
                        icon: Icons.person_outline,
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

}

class _Sidebar extends StatelessWidget {
  const _Sidebar({required this.controller});

  final InventoryController controller;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 244,
      decoration: const BoxDecoration(color: navy),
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
                  child: Text(
                    'National Commission of Senior Citizens\nRegion I',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, height: 1.25, color: cream),
                  ),
                ),
              ],
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 18),
            child: Divider(height: 1, thickness: 1, color: Color(0x40FFFFFF)),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.only(top: 16, bottom: 8),
              children: [
                _NavButton(controller: controller, page: AppPage.dashboard, icon: Icons.space_dashboard_outlined, label: 'Dashboard'),
                _NavButton(controller: controller, page: AppPage.inventory, icon: Icons.inventory_2_outlined, label: 'Inventory'),
                _NavButton(controller: controller, page: AppPage.purchases, icon: Icons.shopping_bag_outlined, label: 'Purchases'),
                _NavButton(controller: controller, page: AppPage.issuances, icon: Icons.outbox_outlined, label: 'Issuances'),
                _NavButton(controller: controller, page: AppPage.offices, icon: Icons.account_balance_outlined, label: 'Office Reference'),
                _NavButton(controller: controller, page: AppPage.reports, icon: Icons.description_outlined, label: 'Reports'),
                _NavButton(controller: controller, page: AppPage.backup, icon: Icons.backup_outlined, label: 'Backup & Restore'),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 20),
            child: Center(child: _LogoutButton(controller: controller)),
          ),
        ],
      ),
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
        color: selected ? tide : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () => controller.go(page),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                Icon(icon, size: 18, color: selected ? navy : cream),
                const SizedBox(width: 10),
                Text(label, style: TextStyle(fontWeight: selected ? FontWeight.w700 : FontWeight.w600, color: selected ? navy : cream)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HeaderAction extends StatelessWidget {
  const _HeaderAction({
    required this.controller,
    required this.page,
    required this.tooltip,
    required this.icon,
  });

  final InventoryController controller;
  final AppPage page;
  final String tooltip;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final selected = controller.page == page;
    return IconButton(
      tooltip: tooltip,
      onPressed: () => controller.go(page),
      style: IconButton.styleFrom(
        backgroundColor: selected ? tide : Colors.transparent,
        foregroundColor: navy,
        minimumSize: const Size(40, 40),
      ),
      icon: Icon(icon, size: 22),
    );
  }
}

class _LogoutButton extends StatelessWidget {
  const _LogoutButton({required this.controller});

  final InventoryController controller;

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Logout', textAlign: TextAlign.center),
        content: const Text(
          'Are you sure you want to log out?',
          textAlign: TextAlign.center,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: deepRed, foregroundColor: Colors.white),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Logout'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      controller.signOut();
    }
  }

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      onPressed: () => _confirmLogout(context),
      style: TextButton.styleFrom(
        foregroundColor: cream,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      icon: const Icon(Icons.logout, size: 18),
      label: const Text('Logout', style: TextStyle(fontWeight: FontWeight.w600)),
    );
  }
}
