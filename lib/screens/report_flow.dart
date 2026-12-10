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
/// 1. Choose a month (RPCI) or an RIS (Stock Card).
/// 2. For RPCI, optionally type the physical count. Stock does not change.
/// 3. Download the Appendix PDF, and save a copy so it can be opened again.

Future<void> openRpci(BuildContext context, InventoryController controller, Map<String, dynamic> month) {
  return showDialog<void>(
    context: context,
    builder: (context) => _RpciFlow(controller: controller, month: month),
  );
}

Future<void> openStockCard(BuildContext context, InventoryController controller, String requestId) {
  return showDialog<void>(
    context: context,
    builder: (context) => _StockFlow(controller: controller, requestId: requestId),
  );
}

Future<void> openSavedReport(BuildContext context, Map<String, dynamic> report) {
  return showDialog<void>(
    context: context,
    builder: (context) => _SavedReport(report: report),
  );
}

Future<void> downloadReport(Map<String, dynamic> report) async {
  final bytes = await ReportPdf.build(report);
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
  await File(path).writeAsBytes(bytes);
}

class _RpciFlow extends StatefulWidget {
  const _RpciFlow({required this.controller, required this.month});

  final InventoryController controller;
  final Map<String, dynamic> month;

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
          SwitchListTile(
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
          if (error.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text(error, style: const TextStyle(color: Color(0xFFB42318)))),
          const SizedBox(height: 12),
          Row(
            children: [
              OutlinedButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
              const Spacer(),
              OutlinedButton(onPressed: _download, child: const Text('Download PDF')),
              const SizedBox(width: 8),
              FilledButton(onPressed: _save, child: const Text('Save copy')),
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
    } on InventoryException catch (exception) {
      setState(() => error = exception.message);
    }
  }

  Future<void> _save() async {
    try {
      final report = _draft();
      final saved = await widget.controller.update((state) {
        state.reports.insert(0, report);
        InventoryEngine.addAudit(state, 'RPCI saved', '${report['title']}');
      }, 'RPCI copy saved. Inventory balances were not changed.');
      if (saved && mounted) Navigator.pop(context);
    } on InventoryException catch (exception) {
      setState(() => error = exception.message);
    }
  }
}

class _StockFlow extends StatefulWidget {
  const _StockFlow({required this.controller, required this.requestId});

  final InventoryController controller;
  final String requestId;

  @override
  State<_StockFlow> createState() => _StockFlowState();
}

class _StockFlowState extends State<_StockFlow> {
  String itemId = '';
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
          DropdownButtonFormField<String>(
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
            Text(error, style: const TextStyle(color: Color(0xFFB42318)))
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
              OutlinedButton(onPressed: report == null ? null : () => downloadReport(report!), child: const Text('Download PDF')),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: report == null
                    ? null
                    : () async {
                        final copy = report!;
                        final saved = await widget.controller.update((state) {
                          state.reports.insert(0, copy);
                          InventoryEngine.addAudit(state, 'Stock Card saved', '${copy['title']}');
                        }, 'Stock Card copy saved.');
                        if (saved && context.mounted) Navigator.pop(context);
                      },
                child: const Text('Save copy'),
              ),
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
          if (!stock) _savedRpci(context) else _savedStock(context),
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
