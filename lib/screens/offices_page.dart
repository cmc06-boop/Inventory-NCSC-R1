import 'package:material_ui/material_ui.dart';

import '../logic/inventory_engine.dart';
import '../models/inventory_models.dart';
import '../state/inventory_controller.dart';
import '../widgets/common.dart';
import '../theme/app_theme.dart';

class OfficeReferencePanel extends StatelessWidget {
  const OfficeReferencePanel({super.key, required this.controller});

  final InventoryController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final offices = (controller.state?.offices ?? <Office>[])
            .where((office) => !InventoryEngine.isRetiredDefaultOffice(office)).toList();
        return Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Expanded(child: Text('Office Reference', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17, color: ink))),
                  FilledButton.icon(onPressed: () => _form(context, null), icon: const Icon(Icons.add, size: 17), label: const Text('Add office')),
                ],
              ),
              const SizedBox(height: 6),
              const Text('Manage offices available when creating RIS requests. Select a row to edit an office.', style: TextStyle(color: muted, fontSize: 12)),
              const SizedBox(height: 10),
              if (offices.isEmpty)
                const EmptyNote('No offices registered. Add an office to begin recording RIS requests.')
              else
                dataTable(
                  context,
                  columns: const [
                    DataColumn(label: Text('Code')),
                    DataColumn(label: Text('Office')),
                    DataColumn(label: Text('Contact / personnel')),
                    DataColumn(label: Text('Status')),
                  ],
                  rows: [
                    for (final office in offices)
                      DataRow(
                        onSelectChanged: (_) => _form(context, office.id),
                        cells: [
                          DataCell(Text(office.code, style: const TextStyle(fontWeight: FontWeight.w700))),
                          DataCell(Text(office.name)),
                          DataCell(Text(office.contact.isEmpty ? '—' : office.contact)),
                          DataCell(StatusPill(label: office.active ? 'Active' : 'Archived')),
                        ],
                      ),
                  ],
                ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _form(BuildContext context, String? id) async {
    final existing = id == null ? null : controller.state!.offices.firstWhere((row) => row.id == id);
    final code = TextEditingController(text: existing?.code ?? '');
    final name = TextEditingController(text: existing?.name ?? '');
    final contact = TextEditingController(text: existing?.contact ?? '');
    var active = existing?.active ?? true;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setLocal) => AppFormDialog(
          title: existing == null ? 'Add office' : 'Edit office',
          subtitle: 'Used when recording an issuance.',
          width: 560,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(controller: code, decoration: const InputDecoration(labelText: 'Office code', hintText: 'e.g. AFS')),
              const SizedBox(height: 10),
              TextField(controller: name, decoration: const InputDecoration(labelText: 'Office name')),
              const SizedBox(height: 10),
              TextField(controller: contact, decoration: const InputDecoration(labelText: 'Contact / personnel')),
              if (existing != null)
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Active'),
                  subtitle: const Text('Archived offices stay on old records but cannot be chosen for a new RIS.'),
                  value: active,
                  onChanged: (value) => setLocal(() => active = value),
                ),
              const SizedBox(height: 12),
              Row(
                children: [
                  OutlinedButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
                  const Spacer(),
                  FilledButton(
                    onPressed: () async {
                      final office = Office(
                        id: existing?.id ?? InventoryEngine.uid('office'),
                        code: code.text.trim().toUpperCase(),
                        name: name.text.trim(),
                        contact: contact.text.trim(),
                        active: active,
                      );
                      final saved = await controller.update(
                        (state) => InventoryEngine.saveOffice(state, office, editingId: existing?.id),
                        'Office saved.',
                      );
                      if (saved && dialogContext.mounted) Navigator.pop(dialogContext);
                    },
                    child: const Text('Save office'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    code.dispose();
    name.dispose();
    contact.dispose();
  }
}
