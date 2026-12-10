import 'package:material_ui/material_ui.dart';

import '../logic/inventory_engine.dart';
import '../models/inventory_models.dart';
import '../state/inventory_controller.dart';
import '../widgets/common.dart';

class OfficesPage extends StatelessWidget {
  const OfficesPage({super.key, required this.controller});

  final InventoryController controller;

  @override
  Widget build(BuildContext context) {
    final offices = controller.state!.offices;
    return ListView(
      padding: pagePadding,
      children: [
        PageHeading(
          title: 'Office Reference',
          subtitle: 'Offices that can request supplies on a Requisition and Issue Slip.',
          actions: [
            FilledButton.icon(onPressed: () => _form(context, null), icon: const Icon(Icons.add), label: const Text('Add office')),
          ],
        ),
        Panel(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
          child: dataTable(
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
        ),
      ],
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
