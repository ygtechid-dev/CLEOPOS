class CashierSession {
  final int? id;
  final int outletId;
  final String outletName;
  final int? cashierId;
  final String? cashierName;
  final double openingCash;
  final DateTime openTime;
  DateTime? closeTime;
  double? closingCash;
  double? totalSales;
  int? totalTransactions;
  String status;

  CashierSession({
    this.id,
    required this.outletId,
    required this.outletName,
    this.cashierId,
    this.cashierName,
    required this.openingCash,
    required this.openTime,
    this.closeTime,
    this.closingCash,
    this.totalSales,
    this.totalTransactions,
    this.status = 'open',
  });

  factory CashierSession.fromJson(Map<String, dynamic> json) {
    return CashierSession(
      id: json['id'],
      outletId: json['outlet_id'],
      outletName: json['outlet_name'] ?? '',
      cashierId: json['cashier_id'],
      cashierName: json['cashier_name'],
      openingCash: (json['opening_cash'] ?? 0).toDouble(),
      openTime: DateTime.parse(json['open_time']),
      closeTime: json['close_time'] != null ? DateTime.parse(json['close_time']) : null,
      closingCash: json['closing_cash']?.toDouble(),
      totalSales: json['total_sales']?.toDouble(),
      totalTransactions: json['total_transactions'],
      status: json['status'] ?? 'open',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'outlet_id': outletId,
      'outlet_name': outletName,
      if (cashierId != null) 'cashier_id': cashierId,
      if (cashierName != null) 'cashier_name': cashierName,
      'opening_cash': openingCash,
      'open_time': openTime.toIso8601String(),
      if (closeTime != null) 'close_time': closeTime!.toIso8601String(),
      if (closingCash != null) 'closing_cash': closingCash,
      if (totalSales != null) 'total_sales': totalSales,
      if (totalTransactions != null) 'total_transactions': totalTransactions,
      'status': status,
    };
  }

  bool get isOpen => status == 'open';
  bool get isClosed => status == 'closed';
}