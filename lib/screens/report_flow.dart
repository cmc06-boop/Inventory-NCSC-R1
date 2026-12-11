import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../format.dart';
import '../logic/inventory_engine.dart';
import '../models/inventory_models.dart';
import '../reports/report_builder.dart';
import '../reports/report_pdf.dart';
import '../state/inventory_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

/// Report flow, in the same order as the prototype:
/// Choose report options, preview the report and download the Appendix PDF.
/// Physical count verification never changes inventory balances.

Future<void> openRpci(BuildContext context, InventoryController controller, Map<String, dynamic> month, {bool? verify}) {
  final start = '${month['start'] ?? ''}';
  final end = '${month['end'] ?? ''}';
  if (!ReportBuilder.isOpenMonth(start, end)) {
    final state = controller.state;
    final saved = state == null ? null : ReportBuilder.monthlyCount(state, start, end);
    if (saved != null) return openSavedReport(context, saved);
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('This month is closed or unavailable. No new physical count can be entered.')));
    return Future<void>.value();
  }
  return showDialog<void>(
    context: context,
    builder: (context) => _RpciFlow(controller: controller, month: month, initialVerify: verify),
  );
}

Future<void> openStockCard(BuildContext context, InventoryController controller, String requestId, {String? selectedItemId}) {
  return showDialog<void>(
    context: context,
    builder: (context) => _StockFlow(controller: controller, requestId: requestId, selectedItemId: selectedItemId),
  );
}

Future<void> openSavedReport(BuildContext context, Map<String, dynamic> report) {
  return showDialog<void>(
    context: context,
    builder: (context) => _SavedReport(report: report),
  );
}

Future<void> downloadReport(Map<String, dynamic> report, {List<int>? bytes}) async {
  final output = bytes ?? await ReportPdf.build(report);
  final kind = report['kind'] == 'stock' ? 'appendix-58-stock-card' : 'appendix-66-rpci';
  final stamp = (report['asOf'] ?? report['createdAt'] ?? 'report').toString().replaceAll(':', '-');
  var path = await FilePicker.platform.saveFile(
    dialogTitle: 'Download PDF',
    fileName: '$kind-$stamp.pdf',
    type: FileType.custom,
    allowedExtensions: ['pdf'],
  );
  if (path == null) return;
  if (!path.toLowerCase().endsWith('.pdf')) path = '$path.pdf';
  await File(path).writeAsBytes(output);
}

class _RpciFlow extends StatefulWidget {
  const _RpciFlow({required this.controller, required this.month, this.initialVerify});

  final InventoryController controller;
  final Map<String, dynamic> month;
  final bool? initialVerify;

  @override
  State<_RpciFlow> createState() => _RpciFlowState();
}

class _RpciFlowState extends State<_RpciFlow> {
  bool verify = false;
  bool confirmed = false;
  String error = '';
  late final TextEditingController countedBy;
  late final List<({String id, String label, int book, TextEditingController count})> lines;

  @override
  void initState() {
    super.initState();
    verify = widget.initialVerify ?? false;
    countedBy = TextEditingController();
    final source = InventoryEngine.rpciRows(widget.controller.state!, widget.month['asOf'] as String);
    lines = [
      for (final row in source)
        (
          id: (row['item'] as SupplyItem).id,
          label: '${(row['item'] as SupplyItem).description}  (${(row['item'] as SupplyItem).stockNo})',
          book: row['book'] as int,
          count: TextEditingController(),
        ),
    ];
  }

  @override
  void dispose() {
    countedBy.dispose();
    for (final line in lines) {
      line.count.dispose();
    }
    super.dispose();
  }

  Map<String, dynamic> _draft() {
    return ReportBuilder.rpci(
      widget.controller.state!,
      widget.month,
      verify: verify,
      counts: {for (final line in lines) line.id: line.count.text},
      countedBy: countedBy.text,
      confirmed: confirmed,
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppFormDialog(
      title: 'Appendix 66 – RPCI',
      subtitle: '${widget.month['title']} · as of ${formatDate(widget.month['asOf'] as String)}. A physical count does not change stock.',
      width: 860,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.initialVerify == null) SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Enter the physical count'),
            subtitle: const Text('Leave this off to keep a draft with the book balance only.'),
            value: verify,
            onChanged: (value) => setState(() => verify = value),
          ),
          if (verify) ...[
            const Text('Enter quantities actually counted. Zero means none were found.', style: TextStyle(color: muted)),
            const SizedBox(height: 10),
            const Padding(
              padding: EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  Expanded(child: Text('Supply item', style: TextStyle(fontWeight: FontWeight.w700, color: muted, fontSize: 12))),
                  SizedBox(width: 72, child: Text('Per card', textAlign: TextAlign.right, style: TextStyle(fontWeight: FontWeight.w700, color: muted, fontSize: 12))),
                  SizedBox(width: 12),
                  SizedBox(width: 110, child: Text('Actual', style: TextStyle(fontWeight: FontWeight.w700, color: muted, fontSize: 12))),
                  SizedBox(width: 56, child: Text('+/-', textAlign: TextAlign.right, style: TextStyle(fontWeight: FontWeight.w700, color: muted, fontSize: 12))),
                ],
              ),
            ),
            for (final line in lines)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(child: Text(line.label, maxLines: 2, overflow: TextOverflow.ellipsis)),
                    SizedBox(width: 72, child: Text('${line.book}', textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.w700))),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: 110,
                      child: TextField(
                        controller: line.count,
                        decoration: const InputDecoration(labelText: 'Actual', isDense: true),
                        keyboardType: TextInputType.number,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    SizedBox(
                      width: 56,
                      child: Text(_difference(line), textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
              ),
            TextField(controller: countedBy, decoration: const InputDecoration(labelText: 'Counted by')),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: confirmed,
              onChanged: (value) => setState(() => confirmed = value ?? false),
              title: const Text('I confirm that these quantities were physically counted for the selected date.'),
            ),
          ] else
            _bookTable(),
          if (error.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text(error, style: const TextStyle(color: signal))),
          const SizedBox(height: 12),
          Row(
            children: [
              OutlinedButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
              const Spacer(),
              FilledButton(onPressed: _download, child: const Text('Download PDF')),
            ],
          ),
        ],
      ),
    );
  }

  Widget _bookTable() {
    return dataTable(
      context,
      columns: const [
        DataColumn(label: Text('Supply item')),
        DataColumn(label: Text('Per card')),
        DataColumn(label: Text('Unit value')),
      ],
      rows: [
        for (final line in lines)
          DataRow(cells: [
            DataCell(Text(line.label)),
            DataCell(Text('${line.book}')),
            DataCell(Text(money((InventoryEngine.rpciRows(widget.controller.state!, widget.month['asOf'] as String).firstWhere((row) => (row['item'] as SupplyItem).id == line.id)['unitValue'] as num)))),
          ]),
      ],
    );
  }

  String _difference(({String id, String label, int book, TextEditingController count}) line) {
    final actual = int.tryParse(line.count.text.trim());
    if (actual == null) return '—';
    final delta = actual - line.book;
    return delta > 0 ? '+$delta' : '$delta';
  }

  Future<void> _download() async {
    try {
      await downloadReport(_draft());
      if (mounted) setState(() => error = '');
    } catch (exception) {
      if (mounted) setState(() => error = exception is InventoryException ? exception.message : exception.toString());
    }
  }

}

class _StockFlow extends StatefulWidget {
  const _StockFlow({required this.controller, required this.requestId, this.selectedItemId});

  final InventoryController controller;
  final String requestId;
  final String? selectedItemId;

  @override
  State<_StockFlow> createState() => _StockFlowState();
}

class _StockFlowState extends State<_StockFlow> {
  late String itemId = widget.selectedItemId ?? '';
  String error = '';

  @override
  Widget build(BuildContext context) {
    final state = widget.controller.state!;
    final request = state.requests.firstWhere((row) => row.id == widget.requestId);
    final progress = InventoryEngine.requestLines(state, request.id);
    Map<String, dynamic>? report;
    try {
      report = ReportBuilder.stockCard(state, request.id, itemId: itemId);
      error = '';
    } on InventoryException catch (exception) {
      error = exception.message;
    }

    return AppFormDialog(
      title: 'Appendix 58 – Stock Card',
      subtitle: '${request.reference} · ${InventoryEngine.officeName(state, request.officeId)}',
      width: 860,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.selectedItemId == null) DropdownButtonFormField<String>(
            initialValue: itemId,
            decoration: const InputDecoration(labelText: 'Supply item'),
            items: [
              const DropdownMenuItem(value: '', child: Text('All items in this RIS')),
              for (final line in progress) DropdownMenuItem(value: line.item.id, child: Text('${line.item.stockNo} – ${line.item.description}')),
            ],
            onChanged: (value) => setState(() => itemId = value ?? ''),
          ),
          const SizedBox(height: 12),
          if (report == null)
            Text(error, style: const TextStyle(color: signal))
          else
            for (final section in (report['sections'] as List).map((row) => Map<String, dynamic>.from(row as Map))) ...[
              Text('${section['description']}', style: const TextStyle(fontWeight: FontWeight.w800, color: ink)),
              Text('Requested ${section['requested']} · issued ${section['issued']} · remaining ${section['remaining']}', style: const TextStyle(color: muted, fontSize: 12)),
              const SizedBox(height: 6),
              _movementTable(context, section),
              const SizedBox(height: 12),
            ],
          Row(
            children: [
              OutlinedButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
              const Spacer(),
              FilledButton(onPressed: report == null ? null : () => downloadReport(report!), child: const Text('Download PDF')),
            ],
          ),
        ],
      ),
    );
  }
}

class _SavedReport extends StatelessWidget {
  const _SavedReport({required this.report});

  final Map<String, dynamic> report;

  @override
  Widget build(BuildContext context) {
    final stock = report['kind'] == 'stock';
    return AppFormDialog(
      title: '${report['title'] ?? 'Saved report'}',
      subtitle: 'Saved ${formatTimestamp('${report['createdAt'] ?? ''}')}. This copy does not follow later stock changes.',
      width: 860,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!stock) ...[
            Text('As of ${formatDate('${report['asOf']}')} · Counted by ${report['countedBy'] ?? '—'}', style: const TextStyle(color: muted)),
            const SizedBox(height: 8),
            _savedRpci(context),
          ] else _savedStock(context),
          const SizedBox(height: 12),
          Row(
            children: [
              OutlinedButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
              const Spacer(),
              FilledButton(onPressed: () => downloadReport(report), child: const Text('Download PDF')),
            ],
          ),
        ],
      ),
    );
  }

  Widget _savedRpci(BuildContext context) {
    final rows = (report['rows'] as List?) ?? [];
    return dataTable(
      context,
      columns: const [
        DataColumn(label: Text('Description')),
        DataColumn(label: Text('Per card')),
        DataColumn(label: Text('On hand')),
        DataColumn(label: Text('Difference')),
        DataColumn(label: Text('Remarks')),
      ],
      rows: [
        for (final raw in rows)
          DataRow(cells: [
            DataCell(Text('${(raw as Map)['description']}')),
            DataCell(Text('${raw['book']}')),
            DataCell(Text(raw['actual'] == null ? '—' : '${raw['actual']}')),
            DataCell(Text(raw['delta'] == null ? '—' : '${(raw['delta'] as num) > 0 ? '+' : ''}${raw['delta']}')),
            DataCell(Text('${raw['remarks']}')),
          ]),
      ],
    );
  }

  Widget _savedStock(BuildContext context) {
    final sections = (report['sections'] as List?) ?? [];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final raw in sections) ...[
          Text('${(raw as Map)['description']}', style: const TextStyle(fontWeight: FontWeight.w800, color: ink)),
          const SizedBox(height: 6),
          _movementTable(context, Map<String, dynamic>.from(raw)),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}

Widget _movementTable(BuildContext context, Map<String, dynamic> section) {
  final rows = (section['rows'] as List).map((row) => Map<String, dynamic>.from(row as Map)).toList();
  return dataTable(
    context,
    columns: const [
      DataColumn(label: Text('Date')),
      DataColumn(label: Text('Reference')),
      DataColumn(label: Text('Receipt')),
      DataColumn(label: Text('Issue')),
      DataColumn(label: Text('Office')),
      DataColumn(label: Text('Balance')),
    ],
    rows: [
      for (final row in rows)
        DataRow(cells: [
          DataCell(Text(formatDate('${row['date']}'))),
          DataCell(Text('${row['reference']}')),
          DataCell(Text('${row['receipt']}')),
          DataCell(Text('${row['issue']}')),
          DataCell(Text('${row['office']}')),
          DataCell(Text('${row['balance']}')),
        ]),
    ],
  );
}
