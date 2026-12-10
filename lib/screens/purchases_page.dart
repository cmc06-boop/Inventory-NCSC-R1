import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../format.dart';
import '../logic/inventory_engine.dart';
import '../models/inventory_models.dart';
import '../state/inventory_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

class PurchasesPage extends StatefulWidget {
  const PurchasesPage({super.key, required this.controller});

  final InventoryController controller;

  @override
  State<PurchasesPage> createState() => _PurchasesPageState();
}

class _PurchasesPageState extends State<PurchasesPage> {
  String query = '';
  String supplier = '';
  int page = 0;

  @override
  Widget build(BuildContext context) {
    final state = widget.controller.state!;
    final suppliers = state.purchases.map((row) => row.supplier.trim()).where((name) => name.isNotEmpty).toSet().toList()..sort();
    final supplierFilter = suppliers.contains(supplier) ? supplier : '';
    final rows = state.purchases.where((row) {
      if (supplierFilter.isNotEmpty && row.supplier.trim() != supplierFilter) return false;
      final names = row.lines.map((line) {
        final match = state.items.where((item) => item.id == line.itemId);
        return match.isEmpty ? '' : match.first.description;
      }).join(' ');
      final haystack = '${row.reference} ${row.supplier} ${row.invoice} ${row.date} $names'.toLowerCase();
      return haystack.contains(query.trim().toLowerCase());
    }).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    final pages = pageCount(rows.length);
    final safePage = page.clamp(0, pages - 1);

    return ListView(
      padding: pagePadding,
      children: [
        PageHeading(
          title: 'Purchases',
          subtitle: 'Record supplies received. Unit cost updates the weighted average.',
          actions: [
            FilledButton.icon(onPressed: () => showPurchaseForm(context, widget.controller, null), icon: const Icon(Icons.add), label: const Text('Record purchase')),
          ],
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SearchField(
              width: 380,
              hint: 'Search purchase, supplier, or supply item',
              onChanged: (value) => setState(() {
                query = value;
                page = 0;
              }),
            ),
            FilterMenu<String>(
              value: supplierFilter,
              width: 280,
              items: [
                const DropdownMenuItem(value: '', child: Text('All suppliers')),
                for (final name in suppliers) DropdownMenuItem(value: name, child: Text(name, overflow: TextOverflow.ellipsis)),
              ],
              onChanged: (value) => setState(() {
                supplier = value ?? '';
                page = 0;
              }),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Panel(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
          child: rows.isEmpty
              ? const EmptyNote('No purchases match this view.')
              : dataTable(
                  context,
                  columns: const [
                    DataColumn(label: Text('Reference')),
                    DataColumn(label: Text('Date received')),
                    DataColumn(label: Text('Supplier')),
                    DataColumn(label: Text('Items')),
                    DataColumn(label: Text('Amount'), numeric: true),
                  ],
                  rows: [
                    for (final row in slicePage(rows, safePage))
                      DataRow(
                        onSelectChanged: (_) => showPurchaseDetail(context, widget.controller, row.id),
                        cells: [
                          DataCell(Text(row.reference, style: const TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF1B4F8A)))),
                          DataCell(Text(formatDate(row.date))),
                          DataCell(Text(row.supplier)),
                          DataCell(Text('${row.lines.length}')),
                          DataCell(Text(money(row.lines.fold<double>(0, (sum, line) => sum + line.qty * (line.unitCost ?? 0))))),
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

Future<void> showPurchaseDetail(BuildContext context, InventoryController controller, String id) {
  final purchase = controller.state!.purchases.firstWhere((row) => row.id == id);
  final items = controller.state!.items;
  return showDialog<void>(
    context: context,
    builder: (dialogContext) => AppFormDialog(
      title: purchase.reference,
      subtitle: '${formatDate(purchase.date)} · ${purchase.supplier}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!purchase.active) ...[
            const StatusPill(label: 'Voided'),
            const SizedBox(height: 8),
          ],
          Text('Invoice: ${purchase.invoice.isEmpty ? '—' : purchase.invoice}'),
          if (purchase.notes.isNotEmpty) Text(purchase.notes, style: const TextStyle(color: muted)),
          const SizedBox(height: 12),
          dataTable(
            context,
            columns: const [
              DataColumn(label: Text('Supply item')),
              DataColumn(label: Text('Qty')),
              DataColumn(label: Text('Unit cost')),
              DataColumn(label: Text('Amount')),
            ],
            rows: [
              for (final line in purchase.lines)
                DataRow(cells: [
                  DataCell(Text(items.firstWhere((item) => item.id == line.itemId).description)),
                  DataCell(Text('${line.qty}')),
                  DataCell(Text(money(line.unitCost ?? 0))),
                  DataCell(Text(money(line.qty * (line.unitCost ?? 0)))),
                ]),
            ],
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: Text('Total ${money(purchase.lines.fold<double>(0, (sum, line) => sum + line.qty * (line.unitCost ?? 0)))}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: ink)),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              OutlinedButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Close')),
              const Spacer(),
              if (purchase.active)
                FilledButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                    showPurchaseForm(context, controller, id);
                  },
                  child: const Text('Edit'),
                ),
            ],
          ),
        ],
      ),
    ),
  );
}

Future<void> showPurchaseForm(BuildContext context, InventoryController controller, String? id) {
  return showDialog<void>(
    context: context,
    builder: (context) => _PurchaseForm(controller: controller, id: id),
  );
}

class _DraftLine {
  _DraftLine({this.itemId = '', String qty = '1', String cost = ''})
      : qty = TextEditingController(text: qty),
        cost = TextEditingController(text: cost);

  final Key id = UniqueKey();
  String itemId;
  final TextEditingController qty;
  final TextEditingController cost;

  void dispose() {
    qty.dispose();
    cost.dispose();
  }
}

class _PurchaseForm extends StatefulWidget {
  const _PurchaseForm({required this.controller, required this.id});

  final InventoryController controller;
  final String? id;

  @override
  State<_PurchaseForm> createState() => _PurchaseFormState();
}

class _PurchaseFormState extends State<_PurchaseForm> {
  late final TextEditingController reference;
  late final TextEditingController supplier;
  late final TextEditingController invoice;
  late final TextEditingController notes;
  late DateTime date;
  late final List<_DraftLine> lines;
  Purchase? existing;

  @override
  void initState() {
    super.initState();
    final state = widget.controller.state!;
    existing = widget.id == null ? null : state.purchases.firstWhere((row) => row.id == widget.id);
    reference = TextEditingController(text: existing?.reference ?? InventoryEngine.nextReference(state, 'purchase'));
    supplier = TextEditingController(text: existing?.supplier ?? '');
    invoice = TextEditingController(text: existing?.invoice ?? '');
    notes = TextEditingController(text: existing?.notes ?? '');
    date = parseIsoDate(existing?.date ?? todayIso()) ?? DateTime.now();
    lines = existing == null
        ? [_DraftLine()]
        : [
            for (final line in existing!.lines)
              _DraftLine(itemId: line.itemId, qty: '${line.qty}', cost: '${line.unitCost ?? ''}'),
          ];
  }

  @override
  void dispose() {
    reference.dispose();
    supplier.dispose();
    invoice.dispose();
    notes.dispose();
    for (final line in lines) {
      line.dispose();
    }
    super.dispose();
  }

  double get total => lines.fold<double>(0, (sum, line) {
        final qty = int.tryParse(line.qty.text) ?? 0;
        final cost = double.tryParse(line.cost.text) ?? 0;
        return sum + qty * cost;
      });

  @override
  Widget build(BuildContext context) {
    final items = widget.controller.state!.items;
    return AppFormDialog(
      title: existing == null ? 'Record purchase' : 'Edit purchase',
      subtitle: 'Supplies received are added to stock at the unit cost you enter.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(controller: reference, readOnly: true, decoration: const InputDecoration(labelText: 'Reference number')),
          const SizedBox(height: 10),
          InkWell(
            onTap: () async {
              final picked = await showDatePicker(context: context, initialDate: date, firstDate: DateTime(2020), lastDate: DateTime.now());
              if (picked != null) setState(() => date = picked);
            },
            child: InputDecorator(
              decoration: const InputDecoration(labelText: 'Date received', suffixIcon: Icon(Icons.calendar_today_outlined)),
              child: Text(formatDate(isoDate(date))),
            ),
          ),
          TextField(controller: supplier, decoration: const InputDecoration(labelText: 'Supplier name')),
          const SizedBox(height: 10),
          TextField(controller: invoice, decoration: const InputDecoration(labelText: 'Invoice / delivery reference')),
          const SizedBox(height: 10),
          TextField(controller: notes, decoration: const InputDecoration(labelText: 'Notes'), maxLines: 2),
          const SizedBox(height: 14),
          const Text('Supplies received', style: TextStyle(fontWeight: FontWeight.w800, color: ink)),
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
                child: Column(
                  children: [
                    DropdownButtonFormField<String>(
                      initialValue: lines[index].itemId.isEmpty ? null : lines[index].itemId,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Supply item'),
                      items: [
                        for (final item in items)
                          DropdownMenuItem(value: item.id, child: Text('${item.description} (${item.stockNo})', overflow: TextOverflow.ellipsis)),
                      ],
                      onChanged: (value) => setState(() => lines[index].itemId = value ?? ''),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: lines[index].qty,
                            decoration: const InputDecoration(labelText: 'Qty'),
                            keyboardType: TextInputType.number,
                            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                            onChanged: (_) => setState(() {}),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: lines[index].cost,
                            decoration: const InputDecoration(labelText: 'Unit cost'),
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            onChanged: (_) => setState(() {}),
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
                  ],
                ),
              ),
            ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => setState(() => lines.add(_DraftLine())),
              icon: const Icon(Icons.add),
              label: const Text('Add another item'),
            ),
          ),
          Align(alignment: Alignment.centerRight, child: Text('Total ${money(total)}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16))),
          const SizedBox(height: 12),
          Row(
            children: [
              OutlinedButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
              const Spacer(),
              FilledButton(onPressed: _save, child: const Text('Save purchase')),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _save() async {
    final purchase = Purchase(
      id: existing?.id ?? InventoryEngine.uid('purchase'),
      reference: reference.text.trim(),
      date: isoDate(date),
      supplier: supplier.text.trim(),
      invoice: invoice.text.trim(),
      notes: notes.text.trim(),
      createdAt: existing?.createdAt ?? DateTime.now().toUtc().toIso8601String(),
      active: true,
      sequence: existing?.sequence ?? 0,
      lines: [
        for (final line in lines)
          if (line.itemId.isNotEmpty)
            ItemLine(itemId: line.itemId, qty: int.tryParse(line.qty.text.trim()) ?? 0, unitCost: double.tryParse(line.cost.text.trim())),
      ],
    );
    final saved = await widget.controller.update(
      (state) => InventoryEngine.savePurchase(state, purchase, editingId: existing?.id),
      existing == null ? 'Purchase recorded.' : 'Purchase updated.',
    );
    if (saved && mounted) Navigator.pop(context);
  }
}
