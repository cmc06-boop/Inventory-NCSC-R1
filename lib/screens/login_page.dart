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
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(28, 28, 28, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(child: ClipRRect(
                      borderRadius: BorderRadius.circular(28),
                      child: Image.asset('assets/ncsc-logo.png', width: 64, height: 64, fit: BoxFit.contain),
                    )),
                    const SizedBox(height: 14),
                    Text(
                      widget.setup ? 'Admin Account Setup' : 'Sign in',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: ink),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      widget.setup
                          ? 'Create the administrator account for this computer. The sample supply records are already in the database.'
                          : 'Sign in to open the NCSC Region I supply records on this computer.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: muted),
                    ),
                    const SizedBox(height: 22),
                    if (widget.setup) ...[
                      TextField(controller: name, enabled: !busy, textInputAction: TextInputAction.next, decoration: const InputDecoration(labelText: 'Full name')),
                      const SizedBox(height: 10),
                    ],
                    TextField(controller: username, enabled: !busy, textInputAction: TextInputAction.next, decoration: const InputDecoration(labelText: 'Username')),
                    const SizedBox(height: 10),
                    TextField(
                      controller: password,
                      enabled: !busy,
                      obscureText: !showPassword,
                      textInputAction: widget.setup ? TextInputAction.next : TextInputAction.done,
                      onSubmitted: widget.setup ? null : (_) => _submit(),
                      decoration: InputDecoration(
                        labelText: 'Password',
                        suffixIcon: IconButton(
                          onPressed: () => setState(() => showPassword = !showPassword),
                          icon: Icon(showPassword ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                        ),
                      ),
                    ),
                    if (widget.setup) ...[
                      const SizedBox(height: 10),
                      TextField(
                        controller: confirmation,
                        enabled: !busy,
                        obscureText: !showPassword,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _submit(),
                        decoration: const InputDecoration(labelText: 'Confirm password'),
                      ),
                      const SizedBox(height: 8),
                      const Text('Use at least 12 characters.', style: TextStyle(color: muted, fontSize: 12)),
                    ],
                    if (error != null) ...[
                      const SizedBox(height: 12),
                      Text(error!, style: const TextStyle(color: Color(0xFFB42318))),
                    ],
                    if (widget.controller.message != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        widget.controller.message!,
                        style: TextStyle(color: widget.controller.messageIsError ? const Color(0xFFB42318) : const Color(0xFF1B4F8A)),
                      ),
                    ],
                    const SizedBox(height: 18),
                    FilledButton(
                      onPressed: busy ? null : _submit,
                      child: Text(busy ? 'Please wait' : widget.setup ? 'Create admin account' : 'Sign in'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
