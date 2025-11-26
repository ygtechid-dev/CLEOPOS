// File: lib/providers/draft_provider.dart

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class DraftProvider with ChangeNotifier {
  final String baseUrl = 'https://api.cleobarbercoffee.id/api';
  
  List<DraftTransaction> _drafts = [];
  bool _isLoading = false;
  String? _error;

  List<DraftTransaction> get drafts => _drafts;
  bool get isLoading => _isLoading;
  String? get error => _error;
  int get draftCount => _drafts.length;

  // ==================== LOAD DRAFTS ====================
  
  /// Load all drafts for specific outlet/cashier
  Future<void> loadDrafts({int? outletId, int? cashierId}) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      String url = '$baseUrl/draft-transactions';
      final queryParams = <String>[];
      
      if (outletId != null) queryParams.add('outlet_id=$outletId');
      if (cashierId != null) queryParams.add('cashier_id=$cashierId');
      
      if (queryParams.isNotEmpty) {
        url += '?${queryParams.join('&')}';
      }

      final response = await http.get(Uri.parse(url));
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success']) {
          _drafts = (data['data'] as List)
              .map((json) => DraftTransaction.fromJson(json))
              .toList();
        }
      } else {
        _error = 'Failed to load drafts';
      }
    } catch (e) {
      _error = e.toString();
      print('❌ Load drafts error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ==================== SAVE DRAFT ====================
  
  /// Save cart as draft (create new or update existing)
  Future<DraftTransaction?> saveDraft({
    int? draftId, // For updating existing draft
    required int outletId,
    String? outletName,
    int? cashierId,
    String? cashierName,
    String? customerName,
    required String serviceType,
    int? capsterId,
    String? capsterName,
    required List<DraftItem> items,
    String? metodeServing,
    String? noMeja,
    String? notes,
    required double subtotal,
    double discountPercentage = 0,
    double discountAmount = 0,
    required double totalAmount,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final payload = {
        if (draftId != null) 'draft_id': draftId,
        'outlet_id': outletId,
        if (outletName != null) 'outlet_name': outletName,
        if (cashierId != null) 'cashier_id': cashierId,
        if (cashierName != null) 'cashier_name': cashierName,
        if (customerName != null && customerName.isNotEmpty) 
          'customer_name': customerName,
        'service_type': serviceType,
        if (capsterId != null) 'capster_id': capsterId,
        if (capsterName != null) 'capster_name': capsterName,
        'items': items.map((item) => item.toJson()).toList(),
        'metode_serving': metodeServing ?? 'Dine In',
        'no_meja': noMeja ?? 'N/A',
        if (notes != null && notes.isNotEmpty) 'notes': notes,
        'subtotal': subtotal,
        'discount_percentage': discountPercentage,
        'discount_amount': discountAmount,
        'total_amount': totalAmount,
      };

      final response = await http.post(
        Uri.parse('$baseUrl/draft-transactions'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode(payload),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = json.decode(response.body);
        if (data['success']) {
          final draft = DraftTransaction.fromJson(data['data']);
          
          // Update local list
          final index = _drafts.indexWhere((d) => d.id == draft.id);
          if (index != -1) {
            _drafts[index] = draft;
          } else {
            _drafts.insert(0, draft);
          }
          
          notifyListeners();
          return draft;
        }
      }
      
      _error = 'Failed to save draft';
      return null;
    } catch (e) {
      _error = e.toString();
      print('❌ Save draft error: $e');
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ==================== CHECKOUT DRAFT ====================
  
  /// Convert draft to real transaction
  Future<Map<String, dynamic>?> checkoutDraft({
    required int draftId,
    int? userId,
    String? userQrCode,
    required String metodeBayar,
    double? paymentAmount,
    double? changeAmount,
    String? notes,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final payload = {
        if (userId != null) 'user_id': userId,
        if (userQrCode != null) 'user_qr_code': userQrCode,
        'metode_bayar': metodeBayar,
        if (paymentAmount != null) 'payment_amount': paymentAmount,
        if (changeAmount != null) 'change_amount': changeAmount,
        if (notes != null) 'notes': notes,
      };

      final response = await http.post(
        Uri.parse('$baseUrl/draft-transactions/$draftId/checkout'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode(payload),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success']) {
          // Remove from drafts list
          _drafts.removeWhere((d) => d.id == draftId);
          notifyListeners();
          return data['data'];
        }
      }
      
      _error = 'Checkout failed';
      return null;
    } catch (e) {
      _error = e.toString();
      print('❌ Checkout draft error: $e');
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ==================== DELETE DRAFT ====================
  
  /// Delete a draft
  Future<bool> deleteDraft(int draftId) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/draft-transactions/$draftId'),
      );

      if (response.statusCode == 200) {
        _drafts.removeWhere((d) => d.id == draftId);
        notifyListeners();
        return true;
      }
      return false;
    } catch (e) {
      _error = e.toString();
      print('❌ Delete draft error: $e');
      return false;
    }
  }

  // ==================== HELPERS ====================
  
  /// Clear error message
  void clearError() {
    _error = null;
    notifyListeners();
  }

  /// Refresh drafts
  Future<void> refresh({int? outletId}) async {
    await loadDrafts(outletId: outletId);
  }
}

// ==================== MODELS ====================

class DraftTransaction {
  final int id;
  final int outletId;
  final String? outletName;
  final int? cashierId;
  final String? cashierName;
  final String? customerName;
  final String serviceType;
  final int? capsterId;
  final String? capsterName;
  final String metodeServing;
  final String noMeja;
  final double subtotal;
  final double discountPercentage;
  final double discountAmount;
  final double totalAmount;
  final String? notes;
  final String status;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<DraftItem> items;

  DraftTransaction({
    required this.id,
    required this.outletId,
    this.outletName,
    this.cashierId,
    this.cashierName,
    this.customerName,
    required this.serviceType,
    this.capsterId,
    this.capsterName,
    required this.metodeServing,
    required this.noMeja,
    required this.subtotal,
    required this.discountPercentage,
    required this.discountAmount,
    required this.totalAmount,
    this.notes,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    required this.items,
  });

  factory DraftTransaction.fromJson(Map<String, dynamic> json) {
    return DraftTransaction(
      id: json['id'],
      outletId: json['outlet_id'],
      outletName: json['outlet_name'],
      cashierId: json['cashier_id'],
      cashierName: json['cashier_name'],
      customerName: json['customer_name'],
      serviceType: json['service_type'] ?? 'Cafe',
      capsterId: json['capster_id'],
      capsterName: json['capster_name'],
      metodeServing: json['metode_serving'] ?? 'Dine In',
      noMeja: json['no_meja'] ?? 'N/A',
      subtotal: (json['subtotal'] ?? 0).toDouble(),
      discountPercentage: (json['discount_percentage'] ?? 0).toDouble(),
      discountAmount: (json['discount_amount'] ?? 0).toDouble(),
      totalAmount: (json['total_amount'] ?? 0).toDouble(),
      notes: json['notes'],
      status: json['status'] ?? 'draft',
      createdAt: DateTime.parse(json['created_at']),
      updatedAt: DateTime.parse(json['updated_at']),
      items: (json['draft_items'] as List?)
              ?.map((item) => DraftItem.fromJson(item))
              .toList() ?? [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'outlet_id': outletId,
      'outlet_name': outletName,
      'cashier_id': cashierId,
      'cashier_name': cashierName,
      'customer_name': customerName,
      'service_type': serviceType,
      'capster_id': capsterId,
      'capster_name': capsterName,
      'metode_serving': metodeServing,
      'no_meja': noMeja,
      'subtotal': subtotal,
      'discount_percentage': discountPercentage,
      'discount_amount': discountAmount,
      'total_amount': totalAmount,
      'notes': notes,
      'status': status,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      'draft_items': items.map((item) => item.toJson()).toList(),
    };
  }
}

class DraftItem {
  final int? id;
  final int inventoryId;
  final String itemName;
  final String itemType;
  final int quantity;
  final double unitPrice;
  final double subtotal;

  DraftItem({
    this.id,
    required this.inventoryId,
    required this.itemName,
    required this.itemType,
    required this.quantity,
    required this.unitPrice,
    required this.subtotal,
  });

  factory DraftItem.fromJson(Map<String, dynamic> json) {
    return DraftItem(
      id: json['id'],
      inventoryId: json['inventory_id'],
      itemName: json['item_name'],
      itemType: json['item_type'],
      quantity: json['quantity'],
      unitPrice: (json['unit_price'] ?? 0).toDouble(),
      subtotal: (json['subtotal'] ?? 0).toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'inventory_id': inventoryId,
      'item_name': itemName,
      'item_type': itemType,
      'quantity': quantity,
      'unit_price': unitPrice,
      'subtotal': subtotal,
    };
  }
}