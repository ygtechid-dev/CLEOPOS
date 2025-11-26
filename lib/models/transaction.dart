// lib/models/transaction.dart
class Transaction {
  final String? id;
  final String? userId;
  final String? userQrCode;
  final int outletId;
  final String serviceType;
  final int? capsterId;
  final String metodeServing;
  final String noMeja;
  final String metodeBayar;
  final double subtotal;
  final double discountPercentage;
  final double discountAmount;
  final double totalAmount;
  final bool statusBayar;
  final String? notes;
  final List<TransactionItemRequest> items;

  Transaction({
    this.id,
    this.userId,
    this.userQrCode,
    required this.outletId,
    required this.serviceType,
    this.capsterId,
    this.metodeServing = 'Dine In',
    this.noMeja = 'N/A',
    required this.metodeBayar,
    required this.subtotal,
    this.discountPercentage = 0,
    this.discountAmount = 0,
    required this.totalAmount,
    this.statusBayar = false,
    this.notes,
    required this.items,
  }) {
    // 🔍 DEBUG: Print saat object dibuat
    print('🏗️ === TRANSACTION OBJECT CREATED ===');
    print('   userQrCode: $userQrCode');
    print('   userId: $userId');
    print('   outletId: $outletId');
    print('   serviceType: $serviceType');
    print('   totalAmount: $totalAmount');
  }

  Map<String, dynamic> toJson() {
    double safe(double? val) {
      if (val == null || val.isNaN) return 0;
      return val;
    }

    final json = {
      'user_id': userId,
      'user_qr_code': userQrCode,
      'outlet_id': outletId,
      'service_type': serviceType,
      'capster_id': capsterId,
      'metode_serving': metodeServing,
      'no_meja': noMeja,
      'metode_bayar': metodeBayar,
      'subtotal': safe(subtotal),
      'discount_percentage': safe(discountPercentage),
      'discount_amount': safe(discountAmount),
      'total_amount': safe(totalAmount),
      'status_bayar': statusBayar,
      'notes': notes ?? '',
      'items': items.map((item) => item.toJson()).toList(),
    };

    // 🔍 DEBUG: Print hasil toJson()
    print('📋 === TRANSACTION.toJson() ===');
    print('   user_qr_code in JSON: ${json['user_qr_code']}');
    print('   user_id in JSON: ${json['user_id']}');
    print('   outlet_id in JSON: ${json['outlet_id']}');
    
    return json;
  }

  String get formattedTotal {
    return 'Rp ${totalAmount.toStringAsFixed(0).replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]}.',
    )}';
  }

  String get formattedSubtotal {
    return 'Rp ${subtotal.toStringAsFixed(0).replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]}.',
    )}';
  }
}

class TransactionItemRequest {
  final int inventoryId;
  final int quantity;

  TransactionItemRequest({
    required this.inventoryId,
    required this.quantity,
  });

  Map<String, dynamic> toJson() {
    return {
      'inventory_id': inventoryId,
      'quantity': quantity,
    };
  }
}