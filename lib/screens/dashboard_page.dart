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
    }).toList();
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
            final width = (constraints.maxWidth - 12 * (columns - 1)) / columns;
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                SizedBox(width: width, child: _Stat(label: 'Supply items', value: '${state.items.length}', foot: 'Registered supply types', icon: Icons.inventory_2_outlined)),
                SizedBox(width: width, child: _Stat(label: 'Stock value', value: money(value), foot: 'Weighted-average stock value', icon: Icons.payments_outlined)),
                SizedBox(width: width, child: _Stat(label: 'Low stock', value: '$lowStock', foot: 'At or below re-order point', icon: Icons.warning_amber_rounded, tint: lowStock > 0 ? const Color(0xFFB54708) : navy)),
                SizedBox(width: width, child: _Stat(label: 'Out of stock', value: '$outOfStock', foot: 'No remaining stock', icon: Icons.inventory_2_outlined, tint: outOfStock > 0 ? signal : navy)),
              ],
            );
          },
        ),
        const SizedBox(height: 12),
        _DashboardPair(
          breakpoint: 780,
          leftFlex: 3,
          rightFlex: 2,
          height: 250,
          left: _StockMovementChart(controller: controller),
          right: Panel(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Pending RIS Requests', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: ink)),
                const SizedBox(height: 12),
                _RequestCount(label: 'Pending', value: pendingCount, color: navy),
                const Divider(height: 18),
                _RequestCount(label: 'Partially issued', value: partialCount, color: const Color(0xFFB54708)),
                const Spacer(),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(onPressed: () => controller.go(AppPage.issuances), child: const Text('View all')),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        _DashboardPair(
          breakpoint: 780,
          height: 246,
          left: Panel(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Recent Transactions', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: ink)),
                const SizedBox(height: 4),
                const Text('Latest 5 records', style: TextStyle(fontSize: 12, color: muted)),
                const SizedBox(height: 6),
                Expanded(
                  child: recent.isEmpty
                      ? const Center(child: Text('No transactions recorded.', style: TextStyle(color: muted)))
                      : ListView.separated(
                          primary: false,
                          padding: EdgeInsets.zero,
                          itemCount: recent.length < 5 ? recent.length : 5,
                          separatorBuilder: (_, _) => const Divider(height: 1),
                          itemBuilder: (context, index) {
                            final row = recent[index];
                            return InkWell(
                              onTap: () {
                                if (row.purchase) {
                                  showPurchaseDetail(context, controller, row.id);
                                } else {
                                  final release = state.issuances.firstWhere((item) => item.id == row.id);
                                  showRequestDetail(context, controller, release.requestId);
                                }
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 2),
                                child: Row(
                                  children: [
                                    Expanded(child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(row.reference, style: const TextStyle(color: tide, fontWeight: FontWeight.w700), overflow: TextOverflow.ellipsis),
                                        Text('${formatDate(row.date)} · ${row.party}', style: const TextStyle(fontSize: 11, color: muted), overflow: TextOverflow.ellipsis),
                                      ],
                                    )),
                                    const SizedBox(width: 6),
                                    Text(row.kind, style: const TextStyle(fontSize: 12, color: ink)),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
          right: Panel(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Expanded(child: Text('Stock Needing Attention', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: ink))),
                    TextButton(
                      onPressed: () => controller.go(AppPage.inventory),
                      style: TextButton.styleFrom(minimumSize: Size.zero, padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4), tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                      child: const Text('View all'),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text('${low.length} items at or below re-order point', style: const TextStyle(fontSize: 12, color: muted)),
                const SizedBox(height: 6),
                Expanded(
                  child: low.isEmpty
                      ? Center(child: Text(state.items.isEmpty ? 'No supplies registered.' : 'All supplies are above their re-order point.', textAlign: TextAlign.center, style: const TextStyle(color: muted)))
                      : ListView.separated(
                          primary: false,
                          padding: EdgeInsets.zero,
                          itemCount: low.length,
                          separatorBuilder: (_, _) => const Divider(height: 1),
                          itemBuilder: (context, index) {
                            final item = low[index];
                            final balance = balances[item.id]!;
                            return InkWell(
                              onTap: () => controller.go(AppPage.inventory),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 2),
                                child: Row(
                                  children: [
                                    Expanded(child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(item.description, style: const TextStyle(fontWeight: FontWeight.w700, color: ink), overflow: TextOverflow.ellipsis),
                                        Text('${item.stockNo} · ${balance.qty} ${item.unit} · Re-order: ${item.reorder}', style: const TextStyle(fontSize: 11, color: muted), overflow: TextOverflow.ellipsis),
                                      ],
                                    )),
                                    const SizedBox(width: 6),
                                    StatusPill(label: InventoryEngine.stockStatus(item, balance)),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _DashboardPair extends StatelessWidget {
  const _DashboardPair({required this.left, required this.right, required this.height, required this.breakpoint, this.leftFlex = 1, this.rightFlex = 1});
  final Widget left;
  final Widget right;
  final double height;
  final double breakpoint;
  final int leftFlex;
  final int rightFlex;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < breakpoint) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(height: height, child: left),
              const SizedBox(height: 12),
              SizedBox(height: height, child: right),
            ],
          );
        }
        return SizedBox(
          height: height,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(flex: leftFlex, child: left),
              const SizedBox(width: 12),
              Expanded(flex: rightFlex, child: right),
            ],
          ),
        );
      },
    );
  }
}

class _RequestCount extends StatelessWidget {
  const _RequestCount({required this.label, required this.value, required this.color});
  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: Text(label, style: const TextStyle(color: muted, fontSize: 13, fontWeight: FontWeight.w600))),
      const SizedBox(width: 8),
      Text('$value', style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 26)),
    ],
  );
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
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: SizedBox(
        height: 84,
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              Expanded(child: Text(label, style: const TextStyle(color: muted, fontWeight: FontWeight.w600), maxLines: 1, overflow: TextOverflow.ellipsis)),
              const SizedBox(width: 6),
              CircleAvatar(radius: 13, backgroundColor: tint.withValues(alpha: 0.1), child: Icon(icon, size: 14, color: tint)),
            ],
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value, style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800, color: tint)),
          ),
          const SizedBox(height: 2),
          Text(foot, style: const TextStyle(color: muted, fontSize: 11.5), maxLines: 1, overflow: TextOverflow.ellipsis),
        ],
        ),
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
  static const plotHeight = 112.0;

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
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(child: Text('Stock Movement', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: ink))),
              SizedBox(
                width: 88,
                height: 32,
                child: FilterMenu<int>(
                  value: selected,
                  width: 88,
                  items: [for (final option in sortedYears) DropdownMenuItem(value: option, child: Text('$option', style: const TextStyle(fontSize: 12)))],
                  onChanged: (value) => setState(() => year = value ?? currentYear),
                ),
              ),
            ],
          ),
          const Text('Monthly transactions', style: TextStyle(color: muted, fontSize: 11.5)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 20,
            runSpacing: 8,
            children: [
              _legend(navy, 'Purchases'),
              _legend(tide, 'Issuances'),
            ],
          ),
          const SizedBox(height: 6),
          LayoutBuilder(
            builder: (context, constraints) {
              final chartWidth = constraints.maxWidth < 380 ? 380.0 : constraints.maxWidth;
              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SizedBox(
                  width: chartWidth,
                  height: plotHeight + 28,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 26,
                        height: plotHeight + 8,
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
                                        const SizedBox(height: 5),
                                        Text(months[i], style: const TextStyle(fontSize: 9, color: muted)),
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
              padding: EdgeInsets.only(top: 2),
              child: Text('No movements recorded for this year.', style: TextStyle(color: muted, fontSize: 11)),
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
      width: 9,
      height: value == 0 ? 1 : plotHeight * value / maximum,
      decoration: BoxDecoration(
        color: value == 0 ? Colors.transparent : color,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
      ),
    ),
  );
}
