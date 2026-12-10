import 'package:flutter_test/flutter_test.dart';
import 'package:inventory_ncsc_r1/logic/inventory_engine.dart';
import 'package:inventory_ncsc_r1/models/inventory_models.dart';
import 'package:inventory_ncsc_r1/reports/report_builder.dart';
import 'package:inventory_ncsc_r1/reports/report_pdf.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('sample workspace matches the prototype stock alerts', () {
    final state = InventoryEngine.seed();
    final balances = InventoryEngine.balances(state, asOf: '2026-12-09');
    expect(balances['item-3']!.qty, 0);
    expect(balances['item-2']!.qty, 2);
    expect(balances['item-5']!.qty, 10);
    final alerts = state.items.where((item) => balances[item.id]!.qty <= item.reorder);
    expect(alerts.length, 3);
    expect(balances.values.every((row) => row.qty >= 0), isTrue);
    final partial = state.requests.firstWhere((row) => row.reference == 'RIS-2026-074');
    expect(InventoryEngine.requestStatus(state, partial), 'Partially issued');
  });

  test('appendix reports can be prepared without changing stock', () async {
    final state = InventoryEngine.seed();
    final before = InventoryEngine.balances(state, asOf: '2026-12-09')['item-0']!.qty;
    final month = InventoryEngine.rpciMonths(state).first;
    final rpci = ReportBuilder.rpci(state, month, verify: false);
    expect(rpci['verified'], isFalse);
    expect(rpci['rows'], isNotEmpty);
    expect(await ReportPdf.build(rpci), isNotEmpty);
    final request = state.requests.firstWhere((row) => row.reference == 'RIS-2026-076');
    final card = ReportBuilder.stockCard(state, request.id);
    expect((card['sections'] as List).length, 4);
    expect((ReportBuilder.stockCard(state, request.id, itemId: 'item-0')['sections'] as List).length, 1);
    expect(() => ReportBuilder.rpci(state, month, verify: true), throwsA(isA<InventoryException>()));
    expect(InventoryEngine.balances(state, asOf: '2026-12-09')['item-0']!.qty, before);
  });
}
