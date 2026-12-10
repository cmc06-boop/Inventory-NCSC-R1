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
