import 'dart:convert';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

import '../format.dart';
import '../logic/inventory_engine.dart';
import '../models/inventory_models.dart';
import '../reports/report_builder.dart';
import '../reports/report_pdf.dart';
import '../state/inventory_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'report_flow.dart';

class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key, required this.controller});
  final InventoryController controller;

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  bool stock = true;
  bool semiannual = false;
  int year = DateTime.now().year;
  int month = DateTime.now().month;
  int semester = DateTime.now().month <= 6 ? 1 : 2;
  String countId = '';
  String officeId = '';
  String requestId = '';
  String itemId = '';
  bool busy = false;
  String? _previewKey;
  Future<List<int>>? _previewBytes;
  static const months = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];

  @override
  Widget build(BuildContext context) {
    final state = widget.controller.state!;
    final now = DateTime.now();
    final allCounts = state.reports.where((report) =>
      report['kind'] == 'rpci' && report['verified'] == true
    ).toList()..sort((a, b) => '${b['createdAt']}'.compareTo('${a['createdAt']}'));
    final years = <int>{now.year};
    for (final report in allCounts) {
      final date = parseIsoDate('${report['periodStart'] ?? report['asOf'] ?? ''}');
      if (date != null) years.add(date.year);
    }
    final sortedYears = years.toList()..sort((a, b) => b.compareTo(a));
    final selectedYear = years.contains(year) ? year : now.year;
    final maxMonth = selectedYear == now.year ? now.month : 12;
    final selectedMonth = month.clamp(1, maxMonth).toInt();
    final maxSemester = maxMonth <= 6 ? 1 : 2;
    final selectedSemester = semester.clamp(1, maxSemester).toInt();
    final startMonth = semiannual ? (selectedSemester == 1 ? 1 : 7) : selectedMonth;
    final endMonth = semiannual ? (selectedSemester == 1 ? 6 : 12) : selectedMonth;
    final start = isoDate(DateTime(selectedYear, startMonth, 1));
    final end = isoDate(DateTime(selectedYear, endMonth + 1, 0));
    final counts = allCounts.where((report) => report['periodStart'] == start && report['periodEnd'] == end).toList();
    final selectedCountId = counts.any((report) => report['id'] == countId) ? countId : '';
    final selectedCount = selectedCountId.isEmpty ? null : counts.firstWhere((report) => report['id'] == selectedCountId);

    final offices = state.offices;
    final selectedOffice = offices.any((office) => office.id == officeId) ? officeId : '';
    final released = state.issuances.where((row) => row.active).map((row) => row.requestId).toSet();
    final requests = state.requests.where((request) => request.active && released.contains(request.id) && (selectedOffice.isEmpty || request.officeId == selectedOffice)).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    final selectedRequest = requests.any((request) => request.id == requestId) ? requestId : '';
    final lines = selectedRequest.isEmpty ? null : InventoryEngine.requestLines(state, selectedRequest);
    final selectedItem = lines != null && lines.any((line) => line.item.id == itemId) ? itemId : '';
    Map<String, dynamic>? report;
    String? error;
    if (stock && selectedRequest.isNotEmpty) {
      try {
        report = ReportBuilder.stockCard(state, selectedRequest, itemId: selectedItem);
      } on InventoryException catch (exception) {
        error = exception.message;
      }
    } else if (!stock && selectedCount != null) {
      report = selectedCount;
    }

    final selectedReport = report;
    final preview = selectedReport ?? <String, dynamic>{
      'kind': stock ? 'stock' : 'rpci',
      'settings': state.settings.toJson(),
      'verified': true,
      'asOf': '',
      if (stock) 'sections': [
        <String, dynamic>{'article': '', 'description': '', 'stockNo': '', 'unit': '', 'reorder': '', 'rows': <Map<String, dynamic>>[]},
      ] else 'rows': <Map<String, dynamic>>[],
    };
    final fingerprint = jsonEncode(Map<String, dynamic>.from(preview)..remove('id')..remove('createdAt'));
    if (_previewKey != fingerprint || _previewBytes == null) {
      _previewKey = fingerprint;
      _previewBytes = ReportPdf.build(preview);
    }
    final height = (MediaQuery.sizeOf(context).height - 160).clamp(480.0, 1100.0).toDouble();

    return PageLayout(
      children: [
        const PageHeading(title: 'Reports', subtitle: 'Generate and export inventory reports.'),
        FutureBuilder<List<int>>(
          key: ValueKey(fingerprint),
          future: _previewBytes,
          builder: (context, snapshot) {
            final bytes = snapshot.data;
            final parameters = Panel(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('Report Parameters', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: ink)),
                  const SizedBox(height: 16),
                  _option<bool>('Report Type', stock, const [
                    DropdownMenuItem(value: true, child: Text('Stock Card')),
                    DropdownMenuItem(value: false, child: Text('RPCI')),
                  ], (value) => setState(() => stock = value ?? true)),
                  const SizedBox(height: 14),
                  if (stock) ...[
                    _option<String>('Office', selectedOffice, [
                      const DropdownMenuItem(value: '', child: Text('All offices')),
                      for (final office in offices) DropdownMenuItem(value: office.id, child: Text(office.name, overflow: TextOverflow.ellipsis)),
                    ], (value) => setState(() { officeId = value ?? ''; requestId = ''; itemId = ''; })),
                    const SizedBox(height: 14),
                    _option<String>('RIS Reference', selectedRequest, [
                      const DropdownMenuItem(value: '', child: Text('Select RIS')),
                      for (final request in requests) DropdownMenuItem(value: request.id, child: Text('${request.reference} · ${formatDate(request.date)}', overflow: TextOverflow.ellipsis)),
                    ], (value) => setState(() { requestId = value ?? ''; itemId = ''; })),
                    const SizedBox(height: 14),
                    _option<String>('Supply Item', selectedItem, [
                      const DropdownMenuItem(value: '', child: Text('All items in this RIS')),
                      if (lines != null)
                        for (final line in lines) DropdownMenuItem(value: line.item.id, child: Text('${line.item.stockNo} – ${line.item.description}', overflow: TextOverflow.ellipsis)),
                    ], selectedRequest.isEmpty ? null : (value) => setState(() => itemId = value ?? '')),
                    if (requests.isEmpty) ...[
                      const SizedBox(height: 10),
                      const Text('No RIS with recorded releases is available.', style: TextStyle(color: muted, fontSize: 12)),
                    ],
                  ] else ...[
                    _option<bool>('Period', semiannual, const [
                      DropdownMenuItem(value: false, child: Text('Monthly')),
                      DropdownMenuItem(value: true, child: Text('Semiannual')),
                    ], (value) => setState(() { semiannual = value ?? false; countId = ''; })),
                    const SizedBox(height: 14),
                    _option<int>('Year', selectedYear, [
                      for (final option in sortedYears) DropdownMenuItem(value: option, child: Text('$option')),
                    ], (value) => setState(() { year = value ?? now.year; countId = ''; })),
                    const SizedBox(height: 14),
                    if (semiannual)
                      _option<int>('Semester', selectedSemester, [
                        const DropdownMenuItem(value: 1, child: Text('January – June')),
                        if (maxSemester == 2) const DropdownMenuItem(value: 2, child: Text('July – December')),
                      ], (value) => setState(() { semester = value ?? 1; countId = ''; }))
                    else
                      _option<int>('Month', selectedMonth, [
                        for (var i = 1; i <= maxMonth; i++) DropdownMenuItem(value: i, child: Text(months[i - 1])),
                      ], (value) => setState(() { month = value ?? selectedMonth; countId = ''; })),
                    const SizedBox(height: 14),
                    _option<String>('Saved Physical Count', selectedCountId, [
                      const DropdownMenuItem(value: '', child: Text('Select saved count')),
                      for (final count in counts)
                        DropdownMenuItem(value: count['id'] as String, child: Text('${formatDate('${count['asOf']}')} · ${(count['countedBy'] ?? '').toString().trim().isNotEmpty ? count['countedBy'] : (count['recordedBy'] ?? 'Counter not specified')} · ${formatTimestamp('${count['createdAt']}')}', overflow: TextOverflow.ellipsis)),
                    ], (value) => setState(() => countId = value ?? '')),
                    if (counts.isEmpty) ...[
                      const SizedBox(height: 10),
                      const Text('No verified physical count saved for this period.', style: TextStyle(color: muted, fontSize: 12)),
                      Align(alignment: Alignment.centerLeft, child: TextButton(onPressed: busy ? null : () => widget.controller.go(AppPage.rpci), child: const Text('Go to RPCI'))),
                    ],
                  ],
                  if (error != null) ...[
                    const SizedBox(height: 12),
                    Text(error, style: const TextStyle(color: signal, fontSize: 12)),
                  ],
                  const SizedBox(height: 22),
                  FilledButton.icon(
                    onPressed: busy || selectedReport == null || bytes == null || snapshot.hasError ? null : () => _export(selectedReport, bytes),
                    icon: const Icon(Icons.download_outlined, size: 18),
                    label: Text(busy ? 'Exporting…' : 'Export PDF'),
                  ),
                ],
              ),
            );
            final document = SizedBox(
              height: height,
              child: Panel(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text('Report Preview', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: ink)),
                    const SizedBox(height: 4),
                    Text(selectedReport == null ? 'Blank template · select the report parameters to populate it.' : 'Preview of the PDF to be exported.', style: const TextStyle(color: muted, fontSize: 12)),
                    const SizedBox(height: 12),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: ColoredBox(
                          color: const Color(0xFFE9EDF1),
                          child: snapshot.hasError
                            ? Center(child: Padding(padding: const EdgeInsets.all(16), child: Text('Unable to generate the PDF preview: ${snapshot.error}', style: const TextStyle(color: signal), textAlign: TextAlign.center)))
                            : bytes == null
                              ? const Center(child: CircularProgressIndicator())
                              : PdfPreview(
                                  key: ValueKey(fingerprint),
                                  build: (_) async => Uint8List.fromList(bytes),
                                  initialPageFormat: stock ? PdfPageFormat.a4 : PdfPageFormat.a4.landscape,
                                  allowPrinting: false,
                                  allowSharing: false,
                                  canChangePageFormat: false,
                                  canChangeOrientation: false,
                                  canDebug: false,
                                  useActions: false,
                                  dynamicLayout: false,
                                  onError: (context, error) => Center(child: Padding(padding: const EdgeInsets.all(16), child: Text('PDF preview unavailable: $error', textAlign: TextAlign.center))),
                                ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
            return LayoutBuilder(
              builder: (context, constraints) {
                if (constraints.maxWidth < 700) {
                  return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [parameters, const SizedBox(height: 14), document]);
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(width: (constraints.maxWidth * .32).clamp(245.0, 335.0).toDouble(), child: parameters),
                    const SizedBox(width: 14),
                    Expanded(child: document),
                  ],
                );
              },
            );
          },
        ),
      ],
    );
  }

  Widget _option<T>(String label, T value, List<DropdownMenuItem<T>> items, ValueChanged<T?>? onChanged) {
    return DropdownButtonFormField<T>(
      key: ValueKey('$label:$value'),
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      items: items,
      onChanged: busy ? null : onChanged,
    );
  }

  Future<void> _export(Map<String, dynamic> report, List<int> bytes) async {
    setState(() => busy = true);
    try {
      await downloadReport(report, bytes: bytes);
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Unable to export PDF: $error')));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }
}
