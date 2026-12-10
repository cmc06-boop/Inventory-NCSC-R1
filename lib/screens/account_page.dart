import 'package:material_ui/material_ui.dart';

import '../format.dart';
import '../logic/inventory_engine.dart';
import '../state/inventory_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

class AccountPage extends StatefulWidget {
  const AccountPage({super.key, required this.controller});

  final InventoryController controller;

  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  late final TextEditingController name;
  late final TextEditingController email;
  late final TextEditingController designation;
  final currentPassword = TextEditingController();
  final newPassword = TextEditingController();
  final confirmPassword = TextEditingController();

  @override
  void initState() {
    super.initState();
    final account = widget.controller.state!.account;
    name = TextEditingController(text: account.name);
    email = TextEditingController(text: account.email);
    designation = TextEditingController(text: account.designation);
  }

  @override
  void dispose() {
    name.dispose();
    email.dispose();
    designation.dispose();
    currentPassword.dispose();
    newPassword.dispose();
    confirmPassword.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final audit = widget.controller.state!.audit;
    return ListView(
      padding: pagePadding,
      children: [
        PageHeading(title: 'My Account', subtitle: 'Signed in as ${widget.controller.session?.username ?? 'administrator'}. The account is stored in the local database.'),
        Panel(
          child: Column(
            children: [
              TextField(controller: name, decoration: const InputDecoration(labelText: 'Display name')),
              const SizedBox(height: 10),
              TextField(controller: email, decoration: const InputDecoration(labelText: 'Email address')),
              const SizedBox(height: 10),
              TextField(controller: designation, decoration: const InputDecoration(labelText: 'Designation')),
              const SizedBox(height: 14),
              const Align(alignment: Alignment.centerLeft, child: Text('Change password', style: TextStyle(fontWeight: FontWeight.w800, color: ink))),
              const SizedBox(height: 8),
              TextField(controller: currentPassword, obscureText: true, decoration: const InputDecoration(labelText: 'Current password')),
              const SizedBox(height: 10),
              TextField(controller: newPassword, obscureText: true, decoration: const InputDecoration(labelText: 'New password')),
              const SizedBox(height: 10),
              TextField(controller: confirmPassword, obscureText: true, decoration: const InputDecoration(labelText: 'Confirm new password')),
              const SizedBox(height: 14),
              Row(
                children: [
                  OutlinedButton(
                    onPressed: widget.controller.signOut,
                    child: const Text('Sign out'),
                  ),
                  const Spacer(),
                  OutlinedButton(
                    onPressed: () async {
                      final changed = await widget.controller.changePassword(currentPassword.text, newPassword.text, confirmPassword.text);
                      if (!changed || !mounted) return;
                      currentPassword.clear();
                      newPassword.clear();
                      confirmPassword.clear();
                    },
                    child: const Text('Change password'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                  onPressed: () {
                    widget.controller.update((state) {
                      state.account.name = name.text.trim();
                      state.account.email = email.text.trim();
                      state.account.designation = designation.text.trim();
                      InventoryEngine.validate(state);
                      InventoryEngine.addAudit(state, 'Profile updated', state.account.name);
                    }, 'Profile saved.');
                  },
                  child: const Text('Save profile'),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Recent activity', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: ink)),
              const SizedBox(height: 8),
              for (final entry in audit.take(12))
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(entry.action),
                  subtitle: Text('${entry.details}\n${formatTimestamp(entry.at)} · ${entry.user}'),
                  isThreeLine: true,
                ),
            ],
          ),
        ),
      ],
    );
  }
}
