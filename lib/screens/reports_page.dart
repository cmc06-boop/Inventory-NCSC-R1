import 'package:material_ui/material_ui.dart';

import '../format.dart';
import '../logic/inventory_engine.dart';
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
  bool stock = false;
  final search = TextEditingController();
  String year = '';
  String month = '';
  String officeId = '';
  String itemId = '';
  String? from;
  String? to;
  int page = 0;

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.controller.state!;
    final rows = stock ? _stockRows(state) : _rpciRows(state);
    final pages = pageCount(rows.length);
    final safePage = page.clamp(0, pages - 1);
    final visible = slicePage(rows, safePage);

    return ListView(
      padding: pagePadding,
      children: [
        const PageHeading(
          title: 'Reports',
          subtitle: 'Prepare Appendix 66 or Appendix 58, download the PDF, and keep a copy.',
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: SegmentedButton<bool>(
            expandedInsets: null,
            style: SegmentedButton.styleFrom(visualDensity: VisualDensity.compact),
            segments: const [
              ButtonSegment(value: false, label: Text('RPCI  ·  Appendix 66'), icon: Icon(Icons.fact_check_outlined)),
              ButtonSegment(value: true, label: Text('Stock Card  ·  Appendix 58'), icon: Icon(Icons.receipt_long_outlined)),
            ],
            selected: {stock},
            onSelectionChanged: (value) => setState(() {
              stock = value.first;
              page = 0;
            }),
          ),
        ),
        const SizedBox(height: 14),
        _filters(state),
        if (stock && from != null && to != null && from!.compareTo(to!) > 0)
          const Padding(padding: EdgeInsets.only(top: 8), child: Text('Choose a From date on or before the To date.', style: TextStyle(color: Color(0xFFB54708)))),
        const SizedBox(height: 14),
        Panel(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
          child: rows.isEmpty
              ? EmptyNote(stock ? 'No matching Stock Cards.' : 'No matching monthly reports.')
              : dataTable(
                  context,
                  columns: stock
                      ? const [
                          DataColumn(label: Text('RIS')),
                          DataColumn(label: Text('Office')),
                          DataColumn(label: Text('Items')),
                          DataColumn(label: Text('Last release')),
                          DataColumn(label: Text('Status')),
                        ]
                      : const [
                          DataColumn(label: Text('Month')),
                          DataColumn(label: Text('As of')),
                          DataColumn(label: Text('Items')),
                          DataColumn(label: Text('Period')),
                        ],
                  rows: [
                    for (final row in visible)
                      stock ? _stockRow(context, row) : _monthRow(context, row),
                  ],
                ),
        ),
        PageBar(page: safePage, pages: pages, onPage: (value) => setState(() => page = value)),
        const SizedBox(height: 22),
        const Text('Saved copies', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: ink)),
        const SizedBox(height: 8),
        Panel(
          child: state.reports.isEmpty
              ? const EmptyNote('No copies saved yet. Open a report and choose Save copy.')
              : Column(
                  children: [
                    for (final report in state.reports)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('${report['title'] ?? 'Report'}', style: const TextStyle(fontWeight: FontWeight.w700, color: ink)),
                                  const SizedBox(height: 2),
                                  Text('${report['kind'] == 'stock' ? 'Stock Card' : 'RPCI'} · ${formatTimestamp('${report['createdAt'] ?? ''}')}', style: const TextStyle(color: muted, fontSize: 12)),
                                ],
                              ),
                            ),
                            TextButton(onPressed: () => openSavedReport(context, Map<String, dynamic>.from(report)), child: const Text('Open')),
                            TextButton(onPressed: () => downloadReport(Map<String, dynamic>.from(report)), child: const Text('PDF')),
                          ],
                        ),
                      ),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _filters(dynamic state) {
    if (!stock) {
      final years = widget.controller.state!.purchases.map((row) => row.date.substring(0, 4)).toSet().toList()..sort((a, b) => b.compareTo(a));
      return Wrap(
        spacing: 8,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          SearchField(
            width: 280,
            controller: search,
            hint: 'Search report month or year',
            onChanged: (_) => setState(() => page = 0),
          ),
          FilterMenu<String>(
            value: year,
            width: 140,
            items: [
              const DropdownMenuItem(value: '', child: Text('All years')),
              for (final value in years) DropdownMenuItem(value: value, child: Text(value)),
            ],
            onChanged: (value) => setState(() {
              year = value ?? '';
              page = 0;
            }),
          ),
          FilterMenu<String>(
            value: month,
            width: 160,
            items: [
              const DropdownMenuItem(value: '', child: Text('All months')),
              for (var index = 1; index <= 12; index++)
                DropdownMenuItem(value: index.toString().padLeft(2, '0'), child: Text(_monthName(index))),
            ],
            onChanged: (value) => setState(() {
              month = value ?? '';
              page = 0;
            }),
          ),
          if (search.text.isNotEmpty || year.isNotEmpty || month.isNotEmpty)
            TextButton(onPressed: () => setState(() { search.clear(); year = ''; month = ''; page = 0; }), child: const Text('Clear')),
        ],
      );
    }

    final offices = widget.controller.state!.offices;
    final items = widget.controller.state!.items.toList()..sort((a, b) => a.description.compareTo(b.description));
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        SearchField(
          width: 300,
          controller: search,
          hint: 'Search RIS, office, or supply item',
          onChanged: (_) => setState(() => page = 0),
        ),
        FilterMenu<String>(
          value: officeId,
          width: 150,
          items: [
            const DropdownMenuItem(value: '', child: Text('All offices')),
            for (final office in offices) DropdownMenuItem(value: office.id, child: Text(office.code)),
          ],
          onChanged: (value) => setState(() {
            officeId = value ?? '';
            page = 0;
          }),
        ),
        FilterMenu<String>(
          value: itemId,
          width: 140,
          items: [
            const DropdownMenuItem(value: '', child: Text('All items')),
            for (final item in items) DropdownMenuItem(value: item.id, child: Text(item.stockNo)),
          ],
          onChanged: (value) => setState(() {
            itemId = value ?? '';
            page = 0;
          }),
        ),
        DateFieldButton(label: 'From', value: from, onChanged: (value) => setState(() { from = value; page = 0; })),
        DateFieldButton(label: 'To', value: to, onChanged: (value) => setState(() { to = value; page = 0; })),
        if (search.text.isNotEmpty || officeId.isNotEmpty || itemId.isNotEmpty || from != null || to != null)
          TextButton(
            onPressed: () => setState(() {
              search.clear();
              officeId = '';
              itemId = '';
              from = null;
              to = null;
              page = 0;
            }),
            child: const Text('Clear'),
          ),
      ],
    );
  }

  List<Map<String, dynamic>> _rpciRows(dynamic state) {
    final needle = search.text.trim().toLowerCase();
    return InventoryEngine.rpciMonths(widget.controller.state!).where((row) {
      final title = row['title'] as String;
      final start = row['start'] as String;
      if (year.isNotEmpty && !start.startsWith(year)) return false;
      if (month.isNotEmpty && start.substring(5, 7) != month) return false;
      return needle.isEmpty || title.toLowerCase().contains(needle) || start.contains(needle);
    }).toList();
  }

  List<Map<String, dynamic>> _stockRows(dynamic state) {
    final records = widget.controller.state!;
    final needle = search.text.trim().toLowerCase();
    final matched = <Map<String, dynamic>>[];
    for (final request in records.requests.where((row) => row.active)) {
      if (officeId.isNotEmpty && request.officeId != officeId) continue;
      final lines = InventoryEngine.requestLines(records, request.id);
      if (itemId.isNotEmpty && lines.every((line) => line.item.id != itemId)) continue;
      final releases = records.issuances.where((row) => row.requestId == request.id && row.active).toList()..sort((a, b) => a.date.compareTo(b.date));
      final dates = [request.date, ...releases.map((row) => row.date)];
      if ((from != null || to != null) && !dates.any((date) => (from == null || date.compareTo(from!) >= 0) && (to == null || date.compareTo(to!) <= 0))) {
        continue;
      }
      final office = InventoryEngine.officeName(records, request.officeId);
      final names = lines.map((line) => '${line.item.description} ${line.item.stockNo}').join(' ');
      final haystack = '${request.reference} $office $names'.toLowerCase();
      if (needle.isNotEmpty && !haystack.contains(needle)) continue;
      matched.add({
        'id': request.id,
        'reference': request.reference,
        'office': office,
        'items': lines.length,
        'last': releases.isEmpty ? '' : releases.last.date,
        'status': InventoryEngine.requestStatus(records, request),
      });
    }
    matched.sort((a, b) => ('${b['last']}'.isEmpty ? '${b['reference']}' : '${b['last']}').compareTo('${a['last']}'.isEmpty ? '${a['reference']}' : '${a['last']}'));
    return matched;
  }

  DataRow _monthRow(BuildContext context, Map<String, dynamic> row) {
    return DataRow(
      onSelectChanged: (_) => openRpci(context, widget.controller, row),
      cells: [
        DataCell(Text(row['title'] as String, style: const TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF1B4F8A)))),
        DataCell(Text(formatDate(row['asOf'] as String))),
        DataCell(Text('${row['itemCount']}')),
        DataCell(Text(row['inProgress'] == true ? 'In progress' : 'Closed')),
      ],
    );
  }

  DataRow _stockRow(BuildContext context, Map<String, dynamic> row) {
    return DataRow(
      onSelectChanged: (_) => openStockCard(context, widget.controller, row['id'] as String),
      cells: [
        DataCell(Text(row['reference'] as String, style: const TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF1B4F8A)))),
        DataCell(Text(row['office'] as String)),
        DataCell(Text('${row['items']}')),
        DataCell(Text((row['last'] as String).isEmpty ? 'Not issued yet' : formatDate(row['last'] as String))),
        DataCell(StatusPill(label: row['status'] as String)),
      ],
    );
  }

  String _monthName(int month) {
    const names = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
    return names[month - 1];
  }
}

