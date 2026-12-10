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
  final name = TextEditingController();
  final username = TextEditingController();
  final password = TextEditingController();
  final confirmation = TextEditingController();
  bool busy = false;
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
          final panelWidth = wide
              ? (constraints.maxWidth * .33).clamp(365.0, 530.0).toDouble()
              : (constraints.maxWidth - 40).clamp(0.0, 530.0).toDouble();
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
                  width: constraints.maxWidth - panelWidth - 64,
                  child: const IgnorePointer(
                    child: ExcludeSemantics(child: _AnimatedInventoryArtwork()),
                  ),
                ),
              SafeArea(
                child: Align(
                  alignment: wide ? Alignment.centerRight : Alignment.center,
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(20, 24, wide ? 42 : 20, 24),
                    child: SizedBox(
                      width: panelWidth,
                      child: _form(wide ? constraints.maxHeight * .78 : 0),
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
    final radius = BorderRadius.circular(48);
    return Container(
      constraints: BoxConstraints(minHeight: minHeight),
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFF7E9), Color(0xFFFFEBD5), Color(0xFFFDF3E4)],
        ),
        border: Border.all(color: Colors.white.withValues(alpha: .65)),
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
              padding: EdgeInsets.symmetric(horizontal: 46, vertical: widget.setup ? 24 : 43),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const _CubeMark(size: 45, color: deepRed),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text.rich(
                          const TextSpan(
                            text: 'Inventory ',
                            style: TextStyle(color: Color(0xFF091F2D)),
                            children: [TextSpan(text: 'System', style: TextStyle(color: deepRed))],
                          ),
                          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 7),
                  const Text('NCSC  •  REGION I', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 2, color: muted)),
                  SizedBox(height: widget.setup ? 15 : 32),
                  Text(
                    widget.setup ? 'Admin Account Setup' : 'Sign In',
                    style: TextStyle(fontSize: widget.setup ? 29 : 40, height: 1.1, fontWeight: FontWeight.w700, color: const Color(0xFF091F2D)),
                  ),
                  SizedBox(height: widget.setup ? 12 : 25),
                  if (widget.setup) ...[
                    _field('Full name', name, Icons.person_outline),
                    const SizedBox(height: 12),
                  ],
                  _field('Username', username, Icons.person_outline),
                  const SizedBox(height: 20),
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
                  SizedBox(height: widget.setup ? 18 : 38),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [Color(0xFFD20D27), Color(0xFF79000C)]),
                      borderRadius: BorderRadius.circular(40),
                      boxShadow: const [BoxShadow(color: Color(0x33780000), blurRadius: 18, offset: Offset(0, 9))],
                    ),
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        disabledBackgroundColor: Colors.transparent,
                        foregroundColor: Colors.white,
                        disabledForegroundColor: Colors.white70,
                        minimumSize: const Size(0, 61),
                        shape: const StadiumBorder(),
                      ),
                      onPressed: busy ? null : _submit,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Flexible(child: Text(
                            busy ? 'Please wait' : widget.setup ? 'Create admin account' : 'Sign In',
                            style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w700),
                          )),
                          const SizedBox(width: 12),
                          const Icon(Icons.arrow_forward_rounded, size: 23),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(height: widget.setup ? 15 : 27),
                  const Text('For Authorized NCSC Personnel Only',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 11, color: muted)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _field(String label, TextEditingController controller, IconData icon,
      {bool secret = false, bool last = false, bool toggle = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Color(0xFF091F2D))),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          enabled: !busy,
          obscureText: secret && !showPassword,
          textInputAction: last ? TextInputAction.done : TextInputAction.next,
          onSubmitted: last ? (_) => _submit() : null,
          decoration: InputDecoration(
            prefixIcon: Icon(icon, color: const Color(0xFF655C54), size: 21),
            suffixIcon: toggle ? IconButton(
              tooltip: showPassword ? 'Hide password' : 'Show password',
              onPressed: () => setState(() => showPassword = !showPassword),
              icon: Icon(showPassword ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: const Color(0xFF655C54)),
            ) : null,
            filled: true,
            fillColor: Colors.white.withValues(alpha: .26),
            contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 16),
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
    if (MediaQuery.of(context).disableAnimations || !TickerMode.of(context)) {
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

  // Keep all cards front-facing. Only their vertical position changes.
  // Cache the card artwork separately so each tick only moves its layer.
  Widget _floating(double phase, Widget child) => AnimatedBuilder(
    animation: _motion,
    child: RepaintBoundary(child: child),
    builder: (context, child) {
      final t = _motion.value * math.pi * 2 + phase;
      return Transform.translate(
        offset: Offset(0, _motion.isAnimating ? math.sin(t) * 6.5 : 0),
        transformHitTests: false,
        child: child,
      );
    },
  );

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.contain,
      child: SizedBox(
        width: 1000,
        height: 900,
        child: Stack(
          children: [
            const Positioned.fill(child: RepaintBoundary(child: CustomPaint(painter: _ArtworkLines()))),
            Positioned(
              left: 90, top: 84, right: 20,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _CubeMark(size: 61, color: Color(0xFFFFEBD3)),
                  const SizedBox(height: 8),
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
                  const Text('Manage stock, suppliers, and movement in one place.',
                    style: TextStyle(color: Color(0xFFF5EDE5), fontSize: 23, fontStyle: FontStyle.italic,
                      shadows: [Shadow(color: Colors.black87, blurRadius: 8)])),
                  const SizedBox(height: 20),
                  Container(width: 91, height: 5, decoration: BoxDecoration(
                    color: const Color(0xFFF91B36), borderRadius: BorderRadius.circular(5))),
                  const SizedBox(height: 9),
                  const Text('ILLUSTRATIVE PREVIEW  •  SAMPLE VALUES',
                    style: TextStyle(color: Color(0xFFE2D7C9), fontSize: 11, letterSpacing: 1.3,
                      fontWeight: FontWeight.w600)),
                ],
              ),
            ),
            Positioned(
              left: 64, top: 321, width: 398, height: 140,
              child: _floating(0, const _InventoryGlass(
                accent: Color(0xFFE74C55),
                warm: true,
                child: _InventoryMetric(icon: Icons.inventory_2_outlined, stacked: true, label: 'Total Stock', value: '12,860', accent: Color(0xFFFFEBD3), badge: '+8.4%', badgeColor: Color(0xFF176D61)),
              )),
            ),
            Positioned(
              left: 475, top: 294, width: 185, height: 114,
              child: _floating(1.6, const _InventoryGlass(
                accent: Color(0xFF69D6FF),
                child: _InventoryMetric(icon: Icons.local_shipping_outlined, label: 'Suppliers', value: '48', accent: Color(0xFF92E9FF), compact: true),
              )),
            ),
            Positioned(
              left: 675, top: 337, width: 255, height: 118,
              child: _floating(3.1, const _InventoryGlass(
                accent: Color(0xFFE3C8A2),
                child: _InventoryMetric(icon: Icons.inventory_2_outlined, cube: true, label: 'Low Stock', value: '15', accent: Color(0xFFFFD99D), badge: 'Attention', badgeColor: Color(0xFFC02332), compact: true),
              )),
            ),
            Positioned(
              left: 375, top: 470, width: 555, height: 185,
              child: RepaintBoundary(child: _InventoryGlass(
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
            Positioned(
              left: 565, top: 684, width: 360, height: 140,
              child: _floating(4.5, const _InventoryGlass(
                accent: Color(0xFFE8CFB3),
                child: Row(children: [
                  _ProductParcel(),
                  SizedBox(width: 17),
                  Expanded(child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Product A-102', style: TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w700)),
                      SizedBox(height: 6),
                      Text('SKU: A102-TR', style: TextStyle(color: Colors.white70, fontSize: 15)),
                      SizedBox(height: 5),
                      _ArtworkBadge(label: 'Qty: 240', color: Color(0xFF246785)),
                    ],
                  )),
                  Icon(Icons.check_circle, color: Color(0xFF43C7A8), size: 30),
                ]),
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
            Color(0xB5E76A62),
            Color(0xD35D2431),
            Color(0xC91D202D),
            Color(0xB72E1B2C),
          ]
        : [
            Color.alphaBlend(accent.withValues(alpha: .26), const Color(0x80233B4C)),
            const Color(0xC51A3040),
            const Color(0xC910202E),
            Color.alphaBlend(accent.withValues(alpha: .13), const Color(0x9B1D2D3C)),
          ];

    // Layered translucent fills and a fine reflective rim approximate the
    // reference's glass finish without blurring the scene on each frame.
    return Container(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: warm ? .24 : .12),
            blurRadius: 13,
          ),
          const BoxShadow(
            color: Color(0x55000000),
            blurRadius: 12,
            offset: Offset(0, 6),
          ),
        ],
      ),
      // A subtle reflection adds the glossy glass finish.
      child: Container(
        decoration: BoxDecoration(
          borderRadius: radius,
          border: Border.all(color: accent.withValues(alpha: .72), width: 1.3),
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
            colors: [Color(0x24FFFFFF), Color(0x00FFFFFF), Color(0x00FFFFFF), Color(0x0FFFFFFF)],
            stops: [0, .22, .80, 1],
          ),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 12),
        child: child,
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
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(18)),
    child: Text(label, style: const TextStyle(
      color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600, height: 1.1)),
  );
}

class _InventoryMetric extends StatelessWidget {
  const _InventoryMetric({required this.icon, required this.label, required this.value,
    required this.accent, this.badge, this.badgeColor, this.stacked = false,
    this.cube = false, this.compact = false});
  final IconData icon;
  final String label;
  final String value;
  final Color accent;
  final String? badge;
  final Color? badgeColor;
  final bool stacked;
  final bool cube;
  final bool compact;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      if (stacked)
        SizedBox(width: 72, height: 72, child: CustomPaint(painter: _StackedCubes(accent)))
      else if (cube)
        _CubeMark(size: 48, color: accent)
      else
        Icon(icon, color: accent, size: compact ? 39 : 46),
      SizedBox(width: compact ? 10 : 15),
      Expanded(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: TextStyle(color: Colors.white,
                fontSize: compact ? 18 : 22, height: 1.12, fontWeight: FontWeight.w500)),
              const SizedBox(height: 6),
              Row(mainAxisSize: MainAxisSize.min, children: [
                Text(value, style: TextStyle(color: const Color(0xFFFFF4E5),
                  fontSize: compact ? 32 : 40, height: 1.08, fontWeight: FontWeight.w700)),
                if (badge != null) ...[
                  const SizedBox(width: 10),
                  _ArtworkBadge(label: badge!, color: badgeColor ?? const Color(0xFF176D61)),
                ],
              ]),
            ],
          ),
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
    for (final p in const [Offset(4, 34), Offset(36, 34), Offset(20, 8)]) {
      canvas.save();
      canvas.translate(p.dx, p.dy);
      painter.paint(canvas, const Size(32, 36));
      canvas.restore();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _StackedCubes oldDelegate) => oldDelegate.color != color;
}

class _ProductParcel extends StatelessWidget {
  const _ProductParcel();

  @override
  Widget build(BuildContext context) => Container(
    width: 89, height: 95,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(16),
      gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
        colors: [Color(0x997A8C9B), Color(0xCC223643)]),
      border: Border.all(color: const Color(0x667F9AAA)),
    ),
    padding: const EdgeInsets.all(11),
    child: const CustomPaint(painter: _ParcelPainter()),
  );
}

class _ParcelPainter extends CustomPainter {
  const _ParcelPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 70, size.height / 70);
    final top = Path()..moveTo(3, 18)..lineTo(35, 5)..lineTo(67, 17)..lineTo(35, 32)..close();
    final left = Path()..moveTo(3, 18)..lineTo(35, 32)..lineTo(35, 65)..lineTo(3, 50)..close();
    final right = Path()..moveTo(35, 32)..lineTo(67, 17)..lineTo(67, 49)..lineTo(35, 65)..close();
    canvas.drawOval(const Rect.fromLTWH(5, 51, 62, 15), Paint()..color = const Color(0x66000000)..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 5));
    canvas.drawPath(top, Paint()..color = const Color(0xFFF5D39A));
    canvas.drawPath(left, Paint()..shader = const LinearGradient(colors: [Color(0xFFE4AC65), Color(0xFFBA743B)]).createShader(const Rect.fromLTWH(3, 18, 32, 47)));
    canvas.drawPath(right, Paint()..shader = const LinearGradient(colors: [Color(0xFFBD763B), Color(0xFFE1A254)]).createShader(const Rect.fromLTWH(35, 17, 32, 48)));
    final tape = Path()..moveTo(17, 12)..lineTo(48, 26)..lineTo(48, 40)..lineTo(56, 36)..lineTo(56, 22)..lineTo(25, 9)..close();
    canvas.drawPath(tape, Paint()..color = const Color(0xBFFFF0BE));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ParcelPainter oldDelegate) => false;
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

class _ArtworkLines extends CustomPainter {
  const _ArtworkLines();

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = const Color(0xA8EAC994)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3;
    final curve = Path()
      ..moveTo(-15, 610)
      ..cubicTo(100, 480, 155, 560, 240, 405)
      ..cubicTo(318, 260, 440, 245, 555, 305);
    canvas.drawPath(curve, line);
  }

  @override
  bool shouldRepaint(covariant _ArtworkLines oldDelegate) => false;
}
