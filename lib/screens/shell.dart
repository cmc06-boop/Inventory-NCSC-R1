import 'dart:ui' as ui show PathOperation;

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
  final _bridgeSpan = ValueNotifier<_BridgeGeometry?>(null);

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
                      _ProfileAction(
                        controller: controller,
                        name: state.account.name,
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

// The selected row geometry is measured in the shell's padded coordinates.
// Keep the complete row and its viewport separately when scrolling.
typedef _BridgeGeometry = ({Rect row, Rect viewport, bool compact});

const _glassOutlineColor = Color(0x88D6EAF6);
const double _glassOutlineWidth = 1.2;
const _lightGlass = LinearGradient(
  begin: Alignment.topCenter,
  end: Alignment.bottomCenter,
  colors: [Color(0x99FFFFFF), Color(0x80FFFFFF), Color(0x94FFFFFF)],
  stops: [0.0, 0.48, 1.0],
);

// One shape defines both the cutout in the sidebar and the glass bridge.
Path _tabShape(Rect row, bool compact) {
  final left = compact
      ? row.left + ((row.width - _sidebarTrailingSpace - 42) / 2).clamp(0.0, row.width).toDouble()
      : row.left + 8;
  final right = row.right;
  final top = row.top;
  final bottom = row.bottom;
  const inset = 8.0;
  const radius = 14.0;
  const joinRadius = 10.0;
  return Path()
    ..moveTo(right, top)
    ..quadraticBezierTo(right, top + inset, right - joinRadius, top + inset)
    ..lineTo(left + radius, top + inset)
    ..quadraticBezierTo(left, top + inset, left, top + inset + radius)
    ..lineTo(left, bottom - inset - radius)
    ..quadraticBezierTo(left, bottom - inset, left + radius, bottom - inset)
    ..lineTo(right - joinRadius, bottom - inset)
    ..quadraticBezierTo(right, bottom - inset, right, bottom);
}

/// White cards and tables sit on top of the same light-glass material as
/// the bridge. No overlapping fills or independent edge reflections.
class _GlassWorkspace extends StatelessWidget {
  const _GlassWorkspace({required this.child, required this.bridgeSpan});
  final Widget child;
  final ValueNotifier<_BridgeGeometry?> bridgeSpan;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      foregroundPainter: _WorkspaceOutlinePainter(bridgeSpan),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: DecoratedBox(
          decoration: const BoxDecoration(gradient: _lightGlass),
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

Paint _outlinePaint() => Paint()
  ..color = _glassOutlineColor
  ..style = PaintingStyle.stroke
  ..strokeWidth = _glassOutlineWidth;

class _WorkspaceOutlinePainter extends CustomPainter {
  _WorkspaceOutlinePainter(this.bridgeSpan) : super(repaint: bridgeSpan);
  final ValueNotifier<_BridgeGeometry?> bridgeSpan;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    final geometry = bridgeSpan.value;
    if (geometry != null) {
      final span = geometry.row.intersect(geometry.viewport);
      if (!span.isEmpty) {
        final clip = Path()
          ..fillType = PathFillType.evenOdd
          ..addRect(Rect.fromLTRB(-2, -2, size.width + 2, size.height + 2))
          ..addRect(Rect.fromLTRB(-2, span.top, 2, span.bottom));
        canvas.clipPath(clip, doAntiAlias: false);
      }
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        (Offset.zero & size).deflate(_glassOutlineWidth / 2),
        const Radius.circular(26 - _glassOutlineWidth / 2),
      ),
      _outlinePaint(),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _WorkspaceOutlinePainter oldDelegate) =>
      oldDelegate.bridgeSpan != bridgeSpan;
}

/// Paint the sidebar rim and navy surface with the selected tab cut out.
/// Then fill the cutout with the same vertical shader as the workspace.
/// The glass in the opening is therefore over the original shell gradient,
/// never over the sidebar's rim or its navy interior.
class _SidebarSurfacePainter extends CustomPainter {
  _SidebarSurfacePainter(this.bridgeSpan) : super(repaint: bridgeSpan);
  final ValueNotifier<_BridgeGeometry?> bridgeSpan;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    final panel = Rect.fromLTWH(0, 0, size.width - _sidebarGap, size.height);
    final outer = Path()..addRRect(RRect.fromRectAndRadius(panel, const Radius.circular(26)));
    final innerRect = panel.deflate(_glassInset);
    final inner = Path()..addRRect(RRect.fromRectAndRadius(innerRect, const Radius.circular(21)));
    final geometry = bridgeSpan.value;
    final Path? tab = geometry == null ? null : Path.combine(
      ui.PathOperation.intersect,
      _tabShape(geometry.row, geometry.compact),
      Path()..addRect(geometry.viewport),
    );

    // Neither the rim nor the interior may remain beneath the glass tab.
    Path cut(Path shape) => tab == null ? shape :
        Path.combine(ui.PathOperation.difference, shape, tab);

    canvas.drawPath(cut(outer), Paint()..shader = const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xB3B7D9ED), Color(0x50669BBC), Color(0x24669BBC), Color(0x80669BBC)],
      stops: [0, .22, .68, 1],
    ).createShader(panel));
    canvas.drawPath(cut(inner), Paint()..shader = const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFF286486), Color(0xFF003049), Color(0xFF002638), Color(0xFF174C68)],
      stops: [0, .27, .74, 1],
    ).createShader(innerRect));

    canvas.save();
    if (tab != null) {
      canvas.clipPath(Path.combine(
        ui.PathOperation.difference,
        Path()..addRect(bounds.inflate(2)),
        tab,
      ), doAntiAlias: false);
    }
    canvas.drawRRect(RRect.fromRectAndRadius(
      panel.deflate(_glassOutlineWidth / 2),
      const Radius.circular(26 - _glassOutlineWidth / 2),
    ), _outlinePaint());
    canvas.restore();

    if (tab != null && geometry != null) {
      canvas.drawPath(tab, Paint()..shader = _lightGlass.createShader(bounds));
      // Omit the right closing edge of the tab; the frame joins here.
      canvas.save();
      canvas.clipRect(Rect.fromLTRB(0, geometry.viewport.top,
        size.width - _glassOutlineWidth, geometry.viewport.bottom), doAntiAlias: false);
      canvas.drawPath(_tabShape(geometry.row, geometry.compact), _outlinePaint());
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _SidebarSurfacePainter oldDelegate) =>
      oldDelegate.bridgeSpan != bridgeSpan;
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
  final ValueNotifier<_BridgeGeometry?> bridgeSpan;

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
      _BridgeGeometry? span;
      if (panel is RenderBox && panel.hasSize && active is RenderBox && active.hasSize && menu is RenderBox && menu.hasSize) {
        final row = panel.globalToLocal(active.localToGlobal(Offset.zero)) & active.size;
        final viewport = panel.globalToLocal(menu.localToGlobal(Offset.zero)) & menu.size;
        if (!row.intersect(viewport).isEmpty) {
          span = (row: row, viewport: viewport, compact: panel.size.width - _sidebarGap - 2 * _glassInset < 226);
        }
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
          CustomPaint(
            key: _panelKey,
            painter: _SidebarSurfacePainter(widget.bridgeSpan),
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
      child: content,
    );
  }
}

/// Compact account control shared by the page headers.
class _ProfileAction extends StatelessWidget {
  const _ProfileAction({required this.controller, required this.name});

  final InventoryController controller;
  final String name;

  @override
  Widget build(BuildContext context) {
    final displayName = name.trim().isEmpty ? 'Admin' : name.trim();
    final initial = String.fromCharCode(displayName.runes.first).toUpperCase();

    return Tooltip(
      message: 'My Account: $displayName',
      child: TextButton(
        onPressed: () => _openManagementDialog(context, controller, AppPage.account),
        style: TextButton.styleFrom(
          foregroundColor: navy,
          backgroundColor: Colors.transparent,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          minimumSize: const Size(0, 40),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 15,
              backgroundColor: navy,
              foregroundColor: Colors.white,
              child: Text(
                initial,
                maxLines: 1,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(width: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 140),
              child: Text(
                displayName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
            ),
          ],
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
