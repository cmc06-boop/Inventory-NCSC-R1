import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../format.dart';
import '../logic/inventory_engine.dart';
import '../models/inventory_models.dart';
import '../state/inventory_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

class IssuancesPage extends StatefulWidget {
  const IssuancesPage({super.key, required this.controller});

  final InventoryController controller;

  @override
  State<IssuancesPage> createState() => _IssuancesPageState();
}

class _IssuancesPageState extends State<IssuancesPage> {
  String query = '';
  String status = 'All';
  String officeId = '';
  int page = 0;

  @override
  Widget build(BuildContext context) {
    final state = widget.controller.state!;
    final rows = state.requests.where((request) {
      if (officeId.isNotEmpty && request.officeId != officeId) return false;
      final office = InventoryEngine.officeName(state, request.officeId);
      final current = InventoryEngine.requestStatus(state, request);
      if (status != 'All' && current != status) return false;
      final names = request.lines.map((line) {
        final match = state.items.where((item) => item.id == line.itemId);
        return match.isEmpty ? '' : '${match.first.description} ${match.first.stockNo}';
      }).join(' ');
      final haystack = '${request.reference} $office ${request.date} $names'.toLowerCase();
      return haystack.contains(query.trim().toLowerCase());
    }).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    final pages = pageCount(rows.length);
    final safePage = page.clamp(0, pages - 1);

    return ListView(
      padding: pagePadding,
      children: [
        PageHeading(
          title: 'Issuances',
          subtitle: 'Record the RIS first. Stock is deducted only when supplies are actually released.',
          actions: [
            FilledButton.icon(onPressed: () => showRequestForm(context, widget.controller, null), icon: const Icon(Icons.add), label: const Text('Add RIS request')),
          ],
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SearchField(
              width: 360,
              hint: 'Search RIS, office, or supply item',
              onChanged: (value) => setState(() {
                query = value;
                page = 0;
              }),
            ),
            FilterMenu<String>(
              value: officeId,
              width: 150,
              items: [
                const DropdownMenuItem(value: '', child: Text('All offices')),
                for (final office in state.offices) DropdownMenuItem(value: office.id, child: Text(office.code)),
              ],
              onChanged: (value) => setState(() {
                officeId = value ?? '';
                page = 0;
              }),
            ),
            FilterMenu<String>(
              value: status,
              width: 180,
              items: const [
                DropdownMenuItem(value: 'All', child: Text('All statuses')),
                DropdownMenuItem(value: 'Pending', child: Text('Pending')),
                DropdownMenuItem(value: 'Partially issued', child: Text('Partially issued')),
                DropdownMenuItem(value: 'Completed', child: Text('Completed')),
              ],
              onChanged: (value) => setState(() {
                status = value ?? 'All';
                page = 0;
              }),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Panel(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
          child: rows.isEmpty
              ? const EmptyNote('No RIS requests match this view.')
              : dataTable(
                  context,
                  columns: const [
                    DataColumn(label: Text('RIS reference')),
                    DataColumn(label: Text('Request date')),
                    DataColumn(label: Text('Office')),
                    DataColumn(label: Text('Items')),
                    DataColumn(label: Text('Status')),
                  ],
                  rows: [
                    for (final request in slicePage(rows, safePage))
                      DataRow(
                        onSelectChanged: (_) => showRequestDetail(context, widget.controller, request.id),
                        cells: [
                          DataCell(Text(request.reference, style: const TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF1B4F8A)))),
                          DataCell(Text(formatDate(request.date))),
                          DataCell(Text(InventoryEngine.officeName(state, request.officeId))),
                          DataCell(Text('${request.lines.length}')),
                          DataCell(StatusPill(label: InventoryEngine.requestStatus(state, request))),
                        ],
                      ),
                  ],
                ),
        ),
        PageBar(page: safePage, pages: pages, onPage: (value) => setState(() => page = value)),
      ],
    );
  }
}

Future<void> showRequestDetail(BuildContext context, InventoryController controller, String id) {
  final state = controller.state!;
  final request = state.requests.firstWhere((row) => row.id == id);
  final lines = InventoryEngine.requestLines(state, id);
  final releases = state.issuances.where((row) => row.requestId == id).toList()
    ..sort((a, b) => b.date.compareTo(a.date) != 0 ? b.date.compareTo(a.date) : b.sequence.compareTo(a.sequence));
  final status = InventoryEngine.requestStatus(state, request);
  return showDialog<void>(
    context: context,
    builder: (dialogContext) => AppFormDialog(
      title: request.reference,
      subtitle: '${formatDate(request.date)} · ${InventoryEngine.officeName(state, request.officeId)}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StatusPill(label: status),
          const SizedBox(height: 12),
          dataTable(
            dialogContext,
            columns: const [
              DataColumn(label: Text('Supply item')),
              DataColumn(label: Text('Requested')),
              DataColumn(label: Text('Issued')),
              DataColumn(label: Text('Remaining')),
            ],
            rows: [
              for (final line in lines)
                DataRow(cells: [
                  DataCell(Text(line.item.description)),
                  DataCell(Text('${line.requested} ${line.item.unit}')),
                  DataCell(Text('${line.issued}')),
                  DataCell(Text('${line.remaining}')),
                ]),
            ],
          ),
          const SizedBox(height: 14),
          const Text('Releases', style: TextStyle(fontWeight: FontWeight.w800, color: ink)),
          if (releases.isEmpty)
            const EmptyNote('No supplies have been released against this RIS.')
          else
            for (final release in releases)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('${formatDate(release.date)} · release ${release.sequence}'),
                subtitle: Text('${release.receivedBy.isEmpty ? 'No recipient named' : release.receivedBy}${release.active ? '' : ' · voided'}'),
                trailing: release.active
                    ? Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          TextButton(
                            onPressed: () {
                              Navigator.pop(dialogContext);
                              showReleaseForm(context, controller, id, editing: release);
                            },
                            child: const Text('Correct'),
                          ),
                        ],
                      )
                    : const StatusPill(label: 'Voided'),
              ),
          const SizedBox(height: 12),
          Row(
            children: [
              OutlinedButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Close')),
              const Spacer(),
              if (request.active) ...[
                OutlinedButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                    showRequestForm(context, controller, id);
                  },
                  child: const Text('Edit request'),
                ),
                if (status != 'Completed') ...[
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: () {
                      Navigator.pop(dialogContext);
                      showReleaseForm(context, controller, id);
                    },
                    child: const Text('Issue supplies'),
                  ),
                ],
              ],
            ],
          ),
        ],
      ),
    ),
  );
}

Future<void> showRequestForm(BuildContext context, InventoryController controller, String? id) {
  return showDialog<void>(context: context, builder: (context) => _RequestForm(controller: controller, id: id));
}

class _RequestForm extends StatefulWidget {
  const _RequestForm({required this.controller, required this.id});

  final InventoryController controller;
  final String? id;

  @override
  State<_RequestForm> createState() => _RequestFormState();
}

class _RequestLine {
  _RequestLine({this.itemId = '', String qty = '1'}) : qty = TextEditingController(text: qty);
  final Key id = UniqueKey();
  String itemId;
  final TextEditingController qty;
  void dispose() => qty.dispose();
}

class _RequestFormState extends State<_RequestForm> {
  late final TextEditingController reference;
  late DateTime date;
  late String officeId;
  late final List<_RequestLine> lines;
  late final bool locked;
  RisRequest? existing;

  @override
  void initState() {
    super.initState();
    final state = widget.controller.state!;
    existing = widget.id == null ? null : state.requests.firstWhere((row) => row.id == widget.id);
    locked = existing != null && state.issuances.any((row) => row.requestId == existing!.id && row.active);
    reference = TextEditingController(text: existing?.reference ?? InventoryEngine.nextReference(state, 'issuance'));
    date = parseIsoDate(existing?.date ?? todayIso()) ?? DateTime.now();
    officeId = existing?.officeId ?? state.offices.firstWhere((row) => row.active, orElse: () => state.offices.first).id;
    lines = existing == null
        ? [_RequestLine()]
        : [for (final line in existing!.lines) _RequestLine(itemId: line.itemId, qty: '${line.qty}')];
  }

  @override
  void dispose() {
    reference.dispose();
    for (final line in lines) {
      line.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.controller.state!;
    final offices = state.offices.where((row) => row.active || row.id == officeId);
    return AppFormDialog(
      title: existing == null ? 'Add RIS request' : 'Edit RIS request',
      subtitle: 'Saving a request does not deduct stock.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(controller: reference, readOnly: locked, decoration: const InputDecoration(labelText: 'RIS reference number')),
          const SizedBox(height: 10),
          InkWell(
            onTap: locked
                ? null
                : () async {
                    final picked = await showDatePicker(context: context, initialDate: date, firstDate: DateTime(2020), lastDate: DateTime.now());
                    if (picked != null) setState(() => date = picked);
                  },
            child: InputDecorator(
              decoration: const InputDecoration(labelText: 'Request date', suffixIcon: Icon(Icons.calendar_today_outlined)),
              child: Text(formatDate(isoDate(date))),
            ),
          ),
          DropdownButtonFormField<String>(
            initialValue: officeId,
            decoration: const InputDecoration(labelText: 'Requesting office'),
            items: [for (final office in offices) DropdownMenuItem(value: office.id, child: Text(office.name))],
            onChanged: locked ? null : (value) => setState(() => officeId = value ?? officeId),
          ),
          const SizedBox(height: 14),
          const Text('Requested supplies', style: TextStyle(fontWeight: FontWeight.w800, color: ink)),
          const SizedBox(height: 8),
          for (var index = 0; index < lines.length; index++)
            Container(
              key: lines[index].id,
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: line),
              ),
              child: Theme(
                data: Theme.of(context).copyWith(
                  inputDecorationTheme: Theme.of(context).inputDecorationTheme.copyWith(fillColor: Colors.white),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 3,
                      child: DropdownButtonFormField<String>(
                        initialValue: lines[index].itemId.isEmpty ? null : lines[index].itemId,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'Supply item'),
                        items: [
                          for (final item in state.items)
                            DropdownMenuItem(value: item.id, child: Text('${item.description} (${item.stockNo})', overflow: TextOverflow.ellipsis)),
                        ],
                        onChanged: (value) => setState(() => lines[index].itemId = value ?? ''),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: lines[index].qty,
                        decoration: const InputDecoration(labelText: 'Requested'),
                        keyboardType: TextInputType.number,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Remove line',
                      onPressed: lines.length == 1
                          ? null
                          : () {
                              final removed = lines.removeAt(index);
                              setState(() {});
                              Future<void>.delayed(Duration.zero, removed.dispose);
                            },
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
            ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(onPressed: () => setState(() => lines.add(_RequestLine())), icon: const Icon(Icons.add), label: const Text('Add another item')),
          ),
          const Text('Use Issue Supplies after the office actually receives the items.', style: TextStyle(color: muted)),
          const SizedBox(height: 12),
          Row(
            children: [
              OutlinedButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
              const Spacer(),
              FilledButton(onPressed: _save, child: const Text('Save RIS request')),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _save() async {
    final request = RisRequest(
      id: existing?.id ?? InventoryEngine.uid('ris'),
      reference: reference.text.trim(),
      date: isoDate(date),
      officeId: officeId,
      createdAt: existing?.createdAt ?? DateTime.now().toUtc().toIso8601String(),
      active: true,
      legacy: false,
      lines: [
        for (final line in lines)
          if (line.itemId.isNotEmpty) ItemLine(itemId: line.itemId, qty: int.tryParse(line.qty.text.trim()) ?? 0),
      ],
    );
    final saved = await widget.controller.update(
      (state) => InventoryEngine.saveRequest(state, request, editingId: existing?.id),
      'RIS request saved. Stock is unchanged.',
    );
    if (saved && mounted) Navigator.pop(context);
  }
}

Future<void> showReleaseForm(BuildContext context, InventoryController controller, String requestId, {Issuance? editing}) {
  return showDialog<void>(context: context, builder: (context) => _ReleaseForm(controller: controller, requestId: requestId, editing: editing));
}

class _ReleaseForm extends StatefulWidget {
  const _ReleaseForm({required this.controller, required this.requestId, this.editing});

  final InventoryController controller;
  final String requestId;
  final Issuance? editing;

  @override
  State<_ReleaseForm> createState() => _ReleaseFormState();
}

class _ReleaseFormState extends State<_ReleaseForm> {
  late DateTime date;
  late final TextEditingController receivedBy;
  late final TextEditingController notes;
  late final List<_ReleaseRow> rows;

  @override
  void initState() {
    super.initState();
    final state = widget.controller.state!;
    final request = state.requests.firstWhere((row) => row.id == widget.requestId);
    final editing = widget.editing;
    final progress = InventoryEngine.requestLines(state, request.id);
    final stock = InventoryEngine.balances(state, asOf: todayIso());
    date = parseIsoDate(editing?.date ?? todayIso()) ?? DateTime.now();
    if (isoDate(date).compareTo(request.date) < 0) date = parseIsoDate(request.date)!;
    receivedBy = TextEditingController(text: editing?.receivedBy ?? '');
    notes = TextEditingController(text: editing?.notes ?? '');
    rows = [
      for (final line in progress)
        _ReleaseRow(
          item: line.item,
          remaining: line.remaining + _issuedOn(editing, line.item.id),
          onHand: stock[line.item.id]!.qty + _issuedOn(editing, line.item.id),
          qty: TextEditingController(text: '${_issuedOn(editing, line.item.id)}'),
        ),
    ];
  }

  @override
  void dispose() {
    receivedBy.dispose();
    notes.dispose();
    for (final row in rows) {
      row.qty.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final request = widget.controller.state!.requests.firstWhere((row) => row.id == widget.requestId);
    final correcting = widget.editing != null;
    return AppFormDialog(
      title: correcting ? 'Correct release' : 'Issue supplies',
      subtitle: '${request.reference} · release cannot exceed the request or the stock on hand.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: date,
                firstDate: parseIsoDate(request.date) ?? DateTime(2020),
                lastDate: DateTime.now(),
              );
              if (picked != null) setState(() => date = picked);
            },
            child: InputDecorator(
              decoration: const InputDecoration(labelText: 'Date issued', suffixIcon: Icon(Icons.calendar_today_outlined)),
              child: Text(formatDate(isoDate(date))),
            ),
          ),
          TextField(controller: receivedBy, decoration: const InputDecoration(labelText: 'Received by')),
          const SizedBox(height: 10),
          TextField(controller: notes, decoration: const InputDecoration(labelText: 'Notes'), maxLines: 2),
          const SizedBox(height: 12),
          for (final row in rows)
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: line),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(row.item.description, style: const TextStyle(fontWeight: FontWeight.w700, color: ink)),
                        const SizedBox(height: 2),
                        Text('Remaining ${row.remaining} · on hand ${row.onHand} ${row.item.unit}', style: const TextStyle(color: muted, fontSize: 12)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  SizedBox(
                    width: 110,
                    child: TextField(
                      controller: row.qty,
                      enabled: row.remaining > 0 && row.onHand > 0,
                      decoration: const InputDecoration(labelText: 'Release', fillColor: Colors.white),
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 8),
          Row(
            children: [
              OutlinedButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
              const Spacer(),
              FilledButton(onPressed: _save, child: Text(widget.editing == null ? 'Save release' : 'Save correction')),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _save() async {
    final request = widget.controller.state!.requests.firstWhere((row) => row.id == widget.requestId);
    final release = Issuance(
      id: InventoryEngine.uid('release'),
      requestId: request.id,
      reference: request.reference,
      officeId: request.officeId,
      date: isoDate(date),
      receivedBy: receivedBy.text.trim(),
      purpose: '',
      notes: notes.text.trim(),
      createdAt: DateTime.now().toUtc().toIso8601String(),
      sequence: 0,
      active: true,
      lines: [
        for (final row in rows)
          if ((int.tryParse(row.qty.text.trim()) ?? 0) > 0) ItemLine(itemId: row.item.id, qty: int.tryParse(row.qty.text.trim()) ?? 0),
      ],
    );
    final saved = await widget.controller.update(
      (state) => InventoryEngine.recordRelease(state, request.id, release, editingId: widget.editing?.id),
      widget.editing == null ? 'Supplies released.' : 'Release corrected.',
    );
    if (saved && mounted) Navigator.pop(context);
  }
}

int _issuedOn(Issuance? release, String itemId) {
  if (release == null) return 0;
  return release.lines.where((line) => line.itemId == itemId).fold(0, (sum, line) => sum + line.qty);
}

class _ReleaseRow {
  _ReleaseRow({required this.item, required this.remaining, required this.onHand, required this.qty});

  final SupplyItem item;
  final int remaining;
  final int onHand;
  final TextEditingController qty;
}
