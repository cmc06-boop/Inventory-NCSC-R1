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
              ? (constraints.maxWidth * .35).clamp(365.0, 530.0).toDouble()
              : (constraints.maxWidth - 40).clamp(0.0, 530.0).toDouble();
          return Stack(
            fit: StackFit.expand,
            children: [
              const CustomPaint(painter: _WarehousePainter()),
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
                    child: SizedBox(width: panelWidth, child: _form()),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _form() {
    final radius = BorderRadius.circular(42);
    return Container(
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFF6E7), Color(0xFFF9E5CA), Color(0xFFFFF7E9)],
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
              padding: EdgeInsets.symmetric(horizontal: 35, vertical: widget.setup ? 28 : 48),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.inventory_2_outlined, size: 42, color: deepRed),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text.rich(
                          const TextSpan(
                            text: 'Inventory ',
                            style: TextStyle(color: Color(0xFF091F2D)),
                            children: [TextSpan(text: 'System', style: TextStyle(color: deepRed))],
                          ),
                          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 7),
                  const Text('NCSC  •  REGION I', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 2, color: muted)),
                  SizedBox(height: widget.setup ? 19 : 35),
                  Text(
                    widget.setup ? 'Admin Account Setup' : 'Sign In',
                    style: TextStyle(fontSize: widget.setup ? 29 : 38, height: 1.1, fontWeight: FontWeight.w900, color: const Color(0xFF091F2D)),
                  ),
                  SizedBox(height: widget.setup ? 14 : 24),
                  if (widget.setup) ...[
                    _field('Full name', name, Icons.person_outline),
                    const SizedBox(height: 12),
                  ],
                  _field('Username', username, Icons.person_outline),
                  const SizedBox(height: 14),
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
                  SizedBox(height: widget.setup ? 18 : 30),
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
                        minimumSize: const Size(0, 56),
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
            top: c.maxHeight * .10,
            right: 10,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.inventory_2_outlined, color: Color(0xFFFFE7C9), size: 46),
                const SizedBox(height: 10),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text.rich(
                    const TextSpan(text: 'Inventory ', children: [
                      TextSpan(text: 'System', style: TextStyle(color: Color(0xFFE5283B))),
                    ]),
                    style: TextStyle(fontSize: c.maxWidth * .066, fontWeight: FontWeight.w900, color: const Color(0xFFFFEED7), height: 1.05),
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
            top: c.maxHeight * .36,
            width: c.maxWidth * .43,
            child: const _GlassTile(icon: Icons.inventory_2_outlined, title: 'Total Stock', detail: 'Supply inventory', accent: Color(0xFFF3B99B)),
          ),
          Positioned(
            left: c.maxWidth * .52,
            top: c.maxHeight * .32,
            width: c.maxWidth * .37,
            child: const _GlassTile(icon: Icons.local_shipping_outlined, title: 'Stock In', detail: 'Received supplies', accent: Color(0xFF83D9F8)),
          ),
          Positioned(
            left: c.maxWidth * .31,
            top: c.maxHeight * .53,
            width: c.maxWidth * .61,
            height: c.maxHeight * .19,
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
            top: c.maxHeight * .77,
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
    padding: const EdgeInsets.all(13),
    decoration: _glassDecoration(accent),
    child: Row(children: [
      Icon(icon, size: 29, color: accent),
      const SizedBox(width: 10),
      Expanded(child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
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

class _WarehousePainter extends CustomPainter {
  const _WarehousePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final bounds = Offset.zero & size;
    canvas.drawRect(bounds, Paint()..shader = const LinearGradient(
      begin: Alignment.topLeft, end: Alignment.bottomRight,
      colors: [Color(0xFF50101D), Color(0xFF081E2B), Color(0xFF072E42), Color(0xFF071C2A)],
      stops: [0, .30, .65, 1],
    ).createShader(bounds));
    canvas.save();
    canvas.scale(w / 1600, h / 900);
    // Shelves and cartons in perspective.
    for (var row = 0; row < 4; row++) {
      final y = 125.0 + row * 150;
      for (var col = 0; col < 4; col++) {
        final x = 585.0 + col * 135;
        final dy = (3 - col) * 32.0;
        _carton(canvas, x, y + dy, 108, 83, 23);
      }
      final beam = Path()..moveTo(565, y + 180)..lineTo(1130, y + 50)
        ..lineTo(1130, y + 66)..lineTo(565, y + 198)..close();
      canvas.drawPath(beam, Paint()..color = const Color(0xFF852330));
    }
    for (var i = 0; i < 5; i++) {
      final x = 565.0 + i * 140;
      canvas.drawRect(Rect.fromLTWH(x, 100.0 - i * 16, 13, 655.0 + i * 16),
        Paint()..color = const Color(0xFF164157));
      canvas.drawRect(Rect.fromLTWH(x, 100.0 - i * 16, 3, 655.0 + i * 16),
        Paint()..color = const Color(0xFF42738A));
    }
    canvas.drawRect(const Rect.fromLTWH(0, 0, 1600, 900), Paint()..shader = const LinearGradient(
      begin: Alignment.centerLeft, end: Alignment.centerRight,
      colors: [Color(0xB8001019), Color(0x11001019), Color(0xB8001019)],
    ).createShader(const Rect.fromLTWH(0, 0, 1600, 900)));
    // Warm hanging lamp and soft spotlight.
    canvas.drawLine(const Offset(815, 0), const Offset(815, 39), Paint()..color = const Color(0xFF273B46)..strokeWidth = 4);
    final lamp = Path()..moveTo(791, 39)..quadraticBezierTo(815, 22, 839, 39)
      ..lineTo(865, 77)..lineTo(765, 77)..close();
    canvas.drawPath(lamp, Paint()..color = const Color(0xFF354C58));
    canvas.drawOval(const Rect.fromLTWH(765, 69, 100, 21), Paint()..color = const Color(0xFFFFD5A1));
    final glow = Path()..moveTo(780, 78)..lineTo(650, 440)..lineTo(975, 440)..lineTo(850, 78)..close();
    canvas.drawPath(glow, Paint()..shader = const LinearGradient(
      begin: Alignment.topCenter, end: Alignment.bottomCenter,
      colors: [Color(0x55FFD0A0), Color(0x00FFD0A0)],
    ).createShader(const Rect.fromLTWH(650, 78, 325, 362)));
    _carton(canvas, 87, 685, 180, 144, 45);
    _carton(canvas, 270, 716, 245, 128, 48);
    _carton(canvas, 130, 550, 205, 132, 40);
    canvas.drawRect(const Rect.fromLTWH(0, 846, 660, 19), Paint()..color = const Color(0xFF8F101C));
    // Red ribbons at opposite corners.
    final top = Path()..moveTo(0, 0)..lineTo(350, 0)
      ..cubicTo(245, 90, 120, 55, 0, 220)..close();
    final bottom = Path()..moveTo(1600, 665)..cubicTo(1460, 820, 1460, 890, 1100, 900)
      ..lineTo(1600, 900)..close();
    final ribbon = Paint()..shader = const LinearGradient(colors: [Color(0xFF5D0310), Color(0xFFCB152A), Color(0xFF78000D)])
      .createShader(const Rect.fromLTWH(0, 0, 1600, 900));
    canvas.drawPath(top, ribbon);
    canvas.drawPath(bottom, ribbon);
    canvas.restore();
  }

  void _carton(Canvas canvas, double x, double y, double w, double h, double d) {
    final front = Rect.fromLTWH(x, y, w, h);
    final side = Path()..moveTo(x + w, y)..lineTo(x + w + d, y - d * .55)
      ..lineTo(x + w + d, y + h - d * .55)..lineTo(x + w, y + h)..close();
    final top = Path()..moveTo(x, y)..lineTo(x + d, y - d * .55)
      ..lineTo(x + w + d, y - d * .55)..lineTo(x + w, y)..close();
    canvas.drawPath(side, Paint()..color = const Color(0xFF80502E));
    canvas.drawPath(top, Paint()..color = const Color(0xFFD79D61));
    canvas.drawRect(front, Paint()..shader = const LinearGradient(
      colors: [Color(0xFFB7753E), Color(0xFFE4B178), Color(0xFFAD6835)],
    ).createShader(front));
    canvas.drawRect(Rect.fromLTWH(x + w * .42, y, w * .15, h * .31), Paint()..color = const Color(0xFFA16B3E));
    final label = Rect.fromLTWH(x + w * .63, y + h * .54, w * .25, h * .25);
    canvas.drawRect(label, Paint()..color = const Color(0xFFEEDDC6));
    for (var i = 0; i < 12; i++) {
      final bx = label.left + 3 + i * (label.width - 6) / 12;
      canvas.drawLine(Offset(bx, label.top + 4), Offset(bx, label.bottom - 4),
        Paint()..color = const Color(0xFF3A3028)..strokeWidth = i.isEven ? 1.7 : .8);
    }
  }

  @override
  bool shouldRepaint(covariant _WarehousePainter oldDelegate) => false;
}
