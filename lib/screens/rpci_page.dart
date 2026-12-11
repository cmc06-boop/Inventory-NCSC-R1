import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../format.dart';
import '../logic/inventory_engine.dart';
import '../models/inventory_models.dart';
import '../reports/report_builder.dart';
import '../state/inventory_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

class RpciPage extends StatefulWidget {
  const RpciPage({super.key, required this.controller});
  final InventoryController controller;

  @override
  State<RpciPage> createState() => _RpciPageState();
}

class _RpciPageState extends State<RpciPage> {
  int year = DateTime.now().year;
  int month = DateTime.now().month;
  int revision = 0;
  bool busy = false;
  String query = '';
  late final Timer _dateTimer;
  String _displayDate = todayIso();

  @override
  void initState() {
    super.initState();
    _dateTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      final date = todayIso();
      if (mounted && !busy && date != _displayDate) {
        setState(() => _displayDate = date);
      }
    });
  }

  @override
  void dispose() {
    _dateTimer.cancel();
    super.dispose();
  }

  static const months = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December',
  ];

  @override
  Widget build(BuildContext context) {
    final state = widget.controller.state!;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final years = <int>{
      today.year,
      for (final period in InventoryEngine.rpciMonths(state))
        int.parse((period['start'] as String).substring(0, 4)),
      for (final report in state.reports.where(ReportBuilder.isMonthlyCount))
        int.parse((report['periodStart'] as String).substring(0, 4)),
    }.toList()..sort((a, b) => b.compareTo(a));
    final selectedYear = years.contains(year) ? year : today.year;
    final maxMonth = selectedYear == today.year ? today.month : 12;
    final selectedMonth = month.clamp(1, maxMonth).toInt();
    final start = DateTime(selectedYear, selectedMonth, 1);
    final end = DateTime(selectedYear, selectedMonth + 1, 0);
    final closed = !ReportBuilder.isOpenMonth(isoDate(start), isoDate(end), now: now);
    final saved = ReportBuilder.monthlyCount(state, isoDate(start), isoDate(end));
    final asOf = saved == null ? isoDate(end.isAfter(today) ? today : end) : saved['asOf'] as String;
    final title = '${months[selectedMonth - 1]} $selectedYear';
    final period = <String, dynamic>{
      'title': title,
      'start': isoDate(start),
      'end': isoDate(end),
      'asOf': asOf,
    };

    return PageLayout(
      children: [
        const PageHeading(title: 'RPCI', subtitle: 'Record and verify the physical count of inventories.'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SearchField(
              width: 360,
              hint: 'Search supply item or stock number',
              onChanged: (value) => setState(() => query = value),
            ),
            FilterMenu<int>(
              value: selectedYear,
              width: 130,
              items: [
                for (final option in years) DropdownMenuItem(value: option, child: Text('$option')),
              ],
              onChanged: (value) {
                if (!busy) _change(() => year = value ?? today.year);
              },
            ),
            FilterMenu<int>(
              value: selectedMonth,
              width: 180,
              items: [
                for (var i = 1; i <= maxMonth; i++) DropdownMenuItem(value: i, child: Text(months[i - 1])),
              ],
              onChanged: (value) {
                if (!busy) _change(() => month = value ?? selectedMonth);
              },
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(children: [
          Icon(closed ? Icons.lock_outline : Icons.lock_open_outlined, size: 16, color: closed ? muted : const Color(0xFF067647)),
          const SizedBox(width: 6),
          Text(closed ? 'Closed' : 'Open', style: TextStyle(fontWeight: FontWeight.w700, color: closed ? muted : const Color(0xFF067647))),
        ]),
        if (closed) ...[
          const SizedBox(height: 4),
          Text(saved == null ? 'This month has ended without a saved physical count. Entry is no longer available.' : 'This month has ended. Saved counts are read-only and can be exported from Reports.', style: const TextStyle(color: muted)),
        ] else if (saved == null) ...[
          const SizedBox(height: 4),
          Text('Book balances as of ${formatDate(asOf)}. Enter the quantities counted for this date.', style: const TextStyle(color: muted)),
        ],
        const SizedBox(height: 14),
        _CountForm(
          key: ValueKey('${period['start']}:${period['end']}:$asOf:$revision:$closed'),
          closed: closed,
          controller: widget.controller,
          period: period,
          saved: saved,
          query: query,
          onBusy: (value) { if (mounted) setState(() => busy = value); },
          onSaved: () { if (mounted) setState(() => revision++); },
        ),
      ],
    );
  }

  void _change(VoidCallback change) {
    setState(() {
      change();
      revision++;
    });
  }


}

class _CountLine {
  _CountLine(this.itemId, this.description, this.stockNo, this.unit, this.book, this.unitValue);
  final String itemId;
  final String description;
  final String stockNo;
  final String unit;
  final int book;
  final num unitValue;
  final actual = TextEditingController();
  String remarks = '';
  int? get count => int.tryParse(actual.text.trim());
  void dispose() { actual.dispose(); }
}

class _CountForm extends StatefulWidget {
  const _CountForm({super.key, required this.controller, required this.period, required this.saved, required this.query, required this.onBusy, required this.onSaved, required this.closed});
  final InventoryController controller;
  final Map<String, dynamic> period;
  final Map<String, dynamic>? saved;
  final bool closed;
  final String query;
  final ValueChanged<bool> onBusy;
  final VoidCallback onSaved;

  @override
  State<_CountForm> createState() => _CountFormState();
}

class _CountFormState extends State<_CountForm> {
  late final List<_CountLine> lines;
  bool busy = false;
  String error = '';

  @override
  void initState() {
    super.initState();
    final saved = widget.saved;
    if (saved != null) {
      lines = [
        for (final row in (saved['rows'] as List))
          _CountLine('${row['itemId'] ?? ''}', '${row['description'] ?? ''}', '${row['stockNo'] ?? ''}', '${row['unit'] ?? ''}', (row['book'] as num).toInt(), row['unitValue'] as num)
            ..actual.text = '${row['actual'] ?? ''}'
            ..remarks = '${row['remarks'] ?? ''}'.replaceFirst(RegExp(r'^(Count matched|Shortage|Overage)(: |$)'), ''),
      ];
    } else if (widget.closed) {
      lines = [];
    } else {
      lines = [
        for (final row in InventoryEngine.rpciRows(widget.controller.state!, widget.period['asOf'] as String))
          _fromBookRow(row),
      ];
    }
  }

  _CountLine _fromBookRow(Map<String, dynamic> row) {
    final item = row['item'] as SupplyItem;
    return _CountLine(item.id, item.description, item.stockNo, item.unit, row['book'] as int, row['unitValue'] as num);
  }

  @override
  void dispose() {
    for (final line in lines) { line.dispose(); }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = widget.query.trim().toLowerCase();
    final visible = lines.where((line) => '${line.description} ${line.stockNo}'.toLowerCase().contains(query));
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Physical Count', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: ink)),
          const SizedBox(height: 10),
          if (lines.isEmpty)
            EmptyNote(widget.closed ? 'No saved physical count for this closed month.' : 'No purchased items are available for this count date.')
          else ...[
            dataTable(
              context,
              columns: const [
                DataColumn(label: Text('Supply item / Stock No.')),
                DataColumn(label: Text('Unit value')),
                DataColumn(label: Text('Balance per card')),
                DataColumn(label: Text('Actual count')),
                DataColumn(label: Text('Difference')),
              ],
              rows: [
                for (final line in visible)
                  DataRow(cells: [
                    DataCell(Text('${line.description} · ${line.stockNo}')),
                    DataCell(Text(money(line.unitValue))),
                    DataCell(Text('${line.book} ${line.unit}')),
                    if (widget.closed)
                      DataCell(Text(line.actual.text.isEmpty ? '—' : line.actual.text))
                    else DataCell(SizedBox(width: 95, child: TextField(
                      controller: line.actual,
                      enabled: !busy,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(hintText: 'Count', isDense: true, contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 8)),
                      onChanged: (_) => setState(() {}),
                    ))),
                    DataCell(Text(
                      line.count == null ? 'Not counted' : line.count == line.book ? 'Tally' : line.count! < line.book ? 'Shortage: ${line.book - line.count!}' : 'Overage: ${line.count! - line.book}',
                      style: TextStyle(color: line.count == null ? muted : line.count == line.book ? const Color(0xFF067647) : line.count! < line.book ? signal : const Color(0xFFB54708), fontWeight: FontWeight.w600),
                    )),
                  ]),
              ],
            ),
            if (!widget.closed) ...[
              const SizedBox(height: 14),
              if (error.isNotEmpty) Text(error, style: const TextStyle(color: signal)),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton(onPressed: busy ? null : _save, child: Text(busy ? 'Saving…' : widget.saved == null ? 'Save Physical Count' : 'Update Physical Count')),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Future<void> _save() async {
    try {
      ReportBuilder.requireOpenMonth(widget.period['start'] as String, widget.period['end'] as String);
      final current = widget.controller.state!;
      final previous = widget.saved;
      final latest = ReportBuilder.monthlyCount(current, widget.period['start'] as String, widget.period['end'] as String);
      if (latest?['id'] != previous?['id']) {
        throw InventoryException('The monthly count changed. Reopen RPCI before saving.');
      }
      Map<String, dynamic> report;
      if (previous != null) {
        report = ReportBuilder.correctMonthlyCount(previous,
          [for (final line in lines) line.actual.text],
          [for (final line in lines) line.remarks],
        );
      } else {
        final currentRows = InventoryEngine.rpciRows(current, widget.period['asOf'] as String);
        if (currentRows.length != lines.length || currentRows.any((row) => !lines.any((line) => line.itemId == (row['item'] as SupplyItem).id && line.book == row['book'] && line.unitValue == row['unitValue']))) {
          throw InventoryException('Recorded balances changed. Reopen RPCI and verify the counts again.');
        }
        report = ReportBuilder.rpci(
          current, widget.period,
          verify: true,
          counts: {for (final line in lines) line.itemId: line.actual.text},
          notes: {for (final line in lines) line.itemId: line.remarks},
          requireCounterName: false,
          confirmed: true,
        );
      }
      report['recordedBy'] = current.account.name;
      setState(() { busy = true; error = ''; });
      widget.onBusy(true);
      final saved = await widget.controller.savePhysicalCount(report);
      if (!mounted) return;
      if (saved) {
        widget.onBusy(false);
        widget.onSaved();
      } else {
        setState(() { busy = false; error = widget.controller.message ?? 'Unable to save physical count.'; });
        widget.onBusy(false);
      }
    } on InventoryException catch (exception) {
      if (mounted) setState(() => error = exception.message);
    }
  }
}
