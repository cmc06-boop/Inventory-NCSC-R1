import 'package:material_ui/material_ui.dart';

import '../format.dart';
import '../logic/inventory_engine.dart';
import '../state/inventory_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'issuances_page.dart';
import 'purchases_page.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key, required this.controller});

  final InventoryController controller;

  @override
  Widget build(BuildContext context) {
    final state = controller.state!;
    final balances = InventoryEngine.balances(state, asOf: todayIso());
    final low = state.items.where((item) => balances[item.id]!.qty <= item.reorder).toList()
      ..sort((a, b) => balances[a.id]!.qty.compareTo(balances[b.id]!.qty));
    final lowStock = low.where((item) => InventoryEngine.stockStatus(item, balances[item.id]!) == 'Low stock').length;
    final outOfStock = state.items.where((item) => balances[item.id]!.qty == 0).length;
    final pending = state.requests.where((request) {
      final status = InventoryEngine.requestStatus(state, request);
      return status == 'Pending' || status == 'Partially issued';
    }).toList()..sort((a, b) => b.date.compareTo(a.date));
    final pendingCount = pending.where((request) => InventoryEngine.requestStatus(state, request) == 'Pending').length;
    final partialCount = pending.length - pendingCount;
    final value = balances.values.fold<double>(0, (sum, row) => sum + row.value);
    final recent = [
      ...state.purchases.where((row) => row.active).map((row) => _Recent(row.id, row.reference, row.date, row.createdAt, 'Purchase', row.supplier, true)),
      ...state.issuances.where((row) => row.active).map((row) => _Recent(row.id, row.reference, row.date, row.createdAt, 'Issuance', InventoryEngine.officeName(state, row.officeId), false)),
    ]..sort((a, b) => b.date.compareTo(a.date) != 0 ? b.date.compareTo(a.date) : b.createdAt.compareTo(a.createdAt));

    return PageLayout(
      children: [
        const PageHeading(title: 'Dashboard', subtitle: 'Your recorded stock at a glance.'),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 880 ? 4 : (constraints.maxWidth >= 440 ? 2 : 1);
            final width = (constraints.maxWidth - 14 * (columns - 1)) / columns;
            return Wrap(
              spacing: 14,
              runSpacing: 14,
              children: [
                SizedBox(width: width, child: _Stat(label: 'Supply items', value: '${state.items.length}', foot: 'Registered supply types', icon: Icons.inventory_2_outlined)),
                SizedBox(width: width, child: _Stat(label: 'Stock value', value: money(value), foot: 'Current inventory value', icon: Icons.payments_outlined)),
                SizedBox(width: width, child: _Stat(label: 'Low stock', value: '$lowStock', foot: 'At or below re-order point', icon: Icons.warning_amber_rounded, tint: lowStock > 0 ? const Color(0xFFB54708) : navy)),
                SizedBox(width: width, child: _Stat(label: 'Out of stock', value: '$outOfStock', foot: 'No remaining stock', icon: Icons.inventory_2_outlined, tint: outOfStock > 0 ? signal : navy)),
              ],
            );
          },
        ),
        const SizedBox(height: 16),
        _StockMovementChart(controller: controller),
        const SizedBox(height: 16),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(child: Text('Pending RIS Requests', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: ink))),
                  TextButton(onPressed: () => controller.go(AppPage.issuances), child: const Text('View all')),
                ],
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                children: [
                  Text('Pending: $pendingCount', style: const TextStyle(fontWeight: FontWeight.w700, color: muted)),
                  Text('Partially issued: $partialCount', style: const TextStyle(fontWeight: FontWeight.w700, color: Color(0xFFB54708))),
                ],
              ),
              const SizedBox(height: 12),
              if (pending.isEmpty)
                const EmptyNote('No pending or partially issued RIS requests.')
              else
                dataTable(
                  context,
                  columns: const [
                    DataColumn(label: Text('RIS Reference')),
                    DataColumn(label: Text('Date')),
                    DataColumn(label: Text('Office')),
                    DataColumn(label: Text('Status')),
                  ],
                  rows: [
                    for (final request in pending.take(5))
                      DataRow(
                        onSelectChanged: (_) => showRequestDetail(context, controller, request.id),
                        cells: [
                          DataCell(Text(request.reference, style: const TextStyle(color: tide, fontWeight: FontWeight.w700))),
                          DataCell(Text(formatDate(request.date))),
                          DataCell(Text(InventoryEngine.officeName(state, request.officeId))),
                          DataCell(StatusPill(label: InventoryEngine.requestStatus(state, request))),
                        ],
                      ),
                  ],
                ),
              if (pending.length > 5)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text('Showing latest 5 of ${pending.length} open requests.', style: const TextStyle(color: muted, fontSize: 12)),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Panel(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(10, 8, 10, 4),
                child: Row(
                  children: [
                    Text('Recent transactions', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: ink)),
                    Spacer(),
                    Text('Latest 5 records', style: TextStyle(color: muted)),
                  ],
                ),
              ),
              dataTable(
                context,
                columns: const [
                  DataColumn(label: Text('Reference')),
                  DataColumn(label: Text('Date')),
                  DataColumn(label: Text('Type')),
                  DataColumn(label: Text('Supplier / Office')),
                ],
                rows: [
                  for (final row in recent.take(5))
                    DataRow(
                      onSelectChanged: (_) {
                        if (row.purchase) {
                          showPurchaseDetail(context, controller, row.id);
                        } else {
                          final release = state.issuances.firstWhere((item) => item.id == row.id);
                          showRequestDetail(context, controller, release.requestId);
                        }
                      },
                      cells: [
                        DataCell(Text(row.reference, style: const TextStyle(color: tide, fontWeight: FontWeight.w700))),
                        DataCell(Text(formatDate(row.date))),
                        DataCell(Text(row.kind)),
                        DataCell(Text(row.party)),
                      ],
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Panel(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(10, 8, 10, 4),
                child: Text('Stock needing attention', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: ink)),
              ),
              if (low.isEmpty)
                const EmptyNote('All recorded supplies are above their re-order point.')
              else
                dataTable(
                  context,
                  columns: const [
                    DataColumn(label: Text('Supply item')),
                    DataColumn(label: Text('Balance')),
                    DataColumn(label: Text('Re-order point')),
                    DataColumn(label: Text('Stock level')),
                  ],
                  rows: [
                    for (final item in low)
                      DataRow(
                        onSelectChanged: (_) => controller.go(AppPage.inventory),
                        cells: [
                          DataCell(Text('${item.description}  ${item.stockNo}')),
                          DataCell(Text('${balances[item.id]!.qty} ${item.unit}')),
                          DataCell(Text('${item.reorder}')),
                          DataCell(StatusPill(label: InventoryEngine.stockStatus(item, balances[item.id]!))),
                        ],
                      ),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Recent {
  _Recent(this.id, this.reference, this.date, this.createdAt, this.kind, this.party, this.purchase);
  final String id;
  final String reference;
  final String date;
  final String createdAt;
  final String kind;
  final String party;
  final bool purchase;
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, required this.foot, required this.icon, this.tint = navy});

  final String label;
  final String value;
  final String foot;
  final IconData icon;
  final Color tint;

  @override
  Widget build(BuildContext context) {
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(label, style: const TextStyle(color: muted, fontWeight: FontWeight.w600), maxLines: 1, overflow: TextOverflow.ellipsis)),
              const SizedBox(width: 6),
              CircleAvatar(radius: 16, backgroundColor: tint.withValues(alpha: 0.1), child: Icon(icon, size: 16, color: tint)),
            ],
          ),
          const SizedBox(height: 10),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value, style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: tint)),
          ),
          const SizedBox(height: 4),
          Text(foot, style: const TextStyle(color: muted, fontSize: 12.5), maxLines: 1, overflow: TextOverflow.ellipsis),
        ],
      ),
    );
  }
}

class _StockMovementChart extends StatefulWidget {
  const _StockMovementChart({required this.controller});

  final InventoryController controller;

  @override
  State<_StockMovementChart> createState() => _StockMovementChartState();
}

class _StockMovementChartState extends State<_StockMovementChart> {
  int year = DateTime.now().year;
  static const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  static const plotHeight = 156.0;

  @override
  Widget build(BuildContext context) {
    final state = widget.controller.state!;
    final currentYear = DateTime.now().year;
    final years = <int>{currentYear};
    final purchases = List<int>.filled(12, 0);
    final issuances = List<int>.filled(12, 0);
    for (final record in state.purchases.where((row) => row.active)) {
      final date = parseIsoDate(record.date);
      if (date == null) continue;
      years.add(date.year);
    }
    for (final record in state.issuances.where((row) => row.active)) {
      final date = parseIsoDate(record.date);
      if (date == null) continue;
      years.add(date.year);
    }
    final selected = years.contains(year) ? year : currentYear;
    for (final record in state.purchases.where((row) => row.active)) {
      final date = parseIsoDate(record.date);
      if (date != null && date.year == selected) purchases[date.month - 1]++;
    }
    for (final record in state.issuances.where((row) => row.active)) {
      final date = parseIsoDate(record.date);
      if (date != null && date.year == selected) issuances[date.month - 1]++;
    }
    final peak = [...purchases, ...issuances].fold<int>(0, (a, b) => a > b ? a : b);
    final step = peak == 0 ? 1 : (peak / 4).ceil();
    final maxValue = step * 4;
    final sortedYears = years.toList()..sort((a, b) => b.compareTo(a));

    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(child: Text('Stock Movement', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: ink))),
              FilterMenu<int>(
                value: selected,
                width: 116,
                items: [for (final option in sortedYears) DropdownMenuItem(value: option, child: Text('$option'))],
                onChanged: (value) => setState(() => year = value ?? currentYear),
              ),
            ],
          ),
          const Text('Monthly number of purchase records and actual releases', style: TextStyle(color: muted, fontSize: 12.5)),
          const SizedBox(height: 12),
          Wrap(
            spacing: 20,
            runSpacing: 8,
            children: [
              _legend(navy, 'Purchases'),
              _legend(tide, 'Issuances'),
            ],
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              final chartWidth = constraints.maxWidth < 660 ? 660.0 : constraints.maxWidth;
              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SizedBox(
                  width: chartWidth,
                  height: plotHeight + 28,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 36,
                        height: plotHeight + 12,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (var tick = 4; tick >= 0; tick--)
                              Text('${tick * step}', style: const TextStyle(fontSize: 10, color: muted)),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Stack(
                          children: [
                            SizedBox(
                              height: plotHeight,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  for (var tick = 0; tick <= 4; tick++)
                                    const SizedBox(height: 1, child: ColoredBox(color: line, child: SizedBox.expand())),
                                ],
                              ),
                            ),
                            Row(
                              children: [
                                for (var i = 0; i < 12; i++)
                                  Expanded(
                                    child: Column(
                                      children: [
                                        SizedBox(
                                          height: plotHeight,
                                          child: Row(
                                            mainAxisAlignment: MainAxisAlignment.center,
                                            crossAxisAlignment: CrossAxisAlignment.end,
                                            children: [
                                              _bar(purchases[i], maxValue, navy, '${months[i]} purchases'),
                                              const SizedBox(width: 3),
                                              _bar(issuances[i], maxValue, tide, '${months[i]} issuances'),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(height: 7),
                                        Text(months[i], style: const TextStyle(fontSize: 10, color: muted)),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          if (peak == 0)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text('No stock movements recorded for this year.', style: TextStyle(color: muted)),
            ),
        ],
      ),
    );
  }

  Widget _legend(Color color, String label) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(width: 11, height: 11, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
      const SizedBox(width: 6),
      Text(label, style: const TextStyle(color: muted, fontSize: 12)),
    ],
  );

  Widget _bar(int value, int maximum, Color color, String label) => Tooltip(
    message: '$label: $value',
    child: Container(
      width: 14,
      height: value == 0 ? 1 : plotHeight * value / maximum,
      decoration: BoxDecoration(
        color: value == 0 ? Colors.transparent : color,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
      ),
    ),
  );
}
