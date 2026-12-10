import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../format.dart';
import '../logic/inventory_engine.dart';
import '../models/inventory_models.dart';
import '../state/inventory_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

class InventoryPage extends StatefulWidget {
  const InventoryPage({super.key, required this.controller});

  final InventoryController controller;

  @override
  State<InventoryPage> createState() => _InventoryPageState();
}

class _InventoryPageState extends State<InventoryPage> {
  String query = '';
  String article = '';
  String status = 'All';
  int page = 0;

  @override
  Widget build(BuildContext context) {
    final state = widget.controller.state!;
    final balances = InventoryEngine.balances(state, asOf: todayIso());
    final categories = state.items.map((item) => item.article).toSet().toList()..sort();
    final items = state.items.where((item) {
      final haystack = '${item.stockNo} ${item.article} ${item.description} ${item.unit}'.toLowerCase();
      if (!haystack.contains(query.trim().toLowerCase())) return false;
      if (article.isNotEmpty && item.article != article) return false;
      final level = InventoryEngine.stockStatus(item, balances[item.id]!);
      if (status == 'Needs attention') return balances[item.id]!.qty <= item.reorder;
      if (status != 'All' && level != status) return false;
      return true;
    }).toList();
    final pages = pageCount(items.length);
    final safePage = page.clamp(0, pages - 1);

    return ListView(
      padding: pagePadding,
      children: [
        PageHeading(
          title: 'Inventory',
          subtitle: 'Register each type of supply once. Stock changes only through purchases and issuances.',
          actions: [
            FilledButton.icon(onPressed: () => _editItem(context, null), icon: const Icon(Icons.add), label: const Text('Add supply item')),
          ],
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SearchField(
              width: 340,
              hint: 'Search supplies or stock number',
              onChanged: (value) => setState(() {
                query = value;
                page = 0;
              }),
            ),
            FilterMenu<String>(
              value: article,
              width: 180,
              items: [
                const DropdownMenuItem(value: '', child: Text('All categories')),
                for (final name in categories) DropdownMenuItem(value: name, child: Text(name)),
              ],
              onChanged: (value) => setState(() {
                article = value ?? '';
                page = 0;
              }),
            ),
            FilterMenu<String>(
              value: status,
              width: 190,
              items: const [
                DropdownMenuItem(value: 'All', child: Text('All stock levels')),
                DropdownMenuItem(value: 'In stock', child: Text('In stock')),
                DropdownMenuItem(value: 'Low stock', child: Text('Low stock')),
                DropdownMenuItem(value: 'Out of stock', child: Text('Out of stock')),
                DropdownMenuItem(value: 'Needs attention', child: Text('Needs attention')),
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
          child: items.isEmpty
              ? const EmptyNote('No supply items match this search.')
              : dataTable(
                  context,
                  columns: const [
                    DataColumn(label: Text('Stock no.')),
                    DataColumn(label: Text('Category')),
                    DataColumn(label: Text('Description')),
                    DataColumn(label: Text('Balance'), numeric: true),
                    DataColumn(label: Text('Unit cost'), numeric: true),
                    DataColumn(label: Text('Status')),
                  ],
                  rows: [
                    for (final item in slicePage(items, safePage))
                      DataRow(
                        onSelectChanged: (_) => _showItem(context, item.id),
                        cells: [
                          DataCell(Text(item.stockNo, style: const TextStyle(fontWeight: FontWeight.w700))),
                          DataCell(Text(item.article)),
                          DataCell(Text(item.description)),
                          DataCell(Text('${balances[item.id]!.qty} ${item.unit}')),
                          DataCell(Text(money(balances[item.id]!.cost))),
                          DataCell(StatusPill(label: InventoryEngine.stockStatus(item, balances[item.id]!))),
                        ],
                      ),
                  ],
                ),
        ),
        PageBar(page: safePage, pages: pages, onPage: (value) => setState(() => page = value)),
      ],
    );
  }

  Future<void> _editItem(BuildContext context, String? id) => showItemForm(context, widget.controller, id);

  Future<void> _showItem(BuildContext context, String id) => showItemDetail(context, widget.controller, id);
}

Future<void> showItemDetail(BuildContext context, InventoryController controller, String id) {
  final state = controller.state!;
  final item = state.items.firstWhere((row) => row.id == id);
  final balance = InventoryEngine.balances(state, asOf: todayIso())[id]!;
  final history = InventoryEngine.movements(state).where((row) => row.itemId == id).toList().reversed.toList();
  return showDialog<void>(
    context: context,
    builder: (dialogContext) => AppFormDialog(
      title: item.description,
      subtitle: '${item.stockNo} · ${item.article} · ${balance.qty} ${item.unit} on hand',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              StatusPill(label: InventoryEngine.stockStatus(item, balance)),
              Text('Re-order at ${item.reorder} ${item.unit}'),
              Text('Average cost ${money(balance.cost)}'),
            ],
          ),
          const SizedBox(height: 16),
          const Text('Stock movement', style: TextStyle(fontWeight: FontWeight.w800, color: ink)),
          const SizedBox(height: 8),
          if (history.isEmpty)
            const EmptyNote('No purchases or issuances yet.')
          else
            dataTable(
              context,
              columns: const [
                DataColumn(label: Text('Date')),
                DataColumn(label: Text('Reference')),
                DataColumn(label: Text('In')),
                DataColumn(label: Text('Out')),
              ],
              rows: [
                for (final row in history)
                  DataRow(cells: [
                    DataCell(Text(formatDate(row.date))),
                    DataCell(Text(row.reference)),
                    DataCell(Text(row.kind == 'purchase' ? '${row.qty}' : '')),
                    DataCell(Text(row.kind == 'issuance' ? '${row.qty}' : '')),
                  ]),
              ],
            ),
          const SizedBox(height: 16),
          Row(
            children: [
              OutlinedButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Close')),
              const Spacer(),
              TextButton(
                onPressed: () async {
                  final ok = await confirmAction(dialogContext, title: 'Remove supply item', message: 'This only works when the item has no purchases, requests, or issuances.', confirm: 'Remove');
                  if (!ok || !dialogContext.mounted) return;
                  final removed = await controller.update((state) => InventoryEngine.deleteItem(state, id), 'Supply item removed.');
                  if (removed && dialogContext.mounted) Navigator.pop(dialogContext);
                },
                child: const Text('Remove'),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: () {
                  Navigator.pop(dialogContext);
                  showItemForm(context, controller, id);
                },
                child: const Text('Edit item'),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

Future<void> showItemForm(BuildContext context, InventoryController controller, String? id) {
  final state = controller.state!;
  final existing = id == null ? null : state.items.firstWhere((row) => row.id == id);
  final locked = id != null && InventoryEngine.movements(state).any((row) => row.itemId == id);
  final stockNo = TextEditingController(text: existing?.stockNo ?? '');
  final article = TextEditingController(text: existing?.article ?? '');
  final description = TextEditingController(text: existing?.description ?? '');
  final unit = TextEditingController(text: existing?.unit ?? 'pc');
  final reorder = TextEditingController(text: '${existing?.reorder ?? 10}');

  return showDialog<void>(
    context: context,
    builder: (context) => AppFormDialog(
      title: existing == null ? 'Add supply item' : 'Edit supply item',
      subtitle: 'Register each type of supply once.',
      width: 640,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(controller: stockNo, decoration: const InputDecoration(labelText: 'Stock number')),
          const SizedBox(height: 10),
          TextField(controller: article, decoration: const InputDecoration(labelText: 'Category', hintText: 'e.g. PAPER')),
          const SizedBox(height: 10),
          TextField(controller: description, decoration: const InputDecoration(labelText: 'Supply item name / description'), maxLines: 2),
          const SizedBox(height: 10),
          TextField(controller: unit, enabled: !locked, decoration: InputDecoration(labelText: 'Unit', helperText: locked ? 'Unit is locked because this item already has stock movement.' : 'e.g. pc, ream, roll')),
          const SizedBox(height: 10),
          TextField(
            controller: reorder,
            decoration: const InputDecoration(labelText: 'Re-order point'),
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          ),
          if (existing == null) const Padding(padding: EdgeInsets.only(top: 10), child: Text('This registers the supply with a zero balance. Add received stock through Purchases.', style: TextStyle(color: muted))),
          const SizedBox(height: 16),
          Row(
            children: [
              OutlinedButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
              const Spacer(),
              FilledButton(
                onPressed: () async {
                  final item = SupplyItem(
                    id: existing?.id ?? InventoryEngine.uid('item'),
                    stockNo: stockNo.text.trim(),
                    article: article.text.trim().toUpperCase(),
                    description: description.text.trim(),
                    unit: locked ? existing!.unit : unit.text.trim(),
                    reorder: int.tryParse(reorder.text.trim()) ?? -1,
                    openingQty: existing?.openingQty ?? 0,
                    openingCost: existing?.openingCost ?? 0,
                    openingDate: existing?.openingDate ?? todayIso(),
                  );
                  final saved = await controller.update(
                    (state) => InventoryEngine.saveItem(state, item, editingId: existing?.id),
                    existing == null ? 'Supply item saved. Add received stock through Purchases.' : 'Item updated.',
                  );
                  if (saved && context.mounted) Navigator.pop(context);
                },
                child: Text(existing == null ? 'Save item' : 'Save changes'),
              ),
            ],
          ),
        ],
      ),
    ),
  ).whenComplete(() {
    stockNo.dispose();
    article.dispose();
    description.dispose();
    unit.dispose();
    reorder.dispose();
  });
}
