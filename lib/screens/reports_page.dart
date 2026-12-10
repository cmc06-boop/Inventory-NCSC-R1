import 'package:material_ui/material_ui.dart';

import '../format.dart';
import '../logic/inventory_engine.dart';
import '../theme/app_theme.dart';
import '../state/inventory_controller.dart';
import '../widgets/common.dart';
import 'report_flow.dart';

class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key, required this.controller});

  final InventoryController controller;

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  bool stock = false;
  String countId = '';
  String officeId = '';
  String requestId = '';
  String itemId = '';

  @override
  Widget build(BuildContext context) {
    final state = widget.controller.state!;
    final counts = state.reports.where((report) =>
      report['kind'] == 'rpci' && report['verified'] == true
    ).toList()..sort((a, b) => '${b['createdAt']}'.compareTo('${a['createdAt']}'));
    final selectedCountId = counts.any((row) => row['id'] == countId) ? countId : '';
    final selectedCount = selectedCountId.isEmpty ? null : counts.firstWhere((row) => row['id'] == selectedCountId);

    final offices = state.offices;
    final selectedOffice = offices.any((office) => office.id == officeId) ? officeId : '';
    final releasedRequests = state.issuances.where((row) => row.active).map((row) => row.requestId).toSet();
    final requests = state.requests.where((request) =>
      request.active && releasedRequests.contains(request.id) &&
      (selectedOffice.isEmpty || request.officeId == selectedOffice)
    ).toList()..sort((a, b) => b.date.compareTo(a.date));
    final selectedRequest = requests.any((request) => request.id == requestId) ? requestId : '';
    final lines = selectedRequest.isEmpty ? null : InventoryEngine.requestLines(state, selectedRequest);
    final selectedItem = lines != null && lines.any((line) => line.item.id == itemId) ? itemId : '';
    final canGenerate = stock ? selectedRequest.isNotEmpty && lines != null && lines.isNotEmpty : selectedCount != null;

    return PageLayout(
      children: [
        const PageHeading(
          title: 'Reports',
          subtitle: 'Generate and download inventory reports.',
        ),
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth >= 560 ? (constraints.maxWidth - 14) / 2 : constraints.maxWidth;
            return Wrap(
              spacing: 14,
              runSpacing: 12,
              children: [
                SizedBox(width: width, child: _reportType(
                  selected: !stock,
                  title: 'RPCI',
                  subtitle: 'Report on the Physical Count of Inventories · Appendix 66',
                  icon: Icons.fact_check_outlined,
                  onTap: () => setState(() => stock = false),
                )),
                SizedBox(width: width, child: _reportType(
                  selected: stock,
                  title: 'Stock Card',
                  subtitle: 'Stock movements by RIS · Appendix 58',
                  icon: Icons.receipt_long_outlined,
                  onTap: () => setState(() => stock = true),
                )),
              ],
            );
          },
        ),
        const SizedBox(height: 16),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Report Options', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: ink)),
              const SizedBox(height: 16),
              LayoutBuilder(
                builder: (context, constraints) {
                  final width = constraints.maxWidth >= 560 ? (constraints.maxWidth - 14) / 2 : constraints.maxWidth;
                  return Wrap(
                    spacing: 14,
                    runSpacing: 14,
                    children: [
                      if (!stock) ...[
                        SizedBox(width: constraints.maxWidth, child: _option<String>(
                          label: 'Saved physical count', value: selectedCountId,
                          items: [
                            const DropdownMenuItem(value: '', child: Text('Select a saved physical count')),
                            for (final report in counts)
                              DropdownMenuItem(
                                value: report['id'] as String,
                                child: Text('${report['title']} · ${formatDate('${report['asOf']}')} · ${formatTimestamp('${report['createdAt']}')}', overflow: TextOverflow.ellipsis),
                              ),
                          ],
                          onChanged: (value) => setState(() => countId = value ?? ''),
                        )),
                      ] else ...[
                        SizedBox(width: width, child: _option<String>(
                          label: 'Office', value: selectedOffice,
                          items: [
                            const DropdownMenuItem(value: '', child: Text('All offices')),
                            for (final office in offices) DropdownMenuItem(value: office.id, child: Text(office.name, overflow: TextOverflow.ellipsis)),
                          ],
                          onChanged: (value) => setState(() {
                            officeId = value ?? '';
                            requestId = '';
                            itemId = '';
                          }),
                        )),
                        SizedBox(width: width, child: _option<String>(
                          label: 'RIS reference', value: selectedRequest,
                          items: [
                            const DropdownMenuItem(value: '', child: Text('Select RIS')),
                            for (final request in requests) DropdownMenuItem(value: request.id, child: Text('${request.reference} · ${formatDate(request.date)}', overflow: TextOverflow.ellipsis)),
                          ],
                          onChanged: (value) => setState(() {
                            requestId = value ?? '';
                            itemId = '';
                          }),
                        )),
                        SizedBox(width: constraints.maxWidth, child: _option<String>(
                          label: 'Supply item', value: selectedItem,
                          items: [
                            const DropdownMenuItem(value: '', child: Text('All items in this RIS')),
                            if (lines != null)
                              for (final line in lines) DropdownMenuItem(value: line.item.id, child: Text('${line.item.stockNo} – ${line.item.description}', overflow: TextOverflow.ellipsis)),
                          ],
                          onChanged: selectedRequest.isEmpty ? null : (value) => setState(() => itemId = value ?? ''),
                        )),
                      ],
                    ],
                  );
                },
              ),
              if (!stock) ...[
                const SizedBox(height: 12),
                if (selectedCount != null)
                  Text('Count as of ${formatDate('${selectedCount['asOf']}')} · Counted by ${selectedCount['countedBy']} · ${(selectedCount['rows'] as List).length} items', style: const TextStyle(color: muted, fontSize: 13)),
                if (counts.isEmpty)
                  const Text('No verified physical counts saved yet. Record a count in RPCI first.', style: TextStyle(color: muted)),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(onPressed: () => widget.controller.go(AppPage.rpci), child: const Text('Go to RPCI')),
                ),
              ] else if (requests.isEmpty) ...[
                const SizedBox(height: 12),
                const Text('No RIS with recorded releases is available for this office.', style: TextStyle(color: muted)),
              ],
              const SizedBox(height: 20),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.icon(
                  onPressed: !canGenerate ? null : () {
                    if (stock) {
                      openStockCard(context, widget.controller, selectedRequest, selectedItemId: selectedItem);
                    } else {
                      openSavedReport(context, Map<String, dynamic>.from(selectedCount!));
                    }
                  },
                  icon: const Icon(Icons.description_outlined, size: 19),
                  label: const Text('Generate Report'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _option<T>({
    required String label,
    required T value,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T?>? onChanged,
  }) {
    return DropdownButtonFormField<T>(
      key: ValueKey('$label:$value'),
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      items: items,
      onChanged: onChanged,
    );
  }

  Widget _reportType({
    required bool selected,
    required String title,
    required String subtitle,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Material(
      color: selected ? wash : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: selected ? navy : line, width: selected ? 1.5 : 1),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Icon(icon, color: navy, size: 30),
              const SizedBox(width: 14),
              Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: ink)),
                  const SizedBox(height: 4),
                  Text(subtitle, style: const TextStyle(fontSize: 12, color: muted)),
                ],
              )),
              if (selected) const Icon(Icons.check_circle, color: navy, size: 19),
            ],
          ),
        ),
      ),
    );
  }
}
