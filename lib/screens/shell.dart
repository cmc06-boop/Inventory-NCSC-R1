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
  final _bridgeSpan = ValueNotifier<Rect?>(null);

  @override
  void initState() {
    super.initState();
    _seenMessage = widget.controller.messageToken;
    widget.controller.addListener(_onChange);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onChange);
    _bridgeSpan.dispose();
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
              _Sidebar(controller: controller, bridgeSpan: _bridgeSpan),
              Expanded(
                child: _GlassWorkspace(
                  bridgeSpan: _bridgeSpan,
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
            ],
          ),
        ),
      ),
    );
  }

}

/// A single frosted surface behind the opaque white cards and tables.
/// Only the narrow rim is layered, so the center remains translucent.
class _GlassWorkspace extends StatelessWidget {
  const _GlassWorkspace({required this.child, required this.bridgeSpan});
  final Widget child;
  final ValueNotifier<Rect?> bridgeSpan;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      foregroundPainter: _GlassOutlinePainter(bridgeSpan, sidebar: false),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: DecoratedBox(
          decoration: const BoxDecoration(
            borderRadius: BorderRadius.all(Radius.circular(26)),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0x99FFFFFF), Color(0x55FFFFFF), Color(0x80FFFFFF)],
              stops: [0.0, 0.48, 1.0],
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(_glassInset),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(21),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

const _glassOutlineColor = Color(0x88D6EAF6);
const double _glassOutlineWidth = 1.2;

// Paint the same frame outline on both panels, with an opening wherever
// the selected navigation tab crosses the gap.
class _GlassOutlinePainter extends CustomPainter {
  _GlassOutlinePainter(this.bridgeSpan, {required this.sidebar})
      : super(repaint: bridgeSpan);
  final ValueNotifier<Rect?> bridgeSpan;
  final bool sidebar;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    final span = bridgeSpan.value;
    if (span != null && !span.isEmpty) {
      final edge = sidebar ? size.width : 0.0;
      final clip = Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(Rect.fromLTRB(-2, -2, size.width + 2, size.height + 2))
        ..addRect(Rect.fromLTRB(edge - 2, span.top, edge + 2, span.bottom));
      canvas.clipPath(clip, doAntiAlias: false);
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        (Offset.zero & size).deflate(_glassOutlineWidth / 2),
        const Radius.circular(26 - _glassOutlineWidth / 2),
      ),
      Paint()
        ..color = _glassOutlineColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = _glassOutlineWidth,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _GlassOutlinePainter oldDelegate) =>
      oldDelegate.bridgeSpan != bridgeSpan || oldDelegate.sidebar != sidebar;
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

// Include the visual gap in the sidebar layout so the selected tab can
// paint across it without overflowing or being clipped by the menu viewport.
const double _sidebarGap = 10;
const double _glassInset = 6.2;
const double _sidebarTrailingSpace = _sidebarGap + _glassInset;

class _Sidebar extends StatefulWidget {
  const _Sidebar({required this.controller, required this.bridgeSpan});

  final InventoryController controller;
  final ValueNotifier<Rect?> bridgeSpan;

  @override
  State<_Sidebar> createState() => _SidebarState();
}

class _SidebarState extends State<_Sidebar> {
  bool _collapsed = false;
  static const _transition = Duration(milliseconds: 220);
  final _panelKey = GlobalKey();
  final _menuKey = GlobalKey();
  final _navKeys = {for (final page in AppPage.values) page: GlobalKey()};
  bool _updateScheduled = false;

  void _scheduleBridgeUpdate() {
    if (_updateScheduled) return;
    _updateScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _updateScheduled = false;
      if (!mounted) return;
      final panel = _panelKey.currentContext?.findRenderObject();
      final menu = _menuKey.currentContext?.findRenderObject();
      final active = _navKeys[widget.controller.page]?.currentContext?.findRenderObject();
      Rect? span;
      if (panel is RenderBox && panel.hasSize && active is RenderBox && active.hasSize && menu is RenderBox && menu.hasSize) {
        final origin = panel.globalToLocal(active.localToGlobal(Offset.zero));
        final viewport = panel.globalToLocal(menu.localToGlobal(Offset.zero)) & menu.size;
        final visible = (origin & active.size).intersect(viewport);
        if (!visible.isEmpty) span = visible;
      }
      if (widget.bridgeSpan.value != span) widget.bridgeSpan.value = span;
    });
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    _scheduleBridgeUpdate();
    return AnimatedContainer(
      duration: _transition,
      curve: Curves.easeInOutCubic,
      width: (_collapsed ? 78.0 : 268.0) + _sidebarGap,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // The glass enclosure remains a separate rounded panel.
          Positioned.fill(
            right: _sidebarGap,
            child: CustomPaint(
              key: _panelKey,
              foregroundPainter: _GlassOutlinePainter(widget.bridgeSpan, sidebar: true),
              child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(26),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xB3B7D9ED), Color(0x50669BBC), Color(0x24669BBC), Color(0x80669BBC)],
                  stops: [0, .22, .68, 1],
                ),
                boxShadow: const [
                  BoxShadow(color: Color(0x26001829), blurRadius: 8, offset: Offset(0, 3)),
                ],
              ),
              child: Padding(
                padding: const EdgeInsets.all(_glassInset),
                child: DecoratedBox(
                  decoration: const BoxDecoration(
                    borderRadius: BorderRadius.all(Radius.circular(21)),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF286486), Color(0xFF003049), Color(0xFF002638), Color(0xFF174C68)],
                      stops: [0, .27, .74, 1],
                    ),
                  ),
                ),
              ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(_glassInset, _glassInset, 0, _glassInset),
            child: LayoutBuilder(
              builder: (context, constraints) {
                _scheduleBridgeUpdate();
                final compact = constraints.maxWidth - _sidebarTrailingSpace < 226;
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
                  key: _navKeys[page], controller: controller, page: page, icon: icon, label: label, compact: compact,
                );
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: EdgeInsets.fromLTRB(compact ? 6 : 12, 14, _sidebarTrailingSpace + (compact ? 6 : 10), 14),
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
                      padding: EdgeInsets.only(left: 12, right: 12 + _sidebarTrailingSpace),
                      child: Divider(height: 1, thickness: 1, color: Color(0x40FFFFFF)),
                    ),
                    Expanded(
                      child: NotificationListener<ScrollNotification>(
                        onNotification: (_) {
                          _scheduleBridgeUpdate();
                          return false;
                        },
                        child: ListView(
                          key: _menuKey,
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
                    ),
                    const Padding(
                      padding: EdgeInsets.only(left: 12, right: 12 + _sidebarTrailingSpace),
                      child: Divider(height: 1, thickness: 1, color: Color(0x40FFFFFF)),
                    ),
                    const SizedBox(height: 8),
                    nav(AppPage.backup, Icons.backup_outlined, 'Backup & Restore'),
                    Padding(
                      padding: const EdgeInsets.only(top: 4, bottom: 12, right: _sidebarTrailingSpace),
                      child: Center(child: _LogoutButton(controller: controller, compact: compact)),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Draw a single translucent tab across the glass rim and the gap. Only the
/// selected navigation row bridges the two independently rounded panels.
class _ActiveNavPainter extends CustomPainter {
  const _ActiveNavPainter({required this.compact});

  final bool compact;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final left = compact
        ? ((w - _sidebarTrailingSpace - 42) / 2).clamp(0.0, w).toDouble()
        : 0.0;
    const inset = 8.0;
    const radius = 14.0;
    const joinRadius = 10.0;
    final path = Path()
      ..moveTo(w, 0)
      ..quadraticBezierTo(w, inset, w - joinRadius, inset)
      ..lineTo(left + radius, inset)
      ..quadraticBezierTo(left, inset, left, inset + radius)
      ..lineTo(left, h - inset - radius)
      ..quadraticBezierTo(left, h - inset, left + radius, h - inset)
      ..lineTo(w - joinRadius, h - inset)
      ..quadraticBezierTo(w, h - inset, w, h);
    // Match the light glass workspace rim at the bridge instead of
    // fading into opaque white.
    final bounds = Rect.fromLTWH(left, 0, w - left, h);
    final bridgeStart = ((w - _sidebarTrailingSpace - left) / (w - left))
        .clamp(0.0, 1.0).toDouble();
    final glass = Paint()
      ..shader = LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: const [Color(0x8CFFFFFF), Color(0x99FFFFFF), Color(0x99FFFFFF)],
        stops: [0.0, bridgeStart, 1.0],
      ).createShader(bounds);
    canvas.drawPath(path, glass);

    // A reflective upper highlight and a fine glass edge match the rim.
    final reflection = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0x38FFFFFF), Color(0x00FFFFFF)],
        stops: [0.0, 0.55],
      ).createShader(bounds);
    canvas.drawPath(path, reflection);
    // Leave the right edge open so it joins the workspace without a seam.
    final rim = Paint()
      ..color = _glassOutlineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = _glassOutlineWidth;
    canvas.drawPath(path, rim);
  }

  @override
  bool shouldRepaint(covariant _ActiveNavPainter oldDelegate) =>
      oldDelegate.compact != compact;
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    super.key,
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
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        hoverColor: selected ? const Color(0x14669BBC) : const Color(0x22669BBC),
        onTap: () {
          if (page == AppPage.backup) {
            _openManagementDialog(context, controller, page);
          } else {
            controller.go(page);
          }
        },
        child: SizedBox(
          height: compact ? 42 : 44,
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
    final content = Padding(
      padding: EdgeInsets.fromLTRB(0, 8, _sidebarTrailingSpace + (compact ? 0 : 8), 8),
      child: compact
        ? Center(child: Tooltip(message: label, child: SizedBox(width: 42, child: button)))
        : button,
    );
    return Padding(
      padding: EdgeInsets.only(left: compact ? 0 : 8),
      child: selected
        ? CustomPaint(painter: _ActiveNavPainter(compact: compact), child: content)
        : content,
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
