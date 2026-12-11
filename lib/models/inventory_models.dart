class InventoryException implements Exception {
  InventoryException(this.message);
  final String message;

  @override
  String toString() => message;
}

class SupplyItem {
  SupplyItem({
    required this.id,
    required this.stockNo,
    required this.article,
    required this.description,
    required this.unit,
    required this.reorder,
    required this.openingQty,
    required this.openingCost,
    required this.openingDate,
  });

  String id;
  String stockNo;
  String article;
  String description;
  String unit;
  int reorder;
  int openingQty;
  double openingCost;
  String openingDate;

  SupplyItem copy() => SupplyItem(
        id: id,
        stockNo: stockNo,
        article: article,
        description: description,
        unit: unit,
        reorder: reorder,
        openingQty: openingQty,
        openingCost: openingCost,
        openingDate: openingDate,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'stockNo': stockNo,
        'article': article,
        'description': description,
        'unit': unit,
        'reorder': reorder,
        'openingQty': openingQty,
        'openingCost': openingCost,
        'openingDate': openingDate,
      };

  factory SupplyItem.fromJson(Map<String, dynamic> json) => SupplyItem(
        id: _string(json['id']),
        stockNo: _string(json['stockNo']),
        article: _string(json['article']),
        description: _string(json['description']),
        unit: _string(json['unit']),
        reorder: _int(json['reorder']),
        openingQty: _int(json['openingQty']),
        openingCost: _double(json['openingCost']),
        openingDate: _string(json['openingDate']),
      );
}

class Office {
  Office({
    required this.id,
    required this.code,
    required this.name,
    required this.contact,
    required this.active,
  });

  String id;
  String code;
  String name;
  String contact;
  bool active;

  Map<String, dynamic> toJson() => {
        'id': id,
        'code': code,
        'name': name,
        'contact': contact,
        'active': active,
      };

  factory Office.fromJson(Map<String, dynamic> json) => Office(
        id: _string(json['id']),
        code: _string(json['code']),
        name: _string(json['name']),
        contact: _string(json['contact']),
        active: json['active'] != false,
      );
}

class ItemLine {
  ItemLine({required this.itemId, required this.qty, this.unitCost});

  String itemId;
  int qty;
  double? unitCost;

  Map<String, dynamic> toJson({bool includeCost = true}) => {
        'itemId': itemId,
        'qty': qty,
        if (includeCost && unitCost != null) 'unitCost': unitCost,
      };

  factory ItemLine.fromJson(Map<String, dynamic> json) => ItemLine(
        itemId: _string(json['itemId']),
        qty: _int(json['qty']),
        unitCost: json['unitCost'] == null ? null : _double(json['unitCost']),
      );
}

class Purchase {
  Purchase({
    required this.id,
    required this.reference,
    required this.date,
    required this.supplier,
    required this.invoice,
    required this.notes,
    required this.createdAt,
    required this.active,
    required this.lines,
    this.sequence = 0,
  });

  String id;
  String reference;
  String date;
  String supplier;
  String invoice;
  String notes;
  String createdAt;
  bool active;
  int sequence;
  List<ItemLine> lines;

  Map<String, dynamic> toJson() => {
        'id': id,
        'reference': reference,
        'date': date,
        'supplier': supplier,
        'invoice': invoice,
        'notes': notes,
        'createdAt': createdAt,
        'active': active,
        'sequence': sequence,
        'lines': lines.map((line) => line.toJson()).toList(),
      };

  factory Purchase.fromJson(Map<String, dynamic> json) => Purchase(
        id: _string(json['id']),
        reference: _string(json['reference']),
        date: _string(json['date']),
        supplier: _string(json['supplier']),
        invoice: _string(json['invoice']),
        notes: _string(json['notes']),
        createdAt: _string(json['createdAt']),
        active: json['active'] != false,
        sequence: _int(json['sequence']),
        lines: _lines(json['lines']),
      );
}

class RisRequest {
  RisRequest({
    required this.id,
    required this.reference,
    required this.date,
    required this.officeId,
    required this.createdAt,
    required this.active,
    required this.legacy,
    required this.lines,
  });

  String id;
  String reference;
  String date;
  String officeId;
  String createdAt;
  bool active;
  bool legacy;
  List<ItemLine> lines;

  Map<String, dynamic> toJson() => {
        'id': id,
        'reference': reference,
        'date': date,
        'officeId': officeId,
        'createdAt': createdAt,
        'active': active,
        'legacy': legacy,
        'lines': lines.map((line) => line.toJson(includeCost: false)).toList(),
      };

  factory RisRequest.fromJson(Map<String, dynamic> json) => RisRequest(
        id: _string(json['id']),
        reference: _string(json['reference']),
        date: _string(json['date']),
        officeId: _string(json['officeId']),
        createdAt: _string(json['createdAt']),
        active: json['active'] != false,
        legacy: json['legacy'] == true,
        lines: _lines(json['lines']),
      );
}

class Issuance {
  Issuance({
    required this.id,
    required this.requestId,
    required this.reference,
    required this.officeId,
    required this.date,
    required this.receivedBy,
    required this.purpose,
    required this.notes,
    required this.createdAt,
    required this.sequence,
    required this.active,
    required this.lines,
  });

  String id;
  String requestId;
  String reference;
  String officeId;
  String date;
  String receivedBy;
  String purpose;
  String notes;
  String createdAt;
  int sequence;
  bool active;
  List<ItemLine> lines;

  Map<String, dynamic> toJson() => {
        'id': id,
        'requestId': requestId,
        'reference': reference,
        'officeId': officeId,
        'date': date,
        'receivedBy': receivedBy,
        'purpose': purpose,
        'notes': notes,
        'createdAt': createdAt,
        'sequence': sequence,
        'active': active,
        'lines': lines.map((line) => line.toJson(includeCost: false)).toList(),
      };

  factory Issuance.fromJson(Map<String, dynamic> json) => Issuance(
        id: _string(json['id']),
        reference: _string(json['reference']),
        requestId: _string(json['requestId']),
        officeId: _string(json['officeId']),
        date: _string(json['date']),
        receivedBy: _string(json['receivedBy']),
        purpose: _string(json['purpose']),
        notes: _string(json['notes']),
        createdAt: _string(json['createdAt']),
        sequence: _int(json['sequence']),
        active: json['active'] != false,
        lines: _lines(json['lines']),
      );
}

class AuditEntry {
  AuditEntry({
    required this.id,
    required this.at,
    required this.action,
    required this.details,
    required this.user,
  });

  String id;
  String at;
  String action;
  String details;
  String user;

  Map<String, dynamic> toJson() => {
        'id': id,
        'at': at,
        'action': action,
        'details': details,
        'user': user,
      };

  factory AuditEntry.fromJson(Map<String, dynamic> json) => AuditEntry(
        id: _string(json['id']),
        at: _string(json['at']),
        action: _string(json['action']),
        details: _string(json['details']),
        user: _string(json['user']),
      );
}

class AccountProfile {
  AccountProfile({
    required this.name,
    required this.email,
    required this.designation,
  });

  String name;
  String email;
  String designation;

  Map<String, dynamic> toJson() => {
        'name': name,
        'email': email,
        'designation': designation,
      };

  factory AccountProfile.fromJson(Map<String, dynamic> json) => AccountProfile(
        name: _string(json['name']),
        email: _string(json['email']),
        designation: _string(json['designation']),
      );
}

class OrgSettings {
  OrgSettings({
    required this.entity,
    required this.fundCluster,
    required this.inventoryType,
    required this.accountableOfficer,
    required this.designation,
    required this.assumptionDate,
    required this.committee,
    required this.head,
    required this.coa,
    required this.compact,
  });

  String entity;
  String fundCluster;
  String inventoryType;
  String accountableOfficer;
  String designation;
  String assumptionDate;
  String committee;
  String head;
  String coa;
  bool compact;

  Map<String, dynamic> toJson() => {
        'entity': entity,
        'fundCluster': fundCluster,
        'inventoryType': inventoryType,
        'accountableOfficer': accountableOfficer,
        'designation': designation,
        'assumptionDate': assumptionDate,
        'committee': committee,
        'head': head,
        'coa': coa,
        'compact': compact,
      };

  factory OrgSettings.fromJson(Map<String, dynamic> json) => OrgSettings(
        entity: _string(json['entity']),
        fundCluster: _string(json['fundCluster']),
        inventoryType: _string(json['inventoryType']),
        accountableOfficer: _string(json['accountableOfficer']),
        designation: _string(json['designation']),
        assumptionDate: _string(json['assumptionDate']),
        committee: _string(json['committee']),
        head: _string(json['head']),
        coa: _string(json['coa']),
        compact: json['compact'] == true,
      );
}

class StockBalance {
  StockBalance({required this.qty, required this.cost, this.latestPurchaseCost = 0});

  int qty;
  // Moving weighted average remains the basis of the dashboard valuation.
  double cost;
  double latestPurchaseCost;
  double get value => qty * cost;
}

class StockMovement {
  StockMovement({
    required this.itemId,
    required this.qty,
    required this.date,
    required this.reference,
    required this.kind,
    required this.createdAt,
    required this.transactionId,
    required this.sequence,
    this.unitCost,
    this.supplier,
    this.officeId,
    this.requestId,
  });

  String itemId;
  int qty;
  double? unitCost;
  String date;
  String reference;
  String kind;
  String createdAt;
  String transactionId;
  int sequence;
  String? supplier;
  String? officeId;
  String? requestId;
}

class RequestProgress {
  RequestProgress({
    required this.item,
    required this.requested,
    required this.issued,
  });

  SupplyItem item;
  int requested;
  int issued;
  int get remaining => requested - issued;
}

class InventoryState {
  InventoryState({
    required this.schema,
    required this.items,
    required this.offices,
    required this.purchases,
    required this.requests,
    required this.issuances,
    required this.reports,
    required this.audit,
    required this.account,
    required this.settings,
    required this.lastBackup,
  });

  int schema;
  List<SupplyItem> items;
  List<Office> offices;
  List<Purchase> purchases;
  List<RisRequest> requests;
  List<Issuance> issuances;
  List<Map<String, dynamic>> reports;
  List<AuditEntry> audit;
  AccountProfile account;
  OrgSettings settings;
  String? lastBackup;

  Map<String, dynamic> toJson() => {
        'schema': schema,
        'items': items.map((row) => row.toJson()).toList(),
        'offices': offices.map((row) => row.toJson()).toList(),
        'purchases': purchases.map((row) => row.toJson()).toList(),
        'requests': requests.map((row) => row.toJson()).toList(),
        'issuances': issuances.map((row) => row.toJson()).toList(),
        'reports': reports,
        'audit': audit.map((row) => row.toJson()).toList(),
        'account': account.toJson(),
        'settings': settings.toJson(),
        'lastBackup': lastBackup,
      };

  factory InventoryState.fromJson(Map<String, dynamic> json) {
    final schema = _int(json['schema']);
    if (schema != 3 && schema != 4) {
      throw InventoryException('This backup is not a supported NCSC inventory file.');
    }
    return InventoryState(
      schema: schema,
      items: _maps(json['items']).map(SupplyItem.fromJson).toList(),
      offices: _maps(json['offices']).map(Office.fromJson).toList(),
      purchases: _maps(json['purchases']).map(Purchase.fromJson).toList(),
      requests: _maps(json['requests']).map(RisRequest.fromJson).toList(),
      issuances: _maps(json['issuances']).map(Issuance.fromJson).toList(),
      reports: _maps(json['reports']),
      audit: _maps(json['audit']).map(AuditEntry.fromJson).toList(),
      account: AccountProfile.fromJson(_map(json['account'])),
      settings: OrgSettings.fromJson(_map(json['settings'])),
      lastBackup: json['lastBackup'] == null ? null : _string(json['lastBackup']),
    );
  }
}

List<Map<String, dynamic>> _maps(dynamic value) {
  if (value is! List) return [];
  return value.map((row) => _map(row)).toList();
}

Map<String, dynamic> _map(dynamic value) {
  if (value is Map) {
    return value.map((key, item) => MapEntry(key.toString(), _jsonish(item)));
  }
  return {};
}

dynamic _jsonish(dynamic value) {
  if (value is Map) {
    return value.map((key, item) => MapEntry(key.toString(), _jsonish(item)));
  }
  if (value is List) return value.map(_jsonish).toList();
  return value;
}

List<ItemLine> _lines(dynamic value) => _maps(value).map(ItemLine.fromJson).toList();

String _string(dynamic value) => value?.toString() ?? '';

int _int(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? 0;
}

double _double(dynamic value) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? 0;
}
