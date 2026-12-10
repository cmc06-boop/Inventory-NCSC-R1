import 'package:material_ui/material_ui.dart';

import '../format.dart';
import '../logic/inventory_engine.dart';
import '../models/inventory_models.dart';
import '../state/inventory_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key, required this.controller});

  final InventoryController controller;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late final TextEditingController entity;
  late final TextEditingController fundCluster;
  late final TextEditingController inventoryType;
  late final TextEditingController accountableOfficer;
  late final TextEditingController designation;
  late final TextEditingController assumptionDate;
  late final TextEditingController committee;
  late final TextEditingController head;
  late final TextEditingController coa;
  late bool compact;

  @override
  void initState() {
    super.initState();
    final settings = widget.controller.state!.settings;
    entity = TextEditingController(text: settings.entity);
    fundCluster = TextEditingController(text: settings.fundCluster);
    inventoryType = TextEditingController(text: settings.inventoryType);
    accountableOfficer = TextEditingController(text: settings.accountableOfficer);
    designation = TextEditingController(text: settings.designation);
    assumptionDate = TextEditingController(text: settings.assumptionDate);
    committee = TextEditingController(text: settings.committee);
    head = TextEditingController(text: settings.head);
    coa = TextEditingController(text: settings.coa);
    compact = settings.compact;
  }

  @override
  void dispose() {
    entity.dispose();
    fundCluster.dispose();
    inventoryType.dispose();
    accountableOfficer.dispose();
    designation.dispose();
    assumptionDate.dispose();
    committee.dispose();
    head.dispose();
    coa.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: pagePadding,
      children: [
        const PageHeading(title: 'Settings', subtitle: 'Organization details used in your reports.'),
        Panel(
          child: Column(
            children: [
              _grid([
                TextField(controller: entity, decoration: const InputDecoration(labelText: 'Entity name')),
                TextField(controller: fundCluster, decoration: const InputDecoration(labelText: 'Fund cluster')),
                TextField(controller: inventoryType, decoration: const InputDecoration(labelText: 'Type of inventory item')),
              ]),
              const SizedBox(height: 16),
              const Align(alignment: Alignment.centerLeft, child: Text('RPCI officers and signatories', style: TextStyle(fontWeight: FontWeight.w800, color: ink))),
              const SizedBox(height: 10),
              _grid([
                TextField(controller: accountableOfficer, decoration: const InputDecoration(labelText: 'Accountable officer')),
                TextField(controller: designation, decoration: const InputDecoration(labelText: 'Official designation')),
                TextField(controller: assumptionDate, decoration: const InputDecoration(labelText: 'Date of assumption', hintText: 'YYYY-MM-DD')),
                TextField(controller: committee, decoration: const InputDecoration(labelText: 'Inventory committee chair / members')),
                TextField(controller: head, decoration: const InputDecoration(labelText: 'Head of agency / authorized representative')),
                TextField(controller: coa, decoration: const InputDecoration(labelText: 'COA representative')),
              ]),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Use compact table rows'),
                value: compact,
                onChanged: (value) => setState(() => compact = value),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton(onPressed: _save, child: const Text('Save settings')),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Sample workspace', style: TextStyle(fontWeight: FontWeight.w800, color: ink)),
              const SizedBox(height: 6),
              const Text('Reload the original sample purchases and issuances. A safety copy of the current file is saved first.', style: TextStyle(color: muted)),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () async {
                  final ok = await confirmAction(
                    context,
                    title: 'Restore sample records',
                    message: 'Current records will be replaced by the sample workspace. A safety copy is written beside the inventory file.',
                    confirm: 'Restore sample',
                  );
                  if (ok) await widget.controller.resetSample();
                },
                child: const Text('Reset sample data'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _grid(List<Widget> children) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth > 900 ? (constraints.maxWidth - 24) / 3 : constraints.maxWidth;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [for (final child in children) SizedBox(width: width, child: child)],
        );
      },
    );
  }

  Future<void> _save() async {
    await widget.controller.update((state) {
      final settings = state.settings;
      settings.entity = entity.text.trim();
      settings.fundCluster = fundCluster.text.trim();
      settings.inventoryType = inventoryType.text.trim();
      settings.accountableOfficer = accountableOfficer.text.trim();
      settings.designation = designation.text.trim();
      settings.assumptionDate = assumptionDate.text.trim();
      settings.committee = committee.text.trim();
      settings.head = head.text.trim();
      settings.coa = coa.text.trim();
      settings.compact = compact;
      if (settings.assumptionDate.isNotEmpty && parseIsoDate(settings.assumptionDate) == null) {
        throw InventoryException('Enter the assumption date as YYYY-MM-DD.');
      }
      InventoryEngine.validate(state);
      InventoryEngine.addAudit(state, 'Settings updated', 'Organization details and report preferences saved.');
    }, 'Settings saved.');
  }
}
