import 'dart:math' as math;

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
              Image.asset(
                'assets/login-background.png',
                fit: BoxFit.cover,
                alignment: Alignment.center,
                filterQuality: FilterQuality.high,
                excludeFromSemantics: true,
                errorBuilder: (context, error, stackTrace) =>
                    const ColoredBox(color: Color(0xFF061C2B)),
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
          colors: [Color(0xFFFCF3E5), Color(0xFFFFEAD0), Color(0xFFFFF6E8)],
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
            const Positioned(
              right: -76, top: -115,
              child: _PanelArc(),
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 38, vertical: widget.setup ? 25 : 48),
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
                          style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 7),
                  const Text('NCSC  •  REGION I', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 2, color: muted)),
                  SizedBox(height: widget.setup ? 15 : 32),
                  Text(
                    widget.setup ? 'Admin Account Setup' : 'Sign In',
                    style: TextStyle(fontSize: widget.setup ? 29 : 38, height: 1.1, fontWeight: FontWeight.w800, color: const Color(0xFF091F2D)),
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
                        minimumSize: const Size(0, 57),
                        shape: const StadiumBorder(),
                      ),
                      onPressed: busy ? null : _submit,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Flexible(child: Text(
                            busy ? 'Please wait' : widget.setup ? 'Create admin account' : 'Sign in',
                            style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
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
        Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF091F2D))),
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
            contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 14),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(13), borderSide: const BorderSide(color: Color(0xFFD8C7B2))),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(13), borderSide: const BorderSide(color: signal, width: 1.5)),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(13)),
          ),
        ),
      ],
    );
  }
}

class _PanelArc extends StatelessWidget {
  const _PanelArc();

  @override
  Widget build(BuildContext context) => Container(
    width: 280,
    height: 225,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: const Color(0xFFFFFFFF).withValues(alpha: .19),
      border: Border.all(color: Colors.white.withValues(alpha: .36)),
      boxShadow: const [BoxShadow(color: Color(0x18AE8A60), blurRadius: 24, offset: Offset(0, 12))],
    ),
  );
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
      duration: const Duration(seconds: 7),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) {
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

  Widget _floating(double phase, Widget child) => AnimatedBuilder(
    animation: _motion,
    child: child,
    builder: (context, child) => Transform.translate(
      offset: Offset(0, math.sin(_motion.value * math.pi * 2 + phase) * 5),
      child: child,
    ),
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
            Positioned(
              left: 105, top: 84, right: 20,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _CubeMark(size: 56, color: Color(0xFFFFEBD3)),
                  const SizedBox(height: 8),
                  const Text.rich(
                    TextSpan(text: 'Inventory ', children: [
                      TextSpan(text: 'System', style: TextStyle(color: Color(0xFFFF243A))),
                    ]),
                    style: TextStyle(
                      fontSize: 57, fontWeight: FontWeight.w800,
                      color: Color(0xFFFFF1DE), height: 1.05,
                      shadows: [Shadow(color: Colors.black54, blurRadius: 12)],
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text('Manage stock and movement in one place.',
                    style: TextStyle(color: Color(0xFFF5EDE5), fontSize: 22, fontStyle: FontStyle.italic,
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
              left: 68, top: 326, width: 382, height: 135,
              child: _floating(0, const _InventoryGlass(
                accent: Color(0xFFF45159),
                child: _InventoryMetric(icon: Icons.inventory_2_outlined, label: 'Total Stock', value: '12,860', accent: Color(0xFFFFEBD3)),
              )),
            ),
            Positioned(
              left: 430, top: 301, width: 192, height: 110,
              child: _floating(1.6, const _InventoryGlass(
                accent: Color(0xFF69D6FF),
                child: _InventoryMetric(icon: Icons.local_shipping_outlined, label: 'Suppliers', value: '48', accent: Color(0xFF92E9FF)),
              )),
            ),
            Positioned(
              left: 638, top: 338, width: 235, height: 113,
              child: _floating(3.1, const _InventoryGlass(
                accent: Color(0xFFE3C8A2),
                child: _InventoryMetric(icon: Icons.warning_amber_rounded, label: 'Low Stock', value: '15', accent: Color(0xFFFFD99D)),
              )),
            ),
            Positioned(
              left: 370, top: 472, width: 512, height: 175,
              child: _floating(2.1, _InventoryGlass(
                accent: const Color(0xFF75D9F4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(children: [
                      Icon(Icons.bar_chart_rounded, size: 31, color: Color(0xFF8EEBFF)),
                      SizedBox(width: 10),
                      Expanded(child: Text('Stock Movement', style: TextStyle(color: Colors.white, fontSize: 23, fontWeight: FontWeight.w700))),
                      Text('Last 30 Days', style: TextStyle(color: Colors.white70, fontSize: 14)),
                    ]),
                    const SizedBox(height: 12),
                    Expanded(
                      child: Row(children: [
                        Expanded(
                          child: RepaintBoundary(
                            child: CustomPaint(
                              painter: _AnimatedStockLine(_motion),
                              size: Size.infinite,
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text('+18.7%', style: TextStyle(color: Color(0xFF7CE6FF), fontSize: 29, fontWeight: FontWeight.w800)),
                            Text('Sample trend', style: TextStyle(color: Colors.white70, fontSize: 13)),
                          ],
                        ),
                      ]),
                    ),
                  ],
                ),
              )),
            ),
            Positioned(
              left: 550, top: 674, width: 330, height: 135,
              child: _floating(4.5, const _InventoryGlass(
                accent: Color(0xFFE8CFB3),
                child: Row(children: [
                  _CubeMark(size: 64, color: Color(0xFFFFD39A)),
                  SizedBox(width: 17),
                  Expanded(child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Product A-102', style: TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w700)),
                      SizedBox(height: 6),
                      Text('SKU: A102-TR', style: TextStyle(color: Colors.white70, fontSize: 15)),
                      SizedBox(height: 5),
                      Text('Qty: 240', style: TextStyle(color: Color(0xFF89E1FF), fontSize: 17, fontWeight: FontWeight.w700)),
                    ],
                  )),
                  Icon(Icons.check_circle, color: Color(0xFF43C7A8), size: 28),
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
  const _InventoryGlass({required this.accent, required this.child});
  final Color accent;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: accent.withValues(alpha: .85), width: 1.3),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          accent.withValues(alpha: .29),
          const Color(0xE6162B3A),
          const Color(0xC90A1928),
          accent.withValues(alpha: .20),
        ],
        stops: const [0, .30, .75, 1],
      ),
      boxShadow: [
        BoxShadow(color: accent.withValues(alpha: .20), blurRadius: 22),
        const BoxShadow(color: Color(0x66000000), blurRadius: 16, offset: Offset(0, 9)),
      ],
    ),
    child: child,
  );
}

class _InventoryMetric extends StatelessWidget {
  const _InventoryMetric({required this.icon, required this.label, required this.value, required this.accent});
  final IconData icon;
  final String label;
  final String value;
  final Color accent;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, color: accent, size: 40),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft,
              child: Text(label, style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w500))),
            const SizedBox(height: 4),
            FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft,
              child: Text(value, style: const TextStyle(color: Color(0xFFFFF4E5), fontSize: 35, fontWeight: FontWeight.w800))),
          ],
        ),
      ),
    ],
  );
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
      canvas.drawCircle(point, 9, Paint()..color = const Color(0x5554DFFF));
      canvas.drawCircle(point, 4, Paint()..color = const Color(0xFFCDF8FF));
    }
  }

  @override
  bool shouldRepaint(covariant _AnimatedStockLine oldDelegate) => oldDelegate.motion != motion;
}
