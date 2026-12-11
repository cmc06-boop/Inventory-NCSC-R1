import 'dart:math';

import 'package:intl/intl.dart';

import '../format.dart';
import '../models/inventory_models.dart';

class InventoryEngine {
  static const schema = 4;
  static const reorderPoint = 10;

  static bool normalizeReorderPoints(InventoryState state) {
    final changed = state.items.where((item) => item.reorder != reorderPoint).toList();
    for (final item in changed) {
      item.reorder = reorderPoint;
    }
    if (changed.isEmpty) return false;
    addAudit(state, 'Re-order points updated', '${changed.length} supply item(s) set to $reorderPoint.');
    return true;
  }

  static String uid(String prefix) {
    final now = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
    final salt = Random().nextInt(0xFFFFFF).toRadixString(36);
    return '$prefix-$now-$salt';
  }

  static InventoryState seed() {
    const specs = [
      ['P-019', 'PAPER', 'Legal paper, 80 gsm', 'ream', 10, 280],
      ['T-037', 'TAPE', 'Packaging tape, brown', 'roll', 5, 48],
      ['T-036', 'TAPE', 'Packaging tape, paper type', 'roll', 5, 42],
      ['PN-021', 'PEN', 'Gel ink, 0.5 mm, red', 'pc', 10, 22],
      ['P-023', 'PEN', 'Liquid ink free liner, 1.0 mm, black', 'pc', 10, 35],
      ['P-022', 'PEN', 'Liquid ink free liner, 0.5 mm, blue', 'pc', 10, 35],
      ['F-11', 'FOLDER', 'Folder, legal, white', 'pc', 20, 12],
      ['003-B', 'INK', 'Brother ink 5000, 108 ml, black', 'bottle', 3, 450],
      ['F-12', 'FOLDER', 'Folder, legal, blue', 'pc', 20, 14],
      ['P-020', 'PAPER', 'Vellum board, white', 'pack', 5, 165],
      ['P-025', 'PEN', 'Ballpen, blue', 'pc', 15, 10],
      ['P-026', 'PENCIL', 'Lead pencil, no. 2', 'pc', 10, 8],
      ['E-09', 'ENVELOPE', 'Brown envelope, long', 'pc', 20, 5],
      ['N-033', 'WRITING PAD', 'Writing pad, steno', 'pc', 10, 28],
    ];

    ItemLine line(int index, int qty, [num? cost]) => ItemLine(
          itemId: 'item-$index',
          qty: qty,
          unitCost: (cost ?? specs[index][5] as num).toDouble(),
        );

    final items = [
      for (var i = 0; i < specs.length; i++)
        SupplyItem(
          id: 'item-$i',
          stockNo: specs[i][0] as String,
          article: specs[i][1] as String,
          description: specs[i][2] as String,
          unit: specs[i][3] as String,
          reorder: reorderPoint,
          openingQty: 0,
          openingCost: (specs[i][5] as num).toDouble(),
          openingDate: '2026-01-01',
        ),
    ];

    final offices = [
      Office(id: 'office-admin', code: 'AFS', name: 'Administrative and Finance Section', contact: 'Office personnel', active: true),
      Office(id: 'office-rd', code: 'ORD', name: 'Office of the Regional Director', contact: 'Office personnel', active: true),
      Office(id: 'office-operations', code: 'OPS', name: 'Operations Section', contact: 'Office personnel', active: true),
    ];

    final purchases = [
      Purchase(id: 'pur-001', reference: 'PO-2026-001', date: '2026-01-14', supplier: 'Northline Office Supplies (sample)', invoice: 'SI-0141', notes: 'Sample purchase', createdAt: '2026-01-14T01:00:00.000Z', active: true, lines: [line(0, 30), line(1, 20), line(2, 15), line(3, 60), line(4, 40), line(5, 40), line(6, 150), line(7, 8), line(8, 60), line(9, 20), line(10, 100), line(11, 60), line(12, 150), line(13, 60)]),
      Purchase(id: 'pur-002', reference: 'PO-2026-018', date: '2026-06-05', supplier: 'Ilocos Paper & Stationery (sample)', invoice: 'SI-0632', notes: 'Sample purchase', createdAt: '2026-06-05T01:00:00.000Z', active: true, lines: [line(0, 20, 290), line(6, 100), line(7, 5), line(10, 100)]),
      Purchase(id: 'pur-003', reference: 'PO-2026-029', date: '2026-07-15', supplier: 'Northline Office Supplies (sample)', invoice: 'SI-0798', notes: 'Sample purchase', createdAt: '2026-07-15T01:00:00.000Z', active: true, lines: [line(0, 40, 295), line(3, 40), line(5, 40), line(12, 100), line(13, 30)]),
      Purchase(id: 'pur-004', reference: 'PO-2026-047', date: '2026-11-04', supplier: 'Northline Office Supplies (sample)', invoice: 'SI-1107', notes: 'Sample purchase', createdAt: '2026-11-04T01:00:00.000Z', active: true, lines: [line(0, 25, 300), line(1, 10), line(8, 50), line(9, 10)]),
      Purchase(id: 'pur-005', reference: 'PO-2026-052', date: '2026-12-01', supplier: 'Ilocos Paper & Stationery (sample)', invoice: 'SI-1204', notes: 'Sample purchase', createdAt: '2026-12-01T01:00:00.000Z', active: true, lines: [line(0, 30, 300), line(4, 30), line(7, 4), line(10, 60)]),
      Purchase(id: 'pur-006', reference: 'PO-2026-053', date: '2026-12-04', supplier: 'Northline Office Supplies (sample)', invoice: 'SI-1241', notes: 'Sample purchase', createdAt: '2026-12-04T01:00:00.000Z', active: true, lines: [line(1, 12), line(6, 100), line(12, 100)]),
    ];

    Issuance issue(String id, String reference, String date, String officeId, String purpose, String createdAt, List<ItemLine> lines) {
      return Issuance(
        id: id,
        requestId: '',
        reference: reference,
        officeId: officeId,
        date: date,
        receivedBy: 'Sample office recipient',
        purpose: purpose,
        notes: '',
        createdAt: createdAt,
        sequence: 0,
        active: true,
        lines: lines,
      );
    }

    final issuances = [
      issue('iss-001', 'RIS-2026-009', '2026-02-02', 'office-admin', 'Regular office use', '2026-02-02T03:00:00.000Z', [line(0, 10), line(3, 20), line(6, 40), line(10, 30), line(12, 40)]),
      issue('iss-002', 'RIS-2026-031', '2026-06-18', 'office-operations', 'Field activities', '2026-06-18T03:00:00.000Z', [line(0, 20), line(1, 10), line(2, 13), line(4, 25), line(7, 7), line(9, 18), line(11, 40)]),
      issue('iss-003', 'RIS-2026-055', '2026-10-12', 'office-operations', 'Program documentation', '2026-10-12T03:00:00.000Z', [line(0, 30), line(3, 80), line(5, 70), line(6, 50), line(7, 5), line(8, 45), line(10, 80), line(12, 90), line(13, 65)]),
      issue('iss-004', 'RIS-2026-071', '2026-12-02', 'office-rd', 'Office supplies', '2026-12-02T03:00:00.000Z', [line(0, 8), line(4, 20), line(10, 35)]),
      issue('iss-005', 'RIS-2026-074', '2026-12-04', 'office-admin', 'Daily office request', '2026-12-04T03:00:00.000Z', [line(0, 5), line(1, 4), line(6, 25)]),
      issue('iss-006', 'RIS-2026-075', '2026-12-04', 'office-admin', 'Additional daily request', '2026-12-04T07:00:00.000Z', [line(0, 3), line(10, 15)]),
      issue('iss-007', 'RIS-2026-076', '2026-12-04', 'office-operations', 'Regular office use', '2026-12-04T08:00:00.000Z', [line(0, 4), line(1, 6), line(6, 20), line(8, 15)]),
    ];

    final state = InventoryState(
      schema: 3,
      items: items,
      offices: offices,
      purchases: purchases,
      requests: [],
      issuances: issuances,
      reports: [],
      audit: [
        AuditEntry(
          id: 'audit-seed',
          at: '2026-12-04T08:00:00.000Z',
          action: 'Sample data loaded',
          details: 'Demo purchases and office issuances are ready to explore.',
          user: 'Demo Administrator',
        ),
      ],
      account: AccountProfile(name: 'Demo Administrator', email: 'admin@example.com', designation: 'Supply Officer'),
      settings: OrgSettings(
        entity: 'National Commission of Senior Citizens – Region I',
        fundCluster: '01',
        inventoryType: 'Office Supply',
        accountableOfficer: '',
        designation: '',
        assumptionDate: '',
        committee: '',
        head: '',
        coa: '',
        compact: false,
      ),
      lastBackup: null,
    );

    final migrated = migrate(state);
    for (final request in migrated.requests) {
      request.legacy = false;
    }
    final example = migrated.requests.firstWhere((row) => row.reference == 'RIS-2026-074');
    example.lines.firstWhere((row) => row.itemId == 'item-0').qty = 10;
    example.lines.firstWhere((row) => row.itemId == 'item-1').qty = 6;
    validate(migrated);
    return migrated;
  }

  static InventoryState migrate(InventoryState input) {
    if (input.schema == schema) return input;
    if (input.schema != 3) {
      throw InventoryException('This backup is not a supported NCSC inventory file.');
    }
    final requests = <RisRequest>[];
    final parents = <String, RisRequest>{};
    for (var index = 0; index < input.issuances.length; index++) {
      final release = input.issuances[index];
      final key = release.reference.toLowerCase();
      var request = parents[key];
      if (request == null) {
        request = RisRequest(
          id: 'ris-${release.reference.toLowerCase()}',
          reference: release.reference,
          date: release.date,
          officeId: release.officeId,
          createdAt: release.createdAt.isEmpty ? DateTime.now().toUtc().toIso8601String() : release.createdAt,
          active: release.active,
          legacy: true,
          lines: [],
        );
        parents[key] = request;
        requests.add(request);
      }
      if (request.officeId != release.officeId) {
        throw InventoryException('An older RIS reference belongs to different offices.');
      }
      if (release.date.compareTo(request.date) < 0) request.date = release.date;
      if (release.active) request.active = true;
      for (final line in release.lines) {
        final existing = request.lines.where((row) => row.itemId == line.itemId);
        if (existing.isNotEmpty) {
          existing.first.qty += line.qty;
        } else {
          request.lines.add(ItemLine(itemId: line.itemId, qty: line.qty));
        }
      }
      release.requestId = request.id;
      release.sequence = index + 1;
    }
    input.requests = requests;
    input.schema = schema;
    return input;
  }

  static int moveCompare(StockMovement a, StockMovement b) {
    final byDate = a.date.compareTo(b.date);
    if (byDate != 0) return byDate;
    if (a.kind == b.kind) {
      final byCreated = a.createdAt.compareTo(b.createdAt);
      if (byCreated != 0) return byCreated;
      final bySequence = a.sequence.compareTo(b.sequence);
      if (bySequence != 0) return bySequence;
      return a.transactionId.compareTo(b.transactionId);
    }
    return a.kind == 'purchase' ? -1 : 1;
  }

  static List<StockMovement> movements(InventoryState state) {
    final rows = <StockMovement>[];
    for (final purchase in state.purchases.where((row) => row.active)) {
      for (final line in purchase.lines) {
        rows.add(StockMovement(
          itemId: line.itemId,
          qty: line.qty,
          unitCost: line.unitCost,
          date: purchase.date,
          reference: purchase.reference,
          kind: 'purchase',
          createdAt: purchase.createdAt,
          transactionId: purchase.id,
          sequence: purchase.sequence,
          supplier: purchase.supplier,
        ));
      }
    }
    for (final issuance in state.issuances.where((row) => row.active)) {
      for (final line in issuance.lines) {
        rows.add(StockMovement(
          itemId: line.itemId,
          qty: line.qty,
          date: issuance.date,
          reference: issuance.reference,
          kind: 'issuance',
          createdAt: issuance.createdAt,
          transactionId: issuance.id,
          sequence: issuance.sequence,
          officeId: issuance.officeId,
          requestId: issuance.requestId,
        ));
      }
    }
    rows.sort(moveCompare);
    return rows;
  }

  static Map<String, StockBalance> balances(InventoryState state, {String asOf = '9999-12-31'}) {
    final result = {
      for (final item in state.items)
        item.id: StockBalance(
          qty: item.openingDate.compareTo(asOf) <= 0 ? item.openingQty : 0,
          cost: item.openingCost,
        ),
    };
    for (final movement in movements(state)) {
      if (movement.date.compareTo(asOf) > 0) continue;
      final balance = result[movement.itemId];
      if (balance == null) continue;
      if (movement.kind == 'purchase') {
        final incoming = movement.unitCost ?? 0;
        balance.latestPurchaseCost = incoming;
        final nextQty = balance.qty + movement.qty;
        balance.cost = nextQty == 0 ? incoming : ((balance.qty * balance.cost) + (movement.qty * incoming)) / nextQty;
        balance.qty = nextQty;
      } else {
        balance.qty -= movement.qty;
      }
    }
    return result;
  }

  static String stockStatus(SupplyItem item, StockBalance balance) {
    if (balance.qty == 0) return 'Out of stock';
    if (balance.qty <= item.reorder) return 'Low stock';
    return 'In stock';
  }

  static List<RequestProgress> requestLines(InventoryState state, String requestId) {
    final request = state.requests.cast<RisRequest?>().firstWhere((row) => row?.id == requestId, orElse: () => null);
    if (request == null) throw InventoryException('RIS request not found.');
    final releases = state.issuances.where((row) => row.requestId == requestId && row.active);
    return [
      for (final line in request.lines)
        RequestProgress(
          item: state.items.firstWhere((item) => item.id == line.itemId),
          requested: line.qty,
          issued: releases.fold(0, (sum, release) => sum + release.lines.where((row) => row.itemId == line.itemId).fold(0, (inner, row) => inner + row.qty)),
        ),
    ];
  }

  static String requestStatus(InventoryState state, RisRequest request) {
    if (!request.active) return 'Voided';
    if (request.legacy) return 'Recorded earlier';
    final lines = requestLines(state, request.id);
    if (lines.every((line) => line.remaining == 0)) return 'Completed';
    if (lines.any((line) => line.issued > 0)) return 'Partially issued';
    return 'Pending';
  }

  static String officeName(InventoryState state, String officeId) {
    final office = state.offices.cast<Office?>().firstWhere((row) => row?.id == officeId, orElse: () => null);
    return office?.name ?? 'Unknown office';
  }

  static String nextReference(InventoryState state, String kind) {
    final prefix = kind == 'purchase' ? 'PO' : 'RIS';
    final year = todayIso().substring(0, 4);
    final source = kind == 'purchase' ? state.purchases.map((row) => row.reference) : state.requests.map((row) => row.reference);
    var highest = 0;
    for (final reference in source.where((row) => row.startsWith('$prefix-$year-'))) {
      final number = int.tryParse(reference.split('-').last) ?? 0;
      if (number > highest) highest = number;
    }
    return '$prefix-$year-${(highest + 1).toString().padLeft(3, '0')}';
  }

  static void addAudit(InventoryState state, String action, String details) {
    state.audit.insert(
      0,
      AuditEntry(
        id: uid('audit'),
        at: DateTime.now().toUtc().toIso8601String(),
        action: action,
        details: details,
        user: state.account.name,
      ),
    );
  }

  static void saveItem(InventoryState state, SupplyItem item, {String? editingId}) {
    item.reorder = reorderPoint;
    final duplicate = state.items.where((row) => row.id != editingId && row.stockNo.toLowerCase() == item.stockNo.toLowerCase());
    if (duplicate.isNotEmpty) throw InventoryException('That stock number is already registered.');
    if (editingId == null) {
      state.items.add(item);
      addAudit(state, 'Item added', '${item.stockNo} - ${item.description}');
    } else {
      final index = state.items.indexWhere((row) => row.id == editingId);
      if (index < 0) throw InventoryException('Supply item not found.');
      state.items[index] = item;
      addAudit(state, 'Item updated', '${item.stockNo} - ${item.description}');
    }
    validate(state);
  }

  static void deleteItem(InventoryState state, String id) {
    final used = movements(state).any((row) => row.itemId == id) ||
        state.requests.any((row) => row.lines.any((line) => line.itemId == id));
    if (used) throw InventoryException('This supply already has records. Keep it and adjust stock through purchases or issuances.');
    final item = state.items.firstWhere((row) => row.id == id);
    state.items.removeWhere((row) => row.id == id);
    addAudit(state, 'Item removed', '${item.stockNo} - ${item.description}');
    validate(state);
  }

  static bool isRetiredDefaultOffice(Office office) =>
      office.id == 'office-programs' &&
      office.code == 'PPS' &&
      office.name == 'Planning and Programs Section';

  /// Keep any historical references intact, but do not offer the obsolete
  /// default office for new RIS requests.
  static bool retireObsoleteOffice(InventoryState state) {
    final index = state.offices.indexWhere(isRetiredDefaultOffice);
    if (index < 0) return false;
    final office = state.offices[index];
    final referenced = state.requests.any((row) => row.officeId == office.id) ||
        state.issuances.any((row) => row.officeId == office.id);
    if (referenced) {
      if (!office.active) return false;
      office.active = false;
      addAudit(state, 'Office archived', office.name);
    } else {
      state.offices.removeAt(index);
      addAudit(state, 'Obsolete office removed', office.name);
    }
    return true;
  }

  static void saveOffice(InventoryState state, Office office, {String? editingId}) {
    if (editingId == null) {
      state.offices.add(office);
      addAudit(state, 'Office added', office.name);
    } else {
      final index = state.offices.indexWhere((row) => row.id == editingId);
      if (index < 0) throw InventoryException('Office not found.');
      state.offices[index] = office;
      addAudit(state, 'Office updated', office.name);
    }
    validate(state);
  }

  static void savePurchase(InventoryState state, Purchase purchase, {String? editingId}) {
    if (editingId == null) {
      state.purchases.add(purchase);
      addAudit(state, 'Purchase recorded', '${purchase.reference} · ${purchase.lines.length} item(s)');
    } else {
      final index = state.purchases.indexWhere((row) => row.id == editingId);
      if (index < 0) throw InventoryException('Purchase not found.');
      purchase.id = editingId;
      purchase.createdAt = state.purchases[index].createdAt;
      state.purchases[index] = purchase;
      addAudit(state, 'Transaction updated', '${purchase.reference} · ${purchase.lines.length} item(s)');
    }
    validate(state);
  }

  static void saveRequest(InventoryState state, RisRequest request, {String? editingId}) {
    RisRequest? old;
    if (editingId != null) {
      old = state.requests.cast<RisRequest?>().firstWhere((row) => row?.id == editingId, orElse: () => null);
      if (old == null) throw InventoryException('RIS request not found.');
      final released = state.issuances.any((row) => row.requestId == old!.id && row.active);
      if (released && (request.reference != old.reference || request.officeId != old.officeId)) {
        throw InventoryException('Keep the RIS reference and office unchanged after a release has been recorded.');
      }
      request.id = old.id;
      request.createdAt = old.createdAt;
      request.legacy = false;
      request.active = true;
      final index = state.requests.indexWhere((row) => row.id == old!.id);
      state.requests[index] = request;
    } else {
      state.requests.add(request);
    }
    validate(state);
    addAudit(state, old == null ? 'RIS request recorded' : 'RIS request updated', '${request.reference} - requested quantities saved; stock unchanged.');
  }

  static void recordRelease(InventoryState state, String requestId, Issuance release, {String? editingId}) {
    final request = state.requests.cast<RisRequest?>().firstWhere((row) => row?.id == requestId, orElse: () => null);
    if (request == null || !request.active) throw InventoryException('Choose an active RIS request.');
    if (request.legacy) {
      throw InventoryException('Review and save the original requested quantities before recording another release.');
    }
    Issuance? old;
    if (editingId != null) {
      old = state.issuances.cast<Issuance?>().firstWhere((row) => row?.id == editingId, orElse: () => null);
      if (old == null || old.requestId != requestId || !old.active) {
        throw InventoryException('This release cannot be edited.');
      }
    }
    release.requestId = requestId;
    release.reference = request.reference;
    release.officeId = request.officeId;
    release.sequence = old?.sequence ?? (state.issuances.fold<int>(0, (maxSeq, row) => max(maxSeq, row.sequence)) + 1);
    release.createdAt = old?.createdAt ?? DateTime.now().toUtc().toIso8601String();
    release.active = true;
    release.lines = release.lines.where((line) => line.qty > 0).toList();
    if (old == null) {
      state.issuances.add(release);
    } else {
      release.id = old.id;
      final index = state.issuances.indexWhere((row) => row.id == old!.id);
      state.issuances[index] = release;
    }
    validate(state);
    addAudit(
      state,
      old == null ? 'Supplies released' : 'Release corrected',
      '${release.reference} - release ${release.sequence} - ${release.lines.length} item(s).',
    );
  }

  static void validate(InventoryState state, {String? today}) {
    final currentDay = today ?? todayIso();
    if (state.schema != schema) {
      throw InventoryException('This backup is not a supported NCSC inventory file.');
    }
    void unique(List<String> values, String label) {
      final seen = <String>{};
      for (final value in values) {
        final key = value.trim().toLowerCase();
        if (key.isEmpty || !seen.add(key)) {
          throw InventoryException('Each $label must be unique and filled in.');
        }
      }
    }

    bool textOk(String value, [int max = 200]) => value.trim().isNotEmpty && value.length <= max;
    bool dateOk(String value) => parseIsoDate(value) != null;

    unique(state.items.map((row) => row.id).toList(), 'item ID');
    unique(state.items.map((row) => row.stockNo).toList(), 'stock number');
    unique(state.offices.map((row) => row.id).toList(), 'office ID');
    unique(state.offices.map((row) => row.code).toList(), 'office code');
    unique(state.purchases.map((row) => row.id).toList(), 'purchase ID');
    unique(state.purchases.map((row) => row.reference).toList(), 'purchase reference');
    unique(state.requests.map((row) => row.id).toList(), 'RIS request ID');
    unique(state.requests.map((row) => row.reference).toList(), 'RIS reference');
    unique(state.issuances.map((row) => row.id).toList(), 'issuance ID');

    final itemIds = state.items.map((row) => row.id).toSet();
    final officeIds = state.offices.map((row) => row.id).toSet();

    for (final item in state.items) {
      if (!textOk(item.description) || !textOk(item.article) || !textOk(item.unit, 40) || !dateOk(item.openingDate) || item.openingQty < 0 || item.reorder < 0 || item.openingCost < 0) {
        throw InventoryException('An inventory item has invalid fields.');
      }
    }
    for (final office in state.offices) {
      if (!textOk(office.name) || !textOk(office.code, 30)) throw InventoryException('An office has invalid fields.');
    }

    for (final purchase in state.purchases) {
      if (!dateOk(purchase.date) || purchase.date.compareTo(currentDay) > 0 || purchase.lines.isEmpty) {
        throw InventoryException('Enter a valid transaction date and at least one item. Future dates are not allowed.');
      }
      if (!textOk(purchase.reference, 80) || !textOk(purchase.supplier)) {
        throw InventoryException('Fill in the purchase reference and supplier.');
      }
      _validateLines(state, purchase.lines, purchase.date, itemIds, requireCost: true);
    }

    for (final request in state.requests) {
      if (!textOk(request.reference, 80) || !dateOk(request.date) || request.date.compareTo(currentDay) > 0 || !officeIds.contains(request.officeId) || request.lines.isEmpty) {
        throw InventoryException('Enter a RIS reference, valid request date, requesting office and requested items.');
      }
      final seen = <String>{};
      for (final line in request.lines) {
        if (!itemIds.contains(line.itemId) || !seen.add(line.itemId) || line.qty <= 0) {
          throw InventoryException('Requested items must be unique, with positive whole-number quantities.');
        }
      }
      final releases = state.issuances.where((row) => row.requestId == request.id && row.active);
      if (!request.active && releases.isNotEmpty) {
        throw InventoryException('A voided RIS cannot have active releases.');
      }
      for (final line in request.lines) {
        final issued = releases.fold(0, (sum, release) => sum + release.lines.where((row) => row.itemId == line.itemId).fold(0, (inner, row) => inner + row.qty));
        if (issued > line.qty) {
          final item = state.items.firstWhere((row) => row.id == line.itemId);
          throw InventoryException('The total released for ${item.description} exceeds the requested quantity in ${request.reference}.');
        }
      }
    }

    for (final release in state.issuances) {
      if (!dateOk(release.date) || release.date.compareTo(currentDay) > 0 || release.lines.isEmpty) {
        throw InventoryException('Enter a valid release date and at least one item. Future dates are not allowed.');
      }
      final request = state.requests.cast<RisRequest?>().firstWhere((row) => row?.id == release.requestId, orElse: () => null);
      if (request == null || release.reference != request.reference || release.officeId != request.officeId || release.date.compareTo(request.date) < 0) {
        throw InventoryException('Each release must match its RIS reference, office and request date.');
      }
      if (release.lines.any((line) => request.lines.every((row) => row.itemId != line.itemId))) {
        throw InventoryException('A release contains an item not requested in its RIS.');
      }
      _validateLines(state, release.lines, release.date, itemIds, requireCost: false);
    }

    final running = {for (final item in state.items) item.id: item.openingQty};
    for (final movement in movements(state)) {
      running[movement.itemId] = (running[movement.itemId] ?? 0) + (movement.kind == 'purchase' ? movement.qty : -movement.qty);
      if ((running[movement.itemId] ?? 0) < 0) {
        final item = state.items.firstWhere((row) => row.id == movement.itemId);
        throw InventoryException('Insufficient stock for ${item.description} on ${formatDate(movement.date)}. This change would make the balance negative.');
      }
    }

    if (!textOk(state.settings.entity) || !textOk(state.settings.fundCluster, 40) || !textOk(state.account.name, 100)) {
      throw InventoryException('The organization or account details are incomplete.');
    }
    if (state.settings.assumptionDate.isNotEmpty && (!dateOk(state.settings.assumptionDate) || state.settings.assumptionDate.compareTo(currentDay) > 0)) {
      throw InventoryException('The assumption date cannot be in the future.');
    }
  }

  static void _validateLines(
    InventoryState state,
    List<ItemLine> lines,
    String date,
    Set<String> itemIds, {
    required bool requireCost,
  }) {
    final seen = <String>{};
    for (final line in lines) {
      if (!itemIds.contains(line.itemId) || !seen.add(line.itemId)) {
        throw InventoryException('Choose each item only once in a transaction.');
      }
      if (line.qty <= 0 || line.qty > 10000000) {
        throw InventoryException('Quantities must be positive whole numbers.');
      }
      final item = state.items.firstWhere((row) => row.id == line.itemId);
      if (item.openingQty > 0 && item.openingDate.compareTo(date) > 0) {
        throw InventoryException('A transaction cannot be dated before the item opening date.');
      }
      if (requireCost && (line.unitCost == null || line.unitCost! < 0 || line.unitCost! > 100000000)) {
        throw InventoryException('Enter a valid unit cost.');
      }
    }
  }

  static List<Map<String, dynamic>> rpciMonths(InventoryState state) {
    final purchases = state.purchases.where((row) => row.active).toList()..sort((a, b) => a.date.compareTo(b.date));
    if (purchases.isEmpty) return [];
    final first = parseIsoDate(purchases.first.date)!;
    final today = parseIsoDate(todayIso())!;
    final entries = <Map<String, dynamic>>[];
    for (var year = first.year; year <= today.year; year++) {
      for (var month = 1; month <= 12; month++) {
        final start = DateTime(year, month, 1);
        final end = DateTime(year, month + 1, 0);
        if (start.isAfter(today) || end.isBefore(DateTime(first.year, first.month, first.day))) continue;
        final asOf = end.isAfter(today) ? today : end;
        final asOfIso = isoDate(asOf);
        final itemCount = purchases
            .where((row) => row.date.compareTo(asOfIso) <= 0)
            .expand((row) => row.lines.map((line) => line.itemId))
            .toSet()
            .length;
        entries.add({
          'title': DateFormat('MMMM yyyy').format(start),
          'start': isoDate(start),
          'end': isoDate(end),
          'asOf': asOfIso,
          'itemCount': itemCount,
          'inProgress': end.isAfter(today),
        });
      }
    }
    entries.sort((a, b) => (b['asOf'] as String).compareTo(a['asOf'] as String));
    return entries;
  }

  static List<Map<String, dynamic>> rpciRows(InventoryState state, String asOf) {
    final seen = state.purchases
        .where((row) => row.active && row.date.compareTo(asOf) <= 0)
        .expand((row) => row.lines.map((line) => line.itemId))
        .toSet();
    final stock = balances(state, asOf: asOf);
    return [
      for (final item in state.items.where((row) => seen.contains(row.id)))
        {
          'item': item,
          'book': stock[item.id]!.qty,
          'unitValue': stock[item.id]!.latestPurchaseCost,
          'value': stock[item.id]!.qty * stock[item.id]!.latestPurchaseCost,
        },
    ];
  }
}
