import 'package:intl/intl.dart';

import '../format.dart';
import '../logic/inventory_engine.dart';
import '../models/inventory_models.dart';

/// Turns the live records into a report snapshot.
///
/// Physical quantities and the count date are saved as a snapshot. Legacy
/// counts can be displayed using the new price basis without mutating records.
class ReportBuilder {
  /// Only the current calendar month may accept physical counts.
  static bool isOpenMonth(String start, String end, {DateTime? now}) {
    final today = now ?? DateTime.now();
    return start == isoDate(DateTime(today.year, today.month, 1)) &&
        end == isoDate(DateTime(today.year, today.month + 1, 0));
  }

  static void requireOpenMonth(String start, String end) {
    if (!isOpenMonth(start, end)) {
      throw InventoryException('This month is closed or unavailable. Only the current month can accept physical counts.');
    }
  }

  /// One active monthly count. Older saved versions remain in the audit history.
  static bool isMonthlyCount(Map<String, dynamic> report) {
    if (report['kind'] != 'rpci' || report['verified'] != true) return false;
    final start = parseIsoDate('${report['periodStart'] ?? ''}');
    final end = parseIsoDate('${report['periodEnd'] ?? ''}');
    return start != null && end != null && start.day == 1 &&
        isoDate(DateTime(start.year, start.month + 1, 0)) == isoDate(end);
  }

  static Map<String, dynamic>? monthlyCount(InventoryState state, String start, String end) {
    final matches = state.reports.where((row) =>
      isMonthlyCount(row) && row['periodStart'] == start && row['periodEnd'] == end
    ).toList()..sort((a, b) => '${b['createdAt']}'.compareTo('${a['createdAt']}'));
    if (matches.isEmpty) return null;
    // Closed periods must retain the exact saved quantities and prices.
    return isOpenMonth(start, end) ? _withLatestPurchasePrices(state, matches.first) : matches.first;
  }

  // Existing snapshots made under the previous weighted-average method
  // use the latest valid purchase on or before their original count date.
  // Keep saved quantities and the source snapshot intact. If the original
  // purchase is no longer available, retain the recorded value.
  static Map<String, dynamic> _withLatestPurchasePrices(InventoryState state, Map<String, dynamic> report) {
    if (report['priceBasis'] == 'latestPurchase') return report;
    final asOf = '${report['asOf'] ?? ''}';
    if (parseIsoDate(asOf) == null) return report;
    final latest = <String, double>{};
    for (final movement in InventoryEngine.movements(state)) {
      if (movement.date.compareTo(asOf) > 0) break;
      if (movement.kind == 'purchase' && movement.unitCost != null) {
        latest[movement.itemId] = movement.unitCost!;
      }
    }
    final rows = (report['rows'] as List).map((entry) {
      final row = Map<String, dynamic>.from(entry as Map);
      var id = '${row['itemId'] ?? ''}';
      if (id.isEmpty) {
        final matches = state.items.where((item) => item.stockNo == row['stockNo']).toList();
        if (matches.length == 1) id = matches.first.id;
      }
      final price = latest[id];
      if (price != null) {
        row['unitValue'] = price;
        final delta = row['delta'];
        row['varianceValue'] = delta is num ? delta * price : null;
      }
      return row;
    }).toList();
    return {...report, 'rows': rows};
  }

  static Map<String, dynamic> correctMonthlyCount(
    Map<String, dynamic> previous,
    List<String> counts,
    List<String> notes,
  ) {
    requireOpenMonth('${previous['periodStart'] ?? ''}', '${previous['periodEnd'] ?? ''}');
    final rows = (previous['rows'] as List).map((row) => Map<String, dynamic>.from(row as Map)).toList();
    if (rows.length != counts.length || rows.length != notes.length) {
      throw InventoryException('The saved physical count could not be loaded completely.');
    }
    for (var i = 0; i < rows.length; i++) {
      final actual = int.tryParse(counts[i].trim());
      if (actual == null || actual < 0 || actual > 10000000) {
        throw InventoryException('Enter an actual whole-number count for every listed item. Zero is a valid count.');
      }
      final row = rows[i];
      final delta = actual - (row['book'] as num).toInt();
      final status = delta == 0 ? 'Count matched' : delta < 0 ? 'Shortage' : 'Overage';
      row['actual'] = actual;
      row['delta'] = delta;
      row['varianceValue'] = delta * (row['unitValue'] as num);
      row['remarks'] = notes[i].trim().isEmpty ? status : '$status: ${notes[i].trim()}';
    }
    return {
      ...previous,
      'id': InventoryEngine.uid('report'),
      'createdAt': DateTime.now().toUtc().toIso8601String(),
      'previousCountId': previous['id'],
      'priceBasis': 'latestPurchase',
      'rows': rows,
    };
  }

  static Map<String, dynamic> rpci(
    InventoryState state,
    Map<String, dynamic> month, {
    required bool verify,
    Map<String, String> counts = const {},
    Map<String, String> notes = const {},
    String countedBy = '',
    bool confirmed = false,
    bool requireCounterName = true,
  }) {
    if (verify) requireOpenMonth('${month['start'] ?? ''}', '${month['end'] ?? ''}');
    final asOf = month['asOf'] as String;
    final source = InventoryEngine.rpciRows(state, asOf);
    if (source.isEmpty) {
      throw InventoryException('No purchased items are available for this report.');
    }
    if (verify && (!confirmed || (requireCounterName && countedBy.trim().isEmpty))) {
      throw InventoryException('Enter who performed the count and confirm the actual quantities.');
    }

    final rows = <Map<String, dynamic>>[];
    for (final row in source) {
      final item = row['item'] as SupplyItem;
      final book = row['book'] as int;
      final unitValue = (row['unitValue'] as num).toDouble();
      int? actual;
      if (verify) {
        actual = int.tryParse((counts[item.id] ?? '').trim());
        if (actual == null || actual < 0 || actual > 10000000) {
          throw InventoryException('Enter an actual whole-number count for every listed item. Zero is a valid count.');
        }
      }
      final delta = actual == null ? null : actual - book;
      final remarks = actual == null
          ? 'Not verified'
          : delta == 0
              ? 'Count matched'
              : delta! < 0
                  ? 'Shortage'
                  : 'Overage';
      rows.add({
        'itemId': item.id,
        'article': item.article,
        'description': item.description,
        'stockNo': item.stockNo,
        'unit': item.unit,
        'unitValue': unitValue,
        'book': book,
        'actual': actual,
        'delta': delta,
        'varianceValue': delta == null ? null : delta * unitValue,
        'remarks': (notes[item.id] ?? '').trim().isEmpty ? remarks : '$remarks: ${notes[item.id]!.trim()}',
      });
    }

    return {
      'id': InventoryEngine.uid('report'),
      'kind': 'rpci',
      'title': 'Appendix 66 – RPCI ${month['title']}',
      'createdAt': DateTime.now().toUtc().toIso8601String(),
      'asOf': asOf,
      'periodStart': month['start'],
      'periodEnd': month['end'],
      'verified': verify,
      'priceBasis': 'latestPurchase',
      'countedBy': verify ? countedBy.trim() : '',
      'settings': state.settings.toJson(),
      'rows': rows,
    };
  }

  static Map<String, dynamic> stockCard(InventoryState state, String requestId, {String itemId = ''}) {
    final request = state.requests.cast<RisRequest?>().firstWhere((row) => row?.id == requestId, orElse: () => null);
    if (request == null || !request.active) {
      throw InventoryException('Choose an active RIS request.');
    }
    final releases = state.issuances.where((row) => row.requestId == requestId && row.active).toList()
      ..sort((a, b) {
        final byDate = a.date.compareTo(b.date);
        return byDate != 0 ? byDate : a.sequence.compareTo(b.sequence);
      });
    if (releases.isEmpty) {
      throw InventoryException('Record the first actual release before preparing this Stock Card.');
    }
    final office = state.offices.firstWhere((row) => row.id == request.officeId);
    final lines = InventoryEngine.requestLines(state, requestId).where((line) => itemId.isEmpty || line.item.id == itemId).toList();
    if (lines.isEmpty) throw InventoryException('Choose an item from this RIS.');

    return {
      'id': InventoryEngine.uid('report'),
      'kind': 'stock',
      'title': 'Appendix 58 – Stock Card ${request.reference}',
      'createdAt': DateTime.now().toUtc().toIso8601String(),
      'requestId': request.id,
      'request': {'reference': request.reference, 'legacy': request.legacy},
      'office': {'name': office.name, 'code': office.code},
      'date': releases.last.date,
      'itemId': itemId,
      'requestCount': releases.length,
      'settings': state.settings.toJson(),
      'sections': [
        for (final line in lines)
          {
            'article': line.item.article,
            'description': line.item.description,
            'stockNo': line.item.stockNo,
            'unit': line.item.unit,
            'reorder': line.item.reorder,
            'requested': line.requested,
            'issued': line.issued,
            'remaining': line.remaining,
            'rows': _cardRows(state, line.item, releases),
          },
      ],
    };
  }

  static List<Map<String, dynamic>> _cardRows(InventoryState state, SupplyItem item, List<Issuance> releases) {
    final first = releases.first;
    final last = releases.last;
    final events = InventoryEngine.movements(state).where((row) => row.itemId == item.id).toList();
    var balance = item.openingDate.compareTo(first.date) <= 0 ? item.openingQty : 0;
    for (final event in events) {
      if (_before(event, first)) balance += event.kind == 'purchase' ? event.qty : -event.qty;
    }
    final rows = <Map<String, dynamic>>[
      {'date': first.date, 'reference': 'Balance before first release', 'receipt': '', 'issue': '', 'office': '', 'balance': balance, 'days': ''},
    ];
    for (final event in events.where((row) => !_before(row, first) && !_after(row, last))) {
      balance += event.kind == 'purchase' ? event.qty : -event.qty;
      final office = event.kind == 'issuance' ? InventoryEngine.officeName(state, event.officeId ?? '') : '';
      rows.add({
        'date': event.date,
        'reference': event.reference,
        'receipt': event.kind == 'purchase' ? '${event.qty}' : '',
        'issue': event.kind == 'issuance' ? '${event.qty}' : '',
        'office': office,
        'balance': balance,
        'days': '',
      });
    }
    return rows;
  }

  static bool _before(StockMovement event, Issuance boundary) {
    if (event.date != boundary.date) return event.date.compareTo(boundary.date) < 0;
    if (event.kind == 'purchase') return true;
    return event.sequence < boundary.sequence;
  }

  static bool _after(StockMovement event, Issuance boundary) {
    if (event.date != boundary.date) return event.date.compareTo(boundary.date) > 0;
    if (event.kind == 'purchase') return false;
    return event.sequence > boundary.sequence;
  }

  static String longDate(String iso) {
    final date = parseIsoDate(iso);
    if (date == null) return iso;
    return DateFormat('MMMM d, yyyy').format(date);
  }
}
