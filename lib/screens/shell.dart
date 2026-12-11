import 'package:flutter/material.dart' show Canvas, CustomPaint, CustomPainter, Paint, Path;
import 'package:material_ui/material_ui.dart';

import '../state/inventory_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'account_page.dart';
import 'backup_page.dart';
import 'dashboard_page.dart';
import 'inventory_page.dart';
import 'issuances_page.dart';
import 'purchases_page.dart';
import 'reports_page.dart';
import 'rpci_page.dart';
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
      AppPage.rpci => RpciPage(controller: controller),
      AppPage.reports => ReportsPage(controller: controller),
      AppPage.offices || AppPage.settings || AppPage.backup || AppPage.account => DashboardPage(controller: controller),
    };

    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [tide, navy, Color(0xFF174C68)],
            stops: [0.0, 0.42, 1.0],
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Sidebar(controller: controller),
              Expanded(
                child: ClipRRect(
                  borderRadius: const BorderRadius.horizontal(right: Radius.circular(22)),
                  child: ColoredBox(
                    color: Colors.white,
                    child: PageHeaderActions(
                      actions: [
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
                      child: Theme(
                        data: Theme.of(context).copyWith(
                          dataTableTheme: Theme.of(context).dataTableTheme.copyWith(
                            dataRowMinHeight: 48,
                            dataRowMaxHeight: 64,
                          ),
                        ),
                        child: page,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

}

Future<void> _openManagementDialog(BuildContext context, InventoryController controller, AppPage page) async {
  if (controller.session == null) return;
  final content = switch (page) {
    AppPage.settings => SettingsPage(controller: controller),
    AppPage.backup => BackupPage(controller: controller),
    AppPage.account => AccountPage(controller: controller),
    _ => throw ArgumentError.value(page, 'page'),
  };
  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => content,
  );
}

class _Sidebar extends StatefulWidget {
  const _Sidebar({required this.controller});

  final InventoryController controller;

  @override
  State<_Sidebar> createState() => _SidebarState();
}

class _SidebarState extends State<_Sidebar> {
  bool _collapsed = false;
  static const _transition = Duration(milliseconds: 220);

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    return AnimatedContainer(
      duration: _transition,
      curve: Curves.easeInOutCubic,
      width: _collapsed ? 78 : 268,
      // A light-catching glass rim. No BackdropFilter or shader blur is
      // needed, keeping this decoration inexpensive on an office laptop.
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.horizontal(left: Radius.circular(26)),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xB3B7D9ED), Color(0x50669BBC), Color(0x24669BBC), Color(0x80669BBC)],
          stops: [0, .22, .68, 1],
        ),
        border: Border.all(color: const Color(0x88D6EAF6), width: 1.2),
        boxShadow: const [
          BoxShadow(color: Color(0x26001829), blurRadius: 8, offset: Offset(0, 3)),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(5, 5, 0, 5),
        child: DecoratedBox(
          decoration: const BoxDecoration(
            borderRadius: BorderRadius.horizontal(left: Radius.circular(21)),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF286486), Color(0xFF003049), Color(0xFF002638), Color(0xFF174C68)],
              stops: [0, .27, .74, 1],
            ),
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              // Use the actual animated width rather than the target width,
              // avoiding clipped text or flex overflow during the transition.
              final compact = constraints.maxWidth < 226;
              final toggle = IconButton(
                tooltip: _collapsed ? 'Expand sidebar' : 'Collapse sidebar',
                onPressed: () => setState(() => _collapsed = !_collapsed),
                style: IconButton.styleFrom(
                  foregroundColor: Colors.white,
                  backgroundColor: const Color(0x30669BBC),
                  minimumSize: const Size(30, 30),
                  fixedSize: const Size(30, 30),
                  padding: EdgeInsets.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                icon: Icon(_collapsed ? Icons.chevron_right : Icons.chevron_left, size: 19),
              );
              final logo = ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: Image.asset('assets/ncsc-logo.png', width: compact ? 40 : 44, height: compact ? 40 : 44, fit: BoxFit.contain),
              );
              Widget nav(AppPage page, IconData icon, String label) => _NavButton(
                controller: controller, page: page, icon: icon, label: label, compact: compact,
              );
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: EdgeInsets.fromLTRB(compact ? 6 : 12, 14, compact ? 6 : 10, 14),
                    child: compact
                      ? Column(children: [logo, const SizedBox(height: 10), toggle])
                      : Row(children: [
                          logo,
                          const SizedBox(width: 9),
                          const Expanded(
                            child: Text(
                              'National Commission of Senior Citizens\nRegion I',
                              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, height: 1.25, color: Colors.white),
                            ),
                          ),
                          const SizedBox(width: 5),
                          toggle,
                        ]),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12),
                    child: Divider(height: 1, thickness: 1, color: Color(0x40FFFFFF)),
                  ),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.only(top: 12, bottom: 8),
                      children: [
                        nav(AppPage.dashboard, Icons.space_dashboard_outlined, 'Dashboard'),
                        nav(AppPage.inventory, Icons.inventory_2_outlined, 'Inventory'),
                        nav(AppPage.purchases, Icons.shopping_bag_outlined, 'Purchases'),
                        nav(AppPage.issuances, Icons.outbox_outlined, 'Issuances'),
                        nav(AppPage.rpci, Icons.fact_check_outlined, 'RPCI'),
                        nav(AppPage.reports, Icons.description_outlined, 'Reports'),
                      ],
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12),
                    child: Divider(height: 1, thickness: 1, color: Color(0x40FFFFFF)),
                  ),
                  const SizedBox(height: 8),
                  nav(AppPage.backup, Icons.backup_outlined, 'Backup & Restore'),
                  Padding(
                    padding: const EdgeInsets.only(top: 4, bottom: 12),
                    child: Center(child: _LogoutButton(controller: controller, compact: compact)),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// White active tab with inverted curves at its right edge, visually joining
/// the main white workspace. Paint only the active tab, not the entire shell.
class _ActiveNavPainter extends CustomPainter {
  const _ActiveNavPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final path = Path()
      ..moveTo(w, 0)
      ..quadraticBezierTo(w, 8, w - 8, 8)
      ..lineTo(20, 8)
      ..quadraticBezierTo(0, 8, 0, h / 2)
      ..quadraticBezierTo(0, h - 8, 20, h - 8)
      ..lineTo(w - 8, h - 8)
      ..quadraticBezierTo(w, h - 8, w, h)
      ..close();
    canvas.drawPath(path, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant _ActiveNavPainter oldDelegate) => false;
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.controller, required this.page, required this.icon,
    required this.label, required this.compact,
  });

  final InventoryController controller;
  final AppPage page;
  final IconData icon;
  final String label;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final selected = controller.page == page;
    final foreground = selected ? navy : Colors.white;
    final button = Material(
      color: compact && selected ? Colors.white : Colors.transparent,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        hoverColor: selected ? const Color(0x14669BBC) : const Color(0x22669BBC),
        onTap: () {
          if (page == AppPage.backup) {
            _openManagementDialog(context, controller, page);
          } else {
            controller.go(page);
          }
        },
        child: SizedBox(
          height: compact ? 42 : 56,
          child: Row(
            mainAxisAlignment: compact ? MainAxisAlignment.center : MainAxisAlignment.start,
            children: [
              if (!compact) const SizedBox(width: 16),
              Icon(icon, size: 21, color: foreground),
              if (!compact) ...[
                const SizedBox(width: 11),
                Expanded(child: Text(label,
                  maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 13.5, fontWeight: selected ? FontWeight.w800 : FontWeight.w600, color: foreground),
                )),
                const SizedBox(width: 10),
              ],
            ],
          ),
        ),
      ),
    );
    if (compact) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Center(
          child: Tooltip(message: label, child: SizedBox(width: 42, child: button)),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(left: 8),
      child: selected
        ? CustomPaint(painter: const _ActiveNavPainter(), child: button)
        : Padding(padding: const EdgeInsets.only(right: 8), child: button),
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
    return IconButton(
      tooltip: tooltip,
      onPressed: () => _openManagementDialog(context, controller, page),
      style: IconButton.styleFrom(
        backgroundColor: Colors.transparent,
        foregroundColor: navy,
        minimumSize: const Size(40, 40),
      ),
      icon: Icon(icon, size: 22),
    );
  }
}

class _LogoutButton extends StatelessWidget {
  const _LogoutButton({required this.controller, required this.compact});

  final InventoryController controller;
  final bool compact;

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
    if (compact) {
      return IconButton(
        tooltip: 'Logout',
        onPressed: () => _confirmLogout(context),
        style: IconButton.styleFrom(foregroundColor: Colors.white),
        icon: const Icon(Icons.logout, size: 20),
      );
    }
    return TextButton.icon(
      onPressed: () => _confirmLogout(context),
      style: TextButton.styleFrom(
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      icon: const Icon(Icons.logout, size: 18),
      label: const Text('Logout', style: TextStyle(fontWeight: FontWeight.w600)),
    );
  }
}
