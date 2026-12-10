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
              const _WarehouseBackground(),
              if (wide && constraints.maxHeight >= 580)
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  width: constraints.maxWidth - panelWidth - 48,
                  child: const _InventoryArtwork(),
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

class _InventoryArtwork extends StatelessWidget {
  const _InventoryArtwork();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      return Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            left: c.maxWidth * .09,
            top: c.maxHeight * .105,
            right: 10,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _CubeMark(size: 48, color: Color(0xFFFFE7C9)),
                const SizedBox(height: 10),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text.rich(
                    const TextSpan(text: 'Inventory ', children: [
                      TextSpan(text: 'System', style: TextStyle(color: Color(0xFFE5283B))),
                    ]),
                    style: TextStyle(fontSize: c.maxWidth * .062, fontWeight: FontWeight.w800, color: const Color(0xFFFFEED7), height: 1.05),
                  ),
                ),
                const SizedBox(height: 10),
                const Text('Manage office supplies and stock movement in one place.',
                  style: TextStyle(color: Color(0xFFE8E5E0), fontSize: 15, fontStyle: FontStyle.italic)),
                const SizedBox(height: 16),
                Container(width: 68, height: 4, decoration: BoxDecoration(color: signal, borderRadius: BorderRadius.circular(4))),
              ],
            ),
          ),
          Positioned(
            left: c.maxWidth * .075,
            top: c.maxHeight * .35,
            width: c.maxWidth * .38,
            child: const _GlassTile(icon: Icons.inventory_2_outlined, title: 'Total Stock', detail: 'Supply inventory', accent: Color(0xFFF3B99B)),
          ),
          Positioned(
            left: c.maxWidth * .47,
            top: c.maxHeight * .32,
            width: c.maxWidth * .21,
            child: const _GlassTile(icon: Icons.local_shipping_outlined, title: 'Stock In', detail: 'Received supplies', accent: Color(0xFF83D9F8)),
          ),
          Positioned(
            left: c.maxWidth * .70,
            top: c.maxHeight * .37,
            width: c.maxWidth * .26,
            child: const _GlassTile(icon: Icons.warning_amber_rounded, title: 'Low Stock', detail: 'Stock alerts', accent: Color(0xFFFFD3A0)),
          ),
          Positioned(
            left: c.maxWidth * .31,
            top: c.maxHeight * .51,
            width: c.maxWidth * .61,
            height: c.maxHeight * .21,
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: _glassDecoration(const Color(0xFF83D9F8)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(children: [
                    Icon(Icons.bar_chart_rounded, color: Color(0xFF83D9F8)),
                    SizedBox(width: 8),
                    Expanded(child: Text('Stock Movement', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700))),
                  ]),
                  const SizedBox(height: 5),
                  const Expanded(child: CustomPaint(painter: _StockIllustration(), size: Size.infinite)),
                  const Text('Illustration', style: TextStyle(color: Colors.white70, fontSize: 10)),
                ],
              ),
            ),
          ),
          Positioned(
            left: c.maxWidth * .55,
            top: c.maxHeight * .76,
            width: c.maxWidth * .37,
            child: const _GlassTile(icon: Icons.outbox_outlined, title: 'Stock Out', detail: 'Issued supplies', accent: Color(0xFFF3C18B)),
          ),
        ],
      );
    });
  }
}

BoxDecoration _glassDecoration(Color accent) => BoxDecoration(
  gradient: LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [accent.withValues(alpha: .26), const Color(0xEE102635), const Color(0xCC101A26)],
  ),
  borderRadius: BorderRadius.circular(18),
  border: Border.all(color: accent.withValues(alpha: .7)),
  boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 22, offset: Offset(0, 8))],
);

class _GlassTile extends StatelessWidget {
  const _GlassTile({required this.icon, required this.title, required this.detail, required this.accent});
  final IconData icon;
  final String title;
  final String detail;
  final Color accent;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: _glassDecoration(accent),
    child: Row(children: [
      Icon(icon, size: 29, color: accent),
      const SizedBox(width: 10),
      Expanded(child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15)),
          const SizedBox(height: 4),
          Text(detail, style: const TextStyle(color: Colors.white70, fontSize: 11)),
        ],
      )),
    ]),
  );
}

class _StockIllustration extends CustomPainter {
  const _StockIllustration();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    for (var i = 1; i < 4; i++) {
      final y = h * i / 4;
      canvas.drawLine(Offset(0, y), Offset(w, y), Paint()..color = const Color(0x2283D9F8));
    }
    final curve = Path()..moveTo(0, h * .86)
      ..cubicTo(w * .16, h * .8, w * .16, h * .31, w * .34, h * .55)
      ..cubicTo(w * .49, h * .72, w * .50, h * .22, w * .67, h * .38)
      ..cubicTo(w * .82, h * .53, w * .84, h * .1, w, h * .13);
    final area = Path.from(curve)..lineTo(w, h)..lineTo(0, h)..close();
    canvas.drawPath(area, Paint()..shader = const LinearGradient(
      begin: Alignment.topCenter, end: Alignment.bottomCenter,
      colors: [Color(0xA66CCFEB), Color(0x006CCFEB)],
    ).createShader(Offset.zero & size));
    canvas.drawPath(curve, Paint()..color = const Color(0xFF8CE5FF)..style = PaintingStyle.stroke..strokeWidth = 2);
    canvas.drawCircle(Offset(w, h * .13), 3.5, Paint()..color = const Color(0xFFB6F4FF));
  }

  @override
  bool shouldRepaint(covariant _StockIllustration oldDelegate) => false;
}

class _WarehouseBackground extends StatelessWidget {
  const _WarehouseBackground();

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: Color(0xFF071D2B)),
        Image.asset(
          'assets/login-warehouse.jpg',
          fit: BoxFit.cover,
          alignment: const Alignment(.15, .15),
          errorBuilder: (context, error, stackTrace) => const ColoredBox(
            color: Color(0xFF0B2939),
          ),
        ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [
                Color(0xDB210E1A),
                Color(0xBA071D2B),
                Color(0x30071D2B),
                Color(0xC0071D2B),
              ],
              stops: [0, .33, .59, 1],
            ),
          ),
        ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x70071D2B), Color(0x00071D2B), Color(0x66071D2B)],
            ),
          ),
        ),
        const CustomPaint(painter: _RibbonPainter()),
      ],
    );
  }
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

class _RibbonPainter extends CustomPainter {
  const _RibbonPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 1600, size.height / 900);
    const bounds = Rect.fromLTWH(0, 0, 1600, 900);
    final top = Path()..moveTo(0, 0)..lineTo(390, 0)
      ..cubicTo(272, 107, 170, 25, 0, 218)..close();
    final inner = Path()..moveTo(0, 0)..lineTo(308, 0)
      ..cubicTo(218, 78, 134, 18, 0, 156)..close();
    final bottom = Path()..moveTo(1600, 630)
      ..cubicTo(1480, 785, 1370, 814, 1130, 900)
      ..lineTo(1600, 900)..close();
    final blue = Path()..moveTo(1600, 733)
      ..cubicTo(1450, 820, 1250, 805, 1000, 900)
      ..lineTo(1600, 900)..close();
    canvas.drawPath(top, Paint()..color = const Color(0xA5790010));
    canvas.drawPath(inner, Paint()..shader = const LinearGradient(
      colors: [Color(0xFF6B0715), Color(0xFFCA192B), Color(0xFF7F0613)],
    ).createShader(bounds));
    canvas.drawPath(blue, Paint()..color = const Color(0x9C185777));
    canvas.drawPath(bottom, Paint()..shader = const LinearGradient(
      begin: Alignment.topRight, end: Alignment.bottomLeft,
      colors: [Color(0xFFCB1A2B), Color(0xFF7D0614), Color(0xFF350510)],
    ).createShader(bounds));
    final line = Path()..moveTo(0, 580)
      ..cubicTo(135, 395, 280, 655, 490, 400)
      ..cubicTo(610, 255, 710, 365, 850, 270);
    canvas.drawPath(line, Paint()..color = const Color(0x65F9D8A3)
      ..style = PaintingStyle.stroke..strokeWidth = 1);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _RibbonPainter oldDelegate) => false;
}
