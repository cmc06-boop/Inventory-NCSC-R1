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
  bool gridView = true;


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

    return PageLayout(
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
              }),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(child: Text('${items.length} supply items', style: const TextStyle(fontWeight: FontWeight.w700, color: navy))),
            IconButton(
              tooltip: 'Grid view',
              onPressed: () => setState(() => gridView = true),
              style: IconButton.styleFrom(backgroundColor: gridView ? navy : Colors.white, foregroundColor: gridView ? Colors.white : navy),
              icon: const Icon(Icons.grid_view_rounded),
            ),
            const SizedBox(width: 6),
            IconButton(
              tooltip: 'List view',
              onPressed: () => setState(() => gridView = false),
              style: IconButton.styleFrom(backgroundColor: gridView ? Colors.white : navy, foregroundColor: gridView ? navy : Colors.white),
              icon: const Icon(Icons.view_list_outlined),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (items.isEmpty)
          const Panel(child: EmptyNote('No supply items match this search.'))
        else if (gridView)
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = (constraints.maxWidth / 200).floor().clamp(1, 6).toInt();
              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: items.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  mainAxisExtent: 252,
                ),
                itemBuilder: (context, index) {
                  final item = items[index];
                  final balance = balances[item.id]!;
                  return _InventoryCard(
                    item: item,
                    quantity: balance.qty,
                    unitCost: balance.latestPurchaseCost,
                    stockStatus: InventoryEngine.stockStatus(item, balance),
                    onTap: () => _showItem(context, item.id),
                  );
                },
              );
            },
          )
        else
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
                      DataColumn(label: Text('Latest unit cost'), numeric: true),
                      DataColumn(label: Text('Status')),
                    ],
                    rows: [
                      for (final item in items)
                        DataRow(
                          onSelectChanged: (_) => _showItem(context, item.id),
                          cells: [
                            DataCell(Text(item.stockNo, style: const TextStyle(fontWeight: FontWeight.w700))),
                            DataCell(Text(item.article)),
                            DataCell(Text(item.description)),
                            DataCell(Text('${balances[item.id]!.qty} ${item.unit}')),
                            DataCell(Text(money(balances[item.id]!.latestPurchaseCost))),
                            DataCell(StatusPill(label: InventoryEngine.stockStatus(item, balances[item.id]!))),
                          ],
                        ),
                    ],
                  ),
          ),
      ],
    );
  }

  Future<void> _editItem(BuildContext context, String? id) => showItemForm(context, widget.controller, id);

  Future<void> _showItem(BuildContext context, String id) => showItemDetail(context, widget.controller, id);
}

/// Representative photos are optional, bundled assets; the stock number,
/// balances, and prices always come from the inventory database.
class _InventoryCard extends StatelessWidget {
  const _InventoryCard({
    required this.item, required this.quantity, required this.unitCost,
    required this.stockStatus, required this.onTap,
  });

  final SupplyItem item;
  final int quantity;
  final double unitCost;
  final String stockStatus;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        hoverColor: const Color(0x12669BBC),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Center(child: _SupplyPhoto(item: item)),
              ),
              const SizedBox(height: 8),
              Tooltip(
                message: item.description,
                child: Text(item.description,
                  maxLines: 2, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: ink, fontSize: 14, fontWeight: FontWeight.w700, height: 1.2),
                ),
              ),
              const SizedBox(height: 4),
              Text('Stock no. ${item.stockNo}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: muted, fontSize: 12)),
              const SizedBox(height: 8),
              Text(money(unitCost), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: ink, fontSize: 16, fontWeight: FontWeight.w800)),
              const SizedBox(height: 5),
              Text('$quantity ${item.unit} on hand', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: muted, fontSize: 12)),
              const SizedBox(height: 6),
              Align(alignment: Alignment.centerLeft, child: StatusPill(label: stockStatus)),
            ],
          ),
        ),
      ),
    );
  }
}

class _SupplyPhoto extends StatelessWidget {
  const _SupplyPhoto({required this.item});
  final SupplyItem item;

  // Match descriptions before stock numbers: the reference workbook has
  // reused stock codes, so a code alone is not a safe image identifier.
  String? get _photoKey {
    final name = item.description.toLowerCase();
    if (name.contains('ncsc') || name.contains('osca')) return null;
    if (name.contains('binder clip')) return 'binder_clip';
    if (name.contains('paper clip')) return 'paperclips';
    if (name.contains('aaa') && name.contains('batter')) return 'aaa';
    if (name.contains('spiral') || name.contains('notebook') || name.contains('steno')) return 'notebook';
    if (name.contains('sticky') || name.contains('stick on')) return 'sticky_notes';
    if (name.contains('envelope') && !name.contains('plastic')) return 'envelope';
    if (name.contains('glue stick') || name.contains('gluestick')) return 'glue_stick';
    if (name.contains('highlighter') || name.contains('highligther')) return 'highlighter';
    if (name.contains('tape dispenser')) return 'tape_dispenser';
    if (name.contains('pencil')) return 'pencil';
    if (name.contains('mug')) return 'mug';
    if ((name.contains('ballpen') || name.contains('ballpoint') || name.contains('ball pen')) && (name.contains('blu') || item.stockNo.toUpperCase() == 'P-025A')) return 'blue_ballpen';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final key = _photoKey;
    final fallback = Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.inventory_2_outlined, size: 38, color: tide),
        const SizedBox(height: 5),
        const Text('No photo', style: TextStyle(color: muted, fontSize: 11)),
      ],
    );
    if (key == null) return fallback;
    return Tooltip(
      message: 'Representative reference photo (not a verified office item photo)',
      child: Image.asset(
        'assets/inventory_photos/$key.jpg',
        width: double.infinity,
        height: double.infinity,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.medium,
        errorBuilder: (_, __, ___) => fallback,
      ),
    );
  }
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
              Text('Latest purchase cost ${money(balance.latestPurchaseCost)}'),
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
  final reorder = TextEditingController(text: '${InventoryEngine.reorderPoint}');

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
            readOnly: true,
            decoration: const InputDecoration(labelText: 'Re-order point', helperText: 'Fixed at 10 for all supplies.'),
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
                    reorder: InventoryEngine.reorderPoint,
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
