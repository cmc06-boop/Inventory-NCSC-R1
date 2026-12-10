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
  bool semiannual = false;
  bool verify = false;
  int year = DateTime.now().year;
  int month = DateTime.now().month;
  int semester = DateTime.now().month <= 6 ? 1 : 2;
  String officeId = '';
  String requestId = '';
  String itemId = '';

  static const months = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December',
  ];

  @override
  Widget build(BuildContext context) {
    final state = widget.controller.state!;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final periods = InventoryEngine.rpciMonths(state);
    final years = <int>{
      today.year,
      for (final row in periods) int.parse((row['start'] as String).substring(0, 4)),
    }.toList()..sort((a, b) => b.compareTo(a));
    final selectedYear = years.contains(year) ? year : today.year;
    final maxMonth = selectedYear == today.year ? today.month : 12;
    final selectedMonth = month.clamp(1, maxMonth).toInt();
    final maxSemester = maxMonth <= 6 ? 1 : 2;
    final selectedSemester = semester.clamp(1, maxSemester).toInt();
    final startMonth = semiannual ? (selectedSemester == 1 ? 1 : 7) : selectedMonth;
    final endMonth = semiannual ? (selectedSemester == 1 ? 6 : 12) : selectedMonth;
    final start = DateTime(selectedYear, startMonth, 1);
    final end = DateTime(selectedYear, endMonth + 1, 0);
    final asOf = end.isAfter(today) ? today : end;
    final rpciRows = stock ? <Map<String, dynamic>>[] : InventoryEngine.rpciRows(state, isoDate(asOf));
    final period = <String, dynamic>{
      'title': semiannual
          ? '${months[startMonth - 1]} – ${months[endMonth - 1]} $selectedYear'
          : '${months[selectedMonth - 1]} $selectedYear',
      'start': isoDate(start),
      'end': isoDate(end),
      'asOf': isoDate(asOf),
      'itemCount': rpciRows.length,
      'inProgress': end.isAfter(today),
    };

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
    final canGenerate = stock ? selectedRequest.isNotEmpty && lines != null && lines.isNotEmpty : rpciRows.isNotEmpty;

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
                        SizedBox(width: width, child: _option<bool>(
                          label: 'Report period', value: semiannual,
                          items: const [
                            DropdownMenuItem(value: false, child: Text('Monthly')),
                            DropdownMenuItem(value: true, child: Text('Semiannual')),
                          ],
                          onChanged: (value) => setState(() => semiannual = value ?? false),
                        )),
                        SizedBox(width: width, child: _option<int>(
                          label: 'Year', value: selectedYear,
                          items: [for (final value in years) DropdownMenuItem(value: value, child: Text('$value'))],
                          onChanged: (value) => setState(() {
                            year = value ?? today.year;
                            month = month.clamp(1, year == today.year ? today.month : 12).toInt();
                            semester = semester.clamp(1, year == today.year && today.month <= 6 ? 1 : 2).toInt();
                          }),
                        )),
                        SizedBox(width: constraints.maxWidth, child: semiannual
                          ? _option<int>(
                              label: 'Semester', value: selectedSemester,
                              items: [
                                const DropdownMenuItem(value: 1, child: Text('January – June')),
                                if (maxSemester == 2) const DropdownMenuItem(value: 2, child: Text('July – December')),
                              ],
                              onChanged: (value) => setState(() => semester = value ?? 1),
                            )
                          : _option<int>(
                              label: 'Month', value: selectedMonth,
                              items: [for (var i = 1; i <= maxMonth; i++) DropdownMenuItem(value: i, child: Text(months[i - 1]))],
                              onChanged: (value) => setState(() => month = value ?? selectedMonth),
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
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Enter physical count'),
                  subtitle: const Text('Leave off to generate an unverified book-balance draft.'),
                  value: verify,
                  onChanged: (value) => setState(() => verify = value),
                ),
                const SizedBox(height: 8),
                Text('As of ${formatDate(isoDate(asOf))} · ${rpciRows.length} supply items${end.isAfter(today) ? ' · Period in progress' : ''}',
                  style: const TextStyle(color: muted, fontSize: 13)),
                if (rpciRows.isEmpty)
                  const Text('No purchased items are available for this period.', style: TextStyle(color: muted)),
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
                      openRpci(context, widget.controller, period, verify: verify);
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
