import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../format.dart';
import '../models/inventory_models.dart';
import '../state/inventory_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

class BackupPage extends StatefulWidget {
  const BackupPage({super.key, required this.controller});

  final InventoryController controller;

  @override
  State<BackupPage> createState() => _BackupPageState();
}

class _BackupPageState extends State<BackupPage> {
  final password = TextEditingController();
  String? source;
  bool busy = false;

  @override
  void dispose() {
    password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final last = widget.controller.state?.lastBackup;
    return ListView(
      padding: pagePadding,
      children: [
        const PageHeading(
          title: 'Backup & Restore',
          subtitle: 'Save a complete database copy, or recover records from an earlier one.',
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.backup_outlined, color: Color(0xFF1B4F8A)),
                    const SizedBox(height: 8),
                    const Text('Create backup', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: ink)),
                    const SizedBox(height: 6),
                    const Text('Save a complete copy of the inventory database to a folder on this computer.', style: TextStyle(color: muted)),
                    const SizedBox(height: 14),
                    FilledButton(onPressed: busy ? null : _create, child: const Text('Create backup')),
                    const SizedBox(height: 10),
                    Text(last == null ? 'Last backup: not created yet' : 'Last backup: ${formatTimestamp(last)}', style: const TextStyle(color: muted, fontSize: 12)),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.restore_outlined, color: Color(0xFF1B4F8A)),
                    const SizedBox(height: 8),
                    const Text('Restore backup', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: ink)),
                    const SizedBox(height: 6),
                    const Text('Recover records from an inventory database backup. A safety copy is saved first.', style: TextStyle(color: muted)),
                    const SizedBox(height: 14),
                    OutlinedButton(onPressed: busy ? null : _choose, child: const Text('Select backup file')),
                    if (source != null) ...[
                      const SizedBox(height: 12),
                      Text(p.basename(source!), style: const TextStyle(fontWeight: FontWeight.w700, color: ink)),
                      const SizedBox(height: 8),
                      const Text(
                        'Restoring replaces the current records, including the administrator account. You will sign in again with the account saved in the backup.',
                        style: TextStyle(color: Color(0xFFB42318)),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: password,
                        enabled: !busy,
                        obscureText: true,
                        autocorrect: false,
                        enableSuggestions: false,
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(labelText: 'Current administrator password'),
                      ),
                      const SizedBox(height: 10),
                      FilledButton(
                        onPressed: busy || password.text.isEmpty ? null : _restore,
                        style: FilledButton.styleFrom(backgroundColor: const Color(0xFFB42318)),
                        child: const Text('Confirm restore'),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Where this computer keeps the live database', style: TextStyle(fontWeight: FontWeight.w800, color: ink)),
              const SizedBox(height: 6),
              SelectableText(widget.controller.storagePath ?? 'The database path will appear after the first save.', style: const TextStyle(color: muted)),
            ],
          ),
        ),
        if (busy) ...[
          const SizedBox(height: 16),
          const LinearProgressIndicator(),
        ],
      ],
    );
  }

  Future<void> _create() async {
    final folder = await FilePicker.platform.getDirectoryPath(dialogTitle: 'Save inventory backup here');
    if (folder == null || !mounted) return;
    setState(() => busy = true);
    try {
      await widget.controller.createBackup(folder);
    } on InventoryException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _choose() async {
    final picked = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['db'], dialogTitle: 'Select inventory backup');
    final path = picked?.files.single.path;
    if (path == null || !mounted) return;
    setState(() {
      source = path;
      password.clear();
    });
  }

  Future<void> _restore() async {
    final path = source;
    if (path == null) return;
    setState(() => busy = true);
    try {
      await widget.controller.restoreBackup(path, password.text);
    } on InventoryException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
        setState(() => busy = false);
      }
    }
  }
}
