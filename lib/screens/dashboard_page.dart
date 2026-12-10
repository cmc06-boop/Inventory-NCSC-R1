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
    final value = balances.values.fold<double>(0, (sum, row) => sum + row.value);
    final recent = [
      ...state.purchases.where((row) => row.active).map((row) => _Recent(row.id, row.reference, row.date, row.createdAt, 'Purchase', row.supplier, true)),
      ...state.issuances.where((row) => row.active).map((row) => _Recent(row.id, row.reference, row.date, row.createdAt, 'Issuance', InventoryEngine.officeName(state, row.officeId), false)),
    ]..sort((a, b) => b.date.compareTo(a.date) != 0 ? b.date.compareTo(a.date) : b.createdAt.compareTo(a.createdAt));

    return ListView(
      padding: pagePadding,
      children: [
        const PageHeading(title: 'Dashboard', subtitle: 'Your recorded stock at a glance.'),
        Row(
          children: [
            Expanded(child: _Stat(label: 'Supply items', value: '${state.items.length}', foot: 'Registered types of supplies', icon: Icons.inventory_2_outlined)),
            const SizedBox(width: 14),
            Expanded(child: _Stat(label: 'Stock value', value: money(value), foot: 'Based on recorded balances', icon: Icons.payments_outlined)),
            const SizedBox(width: 14),
            Expanded(child: _Stat(label: 'Stock alerts', value: '${low.length}', foot: 'Items at or below the re-order point', icon: Icons.warning_amber_rounded, alert: low.isNotEmpty)),
          ],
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
                        DataCell(Text(row.reference, style: const TextStyle(color: Color(0xFF1B4F8A), fontWeight: FontWeight.w700))),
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
  const _Stat({required this.label, required this.value, required this.foot, required this.icon, this.alert = false});

  final String label;
  final String value;
  final String foot;
  final IconData icon;
  final bool alert;

  @override
  Widget build(BuildContext context) {
    final tint = alert ? const Color(0xFFB42318) : const Color(0xFF1B4F8A);
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(label, style: const TextStyle(color: muted, fontWeight: FontWeight.w600)),
              const Spacer(),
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
          Text(foot, style: const TextStyle(color: muted, fontSize: 12.5)),
        ],
      ),
    );
  }
}
