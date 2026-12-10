import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../state/inventory_controller.dart';
import '../theme/app_theme.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key, required this.controller, required this.setup});

  final InventoryController controller;
  final bool setup;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  static const _labelColor = Color(0xFF091F2D);
  static const _labelStyle = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: _labelColor,
  );

  final name = TextEditingController();
  final username = TextEditingController();
  final password = TextEditingController();
  final confirmation = TextEditingController();
  bool busy = false;
  bool _loginHovered = false;
  bool _panelHovered = false;
  bool showPassword = false;
  String? error;

  @override
  void dispose() {
    name.dispose();
    username.dispose();
    password.dispose();
    confirmation.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (widget.setup) {
        if (password.text != confirmation.text) {
          throw Exception('Passwords do not match.');
        }
        await widget.controller.createAdmin(name.text, username.text, password.text);
      } else {
        await widget.controller.signIn(username.text, password.text);
      }
    } catch (exception) {
      if (mounted) setState(() => error = '$exception'.replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF061C2B),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 850 && constraints.maxHeight >= 580;
          final reservedPanelWidth =
              (constraints.maxWidth * .33).clamp(365.0, 530.0).toDouble();
          final panelWidth = wide
              ? (reservedPanelWidth - 90).clamp(275.0, 440.0).toDouble()
              : (constraints.maxWidth - 40).clamp(0.0, 440.0).toDouble();
          return Stack(
            fit: StackFit.expand,
            children: [
              RepaintBoundary(
                child: Image.asset(
                  'assets/login-background.png',
                  fit: BoxFit.cover,
                  alignment: Alignment.center,
                  filterQuality: FilterQuality.high,
                  excludeFromSemantics: true,
                  errorBuilder: (context, error, stackTrace) =>
                      const ColoredBox(color: Color(0xFF061C2B)),
                ),
              ),
              if (wide)
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  width: constraints.maxWidth - reservedPanelWidth - 64,
                  child: const ExcludeSemantics(
                    child: _AnimatedInventoryArtwork(),
                  ),
                ),
              SafeArea(
                child: Align(
                  alignment: wide ? Alignment.centerRight : Alignment.center,
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(20, 24, wide ? 92 : 20, 24),
                    child: SizedBox(
                      width: panelWidth,
                      child: _form(wide ? constraints.maxHeight * (widget.setup ? .66 : .57) : 0),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _form(double minHeight) {
    final buttonHovered = !widget.setup && !busy && _loginHovered;
    final panelHovered = !widget.setup && _panelHovered;
    final duration = MediaQuery.of(context).disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 180);
    final radius = BorderRadius.circular(48);
    return MouseRegion(
      onEnter: widget.setup ? null : (_) => setState(() => _panelHovered = true),
      onExit: widget.setup ? null : (_) => setState(() => _panelHovered = false),
      child: AnimatedScale(
        scale: panelHovered ? 1.025 : 1.0,
        duration: duration,
        curve: Curves.easeOutCubic,
        child: AnimatedContainer(
          duration: duration,
          curve: Curves.easeOutCubic,
          constraints: BoxConstraints(minHeight: minHeight),
          decoration: BoxDecoration(
            borderRadius: radius,
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFFFF7E9), Color(0xFFFFEBD5), Color(0xFFFDF3E4)],
            ),
            border: Border.all(
              color: panelHovered ? const Color(0xFFD6AD77) : Colors.white.withValues(alpha: .65),
            ),
            boxShadow: const [
              BoxShadow(color: Color(0x66000000), blurRadius: 45, offset: Offset(0, 18)),
            ],
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: Stack(
              children: [
                const Positioned.fill(
                  child: IgnorePointer(child: CustomPaint(painter: _PanelArc())),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(28, widget.setup ? 20 : 24, 28, widget.setup ? 20 : 28),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: DecoratedBox(
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Color(0x26000000),
                                blurRadius: 9,
                                offset: Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Image.asset(
                            'assets/ncsc-logo.png',
                            width: 72,
                            height: 72,
                            fit: BoxFit.contain,
                            semanticLabel: 'NCSC logo',
                          ),
                        ),
                      ),
                      SizedBox(height: widget.setup ? 15 : 18),
                      Text(
                        widget.setup ? 'Admin Account Setup' : 'Login',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: widget.setup ? 29 : 27,
                          height: 1.1,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0,
                          color: _labelColor,
                        ),
                      ),
                      SizedBox(height: widget.setup ? 12 : 23),
                      if (widget.setup) ...[
                        _field('Full name', name, Icons.person_outline),
                        const SizedBox(height: 12),
                      ],
                      _field('Username', username, Icons.person_outline),
                      SizedBox(height: widget.setup ? 20 : 14),
                      _field('Password', password, Icons.lock_outline,
                        secret: true, last: !widget.setup, toggle: true),
                      if (widget.setup) ...[
                        const SizedBox(height: 12),
                        _field('Confirm password', confirmation, Icons.lock_outline, secret: true, last: true),
                        const SizedBox(height: 8),
                        const Text('Use at least 12 characters.', style: TextStyle(color: muted, fontSize: 12)),
                      ],
                      if (error != null) ...[
                        const SizedBox(height: 10),
                        Text(error!, style: const TextStyle(color: signal)),
                      ],
                      if (widget.controller.message != null) ...[
                        const SizedBox(height: 10),
                        Text(widget.controller.message!,
                          style: TextStyle(color: widget.controller.messageIsError ? signal : navy)),
                      ],
                      SizedBox(height: widget.setup ? 18 : 24),
                      Align(
                        alignment: Alignment.center,
                        child: SizedBox(
                          width: widget.setup ? double.infinity : 170,
                          child: MouseRegion(
                            cursor: !widget.setup && !busy ? SystemMouseCursors.click : SystemMouseCursors.basic,
                            onEnter: widget.setup ? null : (_) => setState(() => _loginHovered = true),
                            onExit: widget.setup ? null : (_) => setState(() => _loginHovered = false),
                            child: AnimatedScale(
                              scale: buttonHovered ? 1.04 : 1,
                              duration: duration,
                              curve: Curves.easeOutCubic,
                              child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(colors: [Color(0xFFD20D27), Color(0xFF79000C)]),
                                      borderRadius: BorderRadius.circular(40),
                                      boxShadow: const [
                                        BoxShadow(
                                          color: Color(0x33780000),
                                          blurRadius: 18,
                                          offset: Offset(0, 9),
                                        ),
                                      ],
                                    ),
                                    child: FilledButton(
                                      style: FilledButton.styleFrom(
                                        backgroundColor: Colors.transparent,
                                        disabledBackgroundColor: Colors.transparent,
                                        foregroundColor: Colors.white,
                                        disabledForegroundColor: Colors.white70,
                                        minimumSize: Size(0, widget.setup ? 61 : 40),
                                        tapTargetSize: widget.setup ? MaterialTapTargetSize.padded : MaterialTapTargetSize.shrinkWrap,
                                        padding: EdgeInsets.symmetric(horizontal: 16, vertical: widget.setup ? 14 : 5),
                                        shape: const StadiumBorder(),
                                      ).copyWith(
                                        overlayColor: widget.setup
                                            ? null
                                            : WidgetStateProperty.resolveWith<Color?>((states) {
                                                if (states.contains(WidgetState.pressed) ||
                                                    states.contains(WidgetState.focused)) {
                                                  return const Color(0x1FFFFFFF);
                                                }
                                                return Colors.transparent;
                                              }),
                                      ),
                                      onPressed: busy ? null : _submit,
                                      child: Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Flexible(child: Text(
                                            busy ? 'Please wait' : widget.setup ? 'Create admin account' : 'LOGIN',
                                            style: TextStyle(fontSize: widget.setup ? 21 : 17, fontWeight: FontWeight.w700),
                                          )),
                                          if (widget.setup) ...[
                                            const SizedBox(width: 12),
                                            const Icon(Icons.arrow_forward_rounded, size: 23),
                                          ],
                                        ],
                                      ),
                                    ),
                                  ),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(height: widget.setup ? 15 : 18),
                      const Text('For Authorized NCSC Personnel Only',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 11, color: muted)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _field(String label, TextEditingController controller, IconData icon,
      {bool secret = false, bool last = false, bool toggle = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: _labelStyle),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          enabled: !busy,
          obscureText: secret && !showPassword,
          textInputAction: last ? TextInputAction.done : TextInputAction.next,
          onSubmitted: last ? (_) => _submit() : null,
          decoration: InputDecoration(
            isDense: !widget.setup,
            prefixIcon: Icon(icon, color: const Color(0xFF655C54), size: widget.setup ? 21 : 19),
            prefixIconConstraints: BoxConstraints(minWidth: widget.setup ? 48 : 40, minHeight: widget.setup ? 48 : 38),
            suffixIconConstraints: BoxConstraints(minWidth: widget.setup ? 48 : 42, minHeight: widget.setup ? 48 : 38),
            suffixIcon: toggle ? IconButton(
              tooltip: showPassword ? 'Hide password' : 'Show password',
              style: widget.setup ? null : IconButton.styleFrom(minimumSize: const Size(40, 36), padding: const EdgeInsets.all(6), tapTargetSize: MaterialTapTargetSize.shrinkWrap),
              onPressed: () => setState(() => showPassword = !showPassword),
              icon: Icon(showPassword ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: const Color(0xFF655C54), size: widget.setup ? 24 : 19),
            ) : null,
            filled: true,
            fillColor: Colors.white.withValues(alpha: .26),
            contentPadding: EdgeInsets.symmetric(horizontal: 15, vertical: widget.setup ? 16 : 7),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(13), borderSide: const BorderSide(color: Color(0xFFD8C7B2))),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(13), borderSide: const BorderSide(color: signal, width: 1.5)),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(13)),
          ),
        ),
      ],
    );
  }
}

class _PanelArc extends CustomPainter {
  const _PanelArc();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final top = Path()
      ..moveTo(w * .57, 0)
      ..cubicTo(w * .71, h * .12, w * .93, h * .04, w, h * .21)
      ..lineTo(w, 0)..close();
    canvas.drawPath(top, Paint()..shader = const LinearGradient(
      colors: [Color(0x18FFFFFF), Color(0x66FFFFFF), Color(0x12C79F76)],
    ).createShader(Offset.zero & size));
    final edge = Path()..moveTo(w * .60, 0)
      ..cubicTo(w * .72, h * .15, w * .92, h * .06, w, h * .22);
    canvas.drawPath(edge, Paint()..color = const Color(0x99FFFFFF)
      ..style = PaintingStyle.stroke..strokeWidth = 1.5);
    final lower = Path()..moveTo(w * .46, h)
      ..cubicTo(w * .64, h * .93, w * .85, h * .94, w, h * .79);
    canvas.drawPath(lower, Paint()..color = const Color(0x80C6AC8B)
      ..style = PaintingStyle.stroke..strokeWidth = 1);
  }

  @override
  bool shouldRepaint(covariant _PanelArc oldDelegate) => false;
}

class _CubeMark extends StatelessWidget {
  const _CubeMark({required this.size, required this.color});
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(painter: _CubePainter(color)),
  );
}

class _CubePainter extends CustomPainter {
  const _CubePainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 48, size.height / 48);
    final paint = Paint()
      ..color = color
      ..strokeWidth = 3
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final cube = Path()
      ..moveTo(24, 3)
      ..lineTo(44, 14)
      ..lineTo(44, 34)
      ..lineTo(24, 45)
      ..lineTo(4, 34)
      ..lineTo(4, 14)
      ..close()
      ..moveTo(4, 14)
      ..lineTo(24, 25)
      ..lineTo(44, 14)
      ..moveTo(24, 25)
      ..lineTo(24, 45);
    canvas.drawPath(cube, paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _CubePainter oldDelegate) => color != oldDelegate.color;
}

class _AnimatedInventoryArtwork extends StatefulWidget {
  const _AnimatedInventoryArtwork();

  @override
  State<_AnimatedInventoryArtwork> createState() => _AnimatedInventoryArtworkState();
}

class _AnimatedInventoryArtworkState extends State<_AnimatedInventoryArtwork>
    with SingleTickerProviderStateMixin {
  late final AnimationController _motion;

  @override
  void initState() {
    super.initState();
    _motion = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations || !TickerMode.valuesOf(context).enabled) {
      _motion.stop();
      _motion.value = 0;
    } else if (!_motion.isAnimating) {
      _motion.repeat();
    }
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.contain,
      child: SizedBox(
        width: 1000,
        height: 900,
        child: Stack(
          children: [
            Positioned(
              left: 90, top: 178, right: 20,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text.rich(
                    TextSpan(text: 'Inventory ', children: [
                      TextSpan(text: 'System', style: TextStyle(color: Color(0xFFFF243A))),
                    ]),
                    style: TextStyle(
                      fontSize: 63, fontWeight: FontWeight.w700,
                      color: Color(0xFFFFF1DE), height: 1.05,
                      shadows: [Shadow(color: Colors.black54, blurRadius: 12)],
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text('Manage stock, and movement in one place',
                    style: TextStyle(color: Color(0xFFF5EDE5), fontSize: 23, fontStyle: FontStyle.italic,
                      shadows: [Shadow(color: Colors.black87, blurRadius: 8)])),
                ],
              ),
            ),
            Positioned(
              left: 64, top: 321, width: 296, height: 118,
              child: const _HoverMetricCard(
                accent: Color(0xFFE74C55),
                child: _InventoryGlass(
                accent: Color(0xFFE74C55),
                warm: true,
                child: _InventoryMetric(icon: Icons.inventory_2_outlined, stacked: true, label: 'Total Stock', value: '12,860', accent: Color(0xFFFFEBD3), badge: '+8.4%', badgeColor: Color(0xFFAC2634)),
              )),
            ),
            Positioned(
              left: 374, top: 321, width: 282, height: 118,
              child: const _HoverMetricCard(
                accent: Color(0xFF69D6FF),
                child: _InventoryGlass(
                accent: Color(0xFF69D6FF),
                child: _InventoryMetric(icon: Icons.local_shipping_outlined, label: 'Suppliers', value: '48', accent: Color(0xFFB5E5F8), badge: 'Active', badgeColor: Color(0xFF3F7997)),
              )),
            ),
            Positioned(
              left: 670, top: 321, width: 290, height: 118,
              child: const _HoverMetricCard(
                accent: Color(0xFFE3C8A2),
                child: _InventoryGlass(
                accent: Color(0xFFE3C8A2),
                child: _InventoryMetric(icon: Icons.inventory_2_outlined, cube: true, label: 'Low Stock', value: '15', accent: Color(0xFFFFD99D), badge: 'Attention', badgeColor: Color(0xFFC02332)),
              )),
            ),
            Positioned(
              left: 405, top: 452, width: 555, height: 185,
              child: _HoverMetricCard(
                accent: const Color(0xFFE4C9B6),
                child: _InventoryGlass(
                accent: const Color(0xFFE4C9B6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      const Icon(Icons.bar_chart_rounded, size: 31, color: Color(0xFF8EEBFF)),
                      const SizedBox(width: 10),
                      const Expanded(child: Text('Stock Movement', style: TextStyle(color: Colors.white, fontSize: 23, fontWeight: FontWeight.w700))),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(color: const Color(0x331D506A), borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0x667E9BAD))),
                        child: const Row(mainAxisSize: MainAxisSize.min, children: [
                          Text('Last 30 Days', style: TextStyle(color: Colors.white, fontSize: 14)),
                          SizedBox(width: 4), Icon(Icons.keyboard_arrow_down, size: 17, color: Colors.white),
                        ]),
                      ),
                    ]),
                    const SizedBox(height: 12),
                    Expanded(
                      child: Row(children: [
                        Expanded(
                          child: RepaintBoundary(
                            child: CustomPaint(
                              painter: _AnimatedStockLine(_motion),
                              isComplex: false,
                              willChange: true,
                              size: Size.infinite,
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text('+18.7%', style: TextStyle(color: Color(0xFF7CE6FF), fontSize: 29, fontWeight: FontWeight.w800)),
                            Text('vs. previous period', style: TextStyle(color: Colors.white70, fontSize: 13)),
                          ],
                        ),
                      ]),
                    ),
                  ],
                ),
              )),
            ),
          ],
        ),
      ),
    );
  }
}

class _InventoryGlass extends StatelessWidget {
  const _InventoryGlass({
    required this.accent,
    required this.child,
    this.warm = false,
  });

  final Color accent;
  final Widget child;
  final bool warm;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(23);
    final glass = warm
        ? const [
            Color(0x91AC3038),
            Color(0xA7441C28),
            Color(0xA01B1C25),
            Color(0x7B63232D),
          ]
        : [
            Color.alphaBlend(accent.withValues(alpha: .16), const Color(0x60233B4C)),
            const Color(0xA31A3040),
            const Color(0xA910202E),
            Color.alphaBlend(accent.withValues(alpha: .10), const Color(0x781D2D3C)),
          ];

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: warm ? .16 : .09),
            blurRadius: 10,
          ),
          const BoxShadow(
            color: Color(0x30000000),
            blurRadius: 8,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(
          fit: StackFit.passthrough,
          children: [
            // Blur only the background beneath each fixed glass panel.
            // Keep the chart's animated content in its own repaint layer.
            Positioned.fill(
              child: BackdropFilter(
                filter: ui.ImageFilter.blur(sigmaX: 7, sigmaY: 7),
                child: const SizedBox.expand(),
              ),
            ),
            Container(
              decoration: BoxDecoration(
                borderRadius: radius,
                border: Border.all(color: accent.withValues(alpha: .70), width: 1.3),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: glass,
                  stops: const [0, .29, .73, 1],
                ),
              ),
              foregroundDecoration: BoxDecoration(
                borderRadius: radius,
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x22FFFFFF), Color(0x00FFFFFF), Color(0x00FFFFFF), Color(0x0CFFFFFF)],
                  stops: [0, .23, .80, 1],
                ),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 12),
              child: child,
            ),
          ],
        ),
      ),
    );
  }
}

class _ArtworkBadge extends StatelessWidget {
  const _ArtworkBadge({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: color.withValues(alpha: .94),
      borderRadius: BorderRadius.circular(18),
    ),
    child: Text(label, maxLines: 1, style: const TextStyle(
      color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600, height: 1.1)),
  );
}

class _HoverMetricCard extends StatefulWidget {
  const _HoverMetricCard({required this.accent, required this.child});

  final Color accent;
  final Widget child;

  @override
  State<_HoverMetricCard> createState() => _HoverMetricCardState();
}

class _HoverMetricCardState extends State<_HoverMetricCard> {
  bool _hovered = false;

  void _setHover(bool value) {
    if (_hovered != value) setState(() => _hovered = value);
  }

  @override
  Widget build(BuildContext context) {
    final duration = MediaQuery.of(context).disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 180);
    return MouseRegion(
      onEnter: (_) => _setHover(true),
      onExit: (_) => _setHover(false),
      child: AnimatedScale(
        scale: _hovered ? 1.035 : 1.0,
        duration: duration,
        curve: Curves.easeOutCubic,
        child: Stack(
          fit: StackFit.expand,
          children: [
            RepaintBoundary(child: widget.child),
            IgnorePointer(
              child: AnimatedContainer(
                duration: duration,
                curve: Curves.easeOutCubic,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(23),
                  border: Border.all(
                    color: widget.accent.withValues(alpha: _hovered ? .95 : 0),
                    width: 1.8,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InventoryMetric extends StatelessWidget {
  const _InventoryMetric({
    required this.icon,
    required this.label,
    required this.value,
    required this.accent,
    required this.badge,
    required this.badgeColor,
    this.cube = false,
    this.stacked = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color accent;
  final String badge;
  final Color badgeColor;
  final bool cube;
  final bool stacked;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.center,
    children: [
      if (stacked)
        SizedBox.square(
          dimension: 46,
          child: CustomPaint(painter: _StackedCubes(accent)),
        )
      else if (cube)
        _CubeMark(size: 46, color: accent)
      else
        Icon(icon, size: 46, color: accent),
      const SizedBox(width: 11),
      Expanded(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white, fontSize: 20,
                height: 1.1, fontWeight: FontWeight.w500,
              )),
            const SizedBox(height: 7),
            LayoutBuilder(
              builder: (context, constraints) => FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: ConstrainedBox(
                  constraints: BoxConstraints(minWidth: constraints.maxWidth),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(value, style: const TextStyle(
                        color: Color(0xFFFFF4E5), fontSize: 34,
                        height: 1.05, fontWeight: FontWeight.w700,
                      )),
                      const SizedBox(width: 8),
                      _ArtworkBadge(label: badge, color: badgeColor),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

class _StackedCubes extends CustomPainter {
  const _StackedCubes(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 72, size.height / 72);
    final painter = _CubePainter(color);
    for (final origin in const [Offset(2, 34), Offset(36, 34), Offset(19, 4)]) {
      canvas.save();
      canvas.translate(origin.dx, origin.dy);
      painter.paint(canvas, const Size(34, 34));
      canvas.restore();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _StackedCubes oldDelegate) => oldDelegate.color != color;
}

class _AnimatedStockLine extends CustomPainter {
  _AnimatedStockLine(this.motion) : super(repaint: motion);
  final Animation<double> motion;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    if (w <= 8 || h <= 8) return;
    for (var i = 1; i < 4; i++) {
      final y = h * i / 4;
      canvas.drawLine(Offset(0, y), Offset(w, y), Paint()..color = const Color(0x2876BBDB));
    }
    final curve = Path()
      ..moveTo(3, h * .92)
      ..cubicTo(w * .14, h * .83, w * .15, h * .46, w * .30, h * .61)
      ..cubicTo(w * .48, h * .87, w * .47, h * .19, w * .65, h * .39)
      ..cubicTo(w * .79, h * .57, w * .84, h * .12, w - 5, h * .08);
    final fill = Path.from(curve)..lineTo(w - 5, h)..lineTo(3, h)..close();
    canvas.drawPath(fill, Paint()..shader = const LinearGradient(
      begin: Alignment.topCenter, end: Alignment.bottomCenter,
      colors: [Color(0xB53CCCFB), Color(0x003CCCFB)],
    ).createShader(Offset.zero & size));
    canvas.drawPath(curve, Paint()..color = const Color(0xFF8BE7FF)
      ..style = PaintingStyle.stroke..strokeWidth = 2.4);
    final metric = curve.computeMetrics().first;
    final t = (1 - math.cos(motion.value * math.pi * 2)) / 2;
    final tangent = metric.getTangentForOffset(metric.length * t);
    if (tangent != null) {
      final point = tangent.position;
      canvas.drawCircle(point, 11, Paint()..color = const Color(0x3354DFFF));
      canvas.drawCircle(point, 9, Paint()..color = const Color(0x5554DFFF));
      canvas.drawCircle(point, 7, Paint()..color = const Color(0xFF4DCBE9)..style = PaintingStyle.stroke..strokeWidth = 1.5);
      canvas.drawCircle(point, 4, Paint()..color = const Color(0xFFCDF8FF));
    }
  }

  @override
  bool shouldRepaint(covariant _AnimatedStockLine oldDelegate) => oldDelegate.motion != motion;
}
