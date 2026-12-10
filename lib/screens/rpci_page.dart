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
  bool semiannual = false;
  int year = DateTime.now().year;
  int month = DateTime.now().month;
  int semester = DateTime.now().month <= 6 ? 1 : 2;
  DateTime? countDate;
  int revision = 0;
  bool busy = false;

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
    final latest = end.isAfter(today) ? today : end;
    final date = countDate != null && !countDate!.isBefore(start) && !countDate!.isAfter(latest) ? countDate! : latest;
    final asOf = isoDate(date);
    final title = semiannual
        ? '${months[startMonth - 1]} – ${months[endMonth - 1]} $selectedYear'
        : '${months[selectedMonth - 1]} $selectedYear';
    final period = <String, dynamic>{
      'title': title,
      'start': isoDate(start),
      'end': isoDate(end),
      'asOf': asOf,
    };
    final saved = state.reports.where((report) =>
      report['kind'] == 'rpci' && report['verified'] == true &&
      report['periodStart'] == period['start'] && report['periodEnd'] == period['end']
    ).toList();

    return PageLayout(
      children: [
        const PageHeading(title: 'RPCI', subtitle: 'Record and verify the physical count of inventories.'),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 12,
                runSpacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  _field<bool>('Period', semiannual, const [
                    DropdownMenuItem(value: false, child: Text('Monthly')),
                    DropdownMenuItem(value: true, child: Text('Semiannual')),
                  ], (value) => _change(() => semiannual = value ?? false)),
                  _field<int>('Year', selectedYear, [
                    for (final option in years) DropdownMenuItem(value: option, child: Text('$option')),
                  ], (value) => _change(() => year = value ?? today.year)),
                  if (semiannual)
                    _field<int>('Semester', selectedSemester, [
                      const DropdownMenuItem(value: 1, child: Text('January – June')),
                      if (maxSemester == 2) const DropdownMenuItem(value: 2, child: Text('July – December')),
                    ], (value) => _change(() => semester = value ?? 1))
                  else
                    _field<int>('Month', selectedMonth, [
                      for (var i = 1; i <= maxMonth; i++) DropdownMenuItem(value: i, child: Text(months[i - 1])),
                    ], (value) => _change(() => month = value ?? selectedMonth)),
                  OutlinedButton.icon(
                    onPressed: busy ? null : () async {
                      final picked = await showDatePicker(context: context, initialDate: date, firstDate: start, lastDate: latest);
                      if (picked != null && mounted) setState(() { countDate = picked; revision++; });
                    },
                    icon: const Icon(Icons.calendar_today_outlined, size: 16),
                    label: Text('Count date: ${formatDate(asOf)}'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text('Book balances as of ${formatDate(asOf)}. Enter the quantities physically counted on this date.', style: const TextStyle(color: muted)),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (saved.isNotEmpty) ...[
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Saved physical counts for this period', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: ink)),
                const SizedBox(height: 8),
                for (final report in saved)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text('${formatDate('${report['asOf']}')} · ${report['countedBy']}'),
                    subtitle: Text('Saved ${formatTimestamp('${report['createdAt']}')}'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _viewCount(report),
                  ),
                const Text('To download a PDF, select the saved count in Reports.', style: TextStyle(color: muted, fontSize: 12)),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        _CountForm(
          key: ValueKey('${period['start']}:${period['end']}:$asOf:$revision'),
          controller: widget.controller,
          period: period,
          onBusy: (value) { if (mounted) setState(() => busy = value); },
          onSaved: () { if (mounted) setState(() => revision++); },
        ),
      ],
    );
  }

  Widget _field<T>(String label, T value, List<DropdownMenuItem<T>> items, ValueChanged<T?> onChanged) {
    return SizedBox(
      width: 180,
      child: DropdownButtonFormField<T>(
        key: ValueKey('$label:$value'),
        initialValue: value,
        isExpanded: true,
        decoration: InputDecoration(labelText: label),
        items: items,
        onChanged: busy ? null : onChanged,
      ),
    );
  }

  void _change(VoidCallback change) {
    setState(() {
      change();
      countDate = null;
      revision++;
    });
  }

  Future<void> _viewCount(Map<String, dynamic> report) => showDialog<void>(
    context: context,
    builder: (context) => AppFormDialog(
      title: 'Saved physical count',
      subtitle: '${report['title']} · ${formatDate('${report['asOf']}')} · ${report['countedBy']}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          dataTable(
            context,
            columns: const [
              DataColumn(label: Text('Supply item')),
              DataColumn(label: Text('Book')),
              DataColumn(label: Text('Actual')),
              DataColumn(label: Text('Difference')),
              DataColumn(label: Text('Remarks')),
            ],
            rows: [
              for (final row in (report['rows'] as List))
                DataRow(cells: [
                  DataCell(Text('${row['description']}')),
                  DataCell(Text('${row['book']}')),
                  DataCell(Text('${row['actual']}')),
                  DataCell(Text('${row['delta']}')),
                  DataCell(Text('${row['remarks']}')),
                ]),
            ],
          ),
          const SizedBox(height: 12),
          Align(alignment: Alignment.centerRight, child: FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Close'))),
        ],
      ),
    ),
  );
}

class _CountLine {
  _CountLine(this.item, this.book, this.unitValue);
  final SupplyItem item;
  final int book;
  final num unitValue;
  final actual = TextEditingController();
  final remarks = TextEditingController();
  int? get count => int.tryParse(actual.text.trim());
  void dispose() { actual.dispose(); remarks.dispose(); }
}

class _CountForm extends StatefulWidget {
  const _CountForm({super.key, required this.controller, required this.period, required this.onBusy, required this.onSaved});
  final InventoryController controller;
  final Map<String, dynamic> period;
  final ValueChanged<bool> onBusy;
  final VoidCallback onSaved;

  @override
  State<_CountForm> createState() => _CountFormState();
}

class _CountFormState extends State<_CountForm> {
  late final List<_CountLine> lines;
  final countedBy = TextEditingController();
  final search = TextEditingController();
  bool confirmed = false;
  bool busy = false;
  String error = '';

  @override
  void initState() {
    super.initState();
    lines = [
      for (final row in InventoryEngine.rpciRows(widget.controller.state!, widget.period['asOf'] as String))
        _CountLine(row['item'] as SupplyItem, row['book'] as int, row['unitValue'] as num),
    ];
  }

  @override
  void dispose() {
    for (final line in lines) { line.dispose(); }
    countedBy.dispose();
    search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = search.text.trim().toLowerCase();
    final visible = lines.where((line) => '${line.item.description} ${line.item.stockNo}'.toLowerCase().contains(query));
    final tally = lines.where((line) => line.count == line.book).length;
    final shortage = lines.where((line) => line.count != null && line.count! < line.book).length;
    final overage = lines.where((line) => line.count != null && line.count! > line.book).length;
    final uncounted = lines.where((line) => line.count == null).length;
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Physical Count', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: ink)),
          const SizedBox(height: 10),
          SearchField(controller: search, hint: 'Search supply item or stock number', onChanged: (_) => setState(() {})),
          const SizedBox(height: 12),
          if (lines.isEmpty)
            const EmptyNote('No purchased items are available for this count date.')
          else ...[
            dataTable(
              context,
              columns: const [
                DataColumn(label: Text('Supply item / Stock No.')),
                DataColumn(label: Text('Unit value')),
                DataColumn(label: Text('Balance per card')),
                DataColumn(label: Text('Actual count')),
                DataColumn(label: Text('Difference')),
                DataColumn(label: Text('Remarks')),
              ],
              rows: [
                for (final line in visible)
                  DataRow(cells: [
                    DataCell(Text('${line.item.description} · ${line.item.stockNo}')),
                    DataCell(Text(money(line.unitValue))),
                    DataCell(Text('${line.book} ${line.item.unit}')),
                    DataCell(SizedBox(width: 95, child: TextField(
                      controller: line.actual,
                      enabled: !busy,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(hintText: 'Count', isDense: true, contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 8)),
                      onChanged: (_) => setState(() => confirmed = false),
                    ))),
                    DataCell(Text(
                      line.count == null ? 'Not counted' : line.count == line.book ? 'Tally' : line.count! < line.book ? 'Shortage: ${line.book - line.count!}' : 'Overage: ${line.count! - line.book}',
                      style: TextStyle(color: line.count == null ? muted : line.count == line.book ? const Color(0xFF067647) : line.count! < line.book ? signal : const Color(0xFFB54708), fontWeight: FontWeight.w600),
                    )),
                    DataCell(SizedBox(width: 180, child: TextField(
                      controller: line.remarks,
                      enabled: !busy,
                      decoration: const InputDecoration(hintText: 'Optional remarks', isDense: true, contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 8)),
                    ))),
                  ]),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 18,
              runSpacing: 10,
              children: [
                Text('Tally: $tally', style: const TextStyle(color: Color(0xFF067647), fontWeight: FontWeight.w700)),
                Text('Shortage: $shortage', style: const TextStyle(color: signal, fontWeight: FontWeight.w700)),
                Text('Overage: $overage', style: const TextStyle(color: Color(0xFFB54708), fontWeight: FontWeight.w700)),
                Text('Not counted: $uncounted', style: const TextStyle(color: muted, fontWeight: FontWeight.w700)),
              ],
            ),
            const SizedBox(height: 14),
            TextField(controller: countedBy, enabled: !busy, decoration: const InputDecoration(labelText: 'Counted by')),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: confirmed,
              onChanged: busy ? null : (value) => setState(() => confirmed = value ?? false),
              title: Text('I confirm the quantities were physically counted on ${formatDate(widget.period['asOf'] as String)}.'),
            ),
            if (error.isNotEmpty) Text(error, style: const TextStyle(color: signal)),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton(onPressed: busy ? null : _save, child: Text(busy ? 'Saving…' : 'Save Physical Count')),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _save() async {
    try {
      final current = widget.controller.state!;
      final currentRows = InventoryEngine.rpciRows(current, widget.period['asOf'] as String);
      if (currentRows.length != lines.length || currentRows.any((row) => !lines.any((line) => line.item.id == (row['item'] as SupplyItem).id && line.book == row['book'] && line.unitValue == row['unitValue']))) {
        throw InventoryException('Recorded balances changed. Reopen RPCI and verify the counts again.');
      }
      final report = ReportBuilder.rpci(
        current, widget.period,
        verify: true,
        counts: {for (final line in lines) line.item.id: line.actual.text},
        notes: {for (final line in lines) line.item.id: line.remarks.text},
        countedBy: countedBy.text,
        confirmed: confirmed,
      );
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
