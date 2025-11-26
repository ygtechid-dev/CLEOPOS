import '../models/transaction.dart';
import 'api_service.dart';
import 'dart:convert';

class TransactionService {
  // Create new transaction
  static Future<Map<String, dynamic>?> createTransaction(
    Transaction transaction,
  ) async {
    try {
      // 🔍 DEBUG: Print data sebelum dikirim
      final jsonData = transaction.toJson();
      print('🚀 === TRANSACTION SERVICE ===');
      print('📤 Sending to API:');
      print('   user_qr_code: ${jsonData['user_qr_code']}');
      print('   outlet_id: ${jsonData['outlet_id']}');
      print('   service_type: ${jsonData['service_type']}');
      print('   total_amount: ${jsonData['total_amount']}');
      print('   items count: ${jsonData['items']?.length}');
      print('📦 Full JSON: ${jsonEncode(jsonData)}');
      
      final response = await ApiService.post(
        '/transactions',
        jsonData,
      );
      
      print('📥 API Response received:');
      print('   success: ${response['success']}');
      print('   data: ${response['data']}');
      
      if (response['success'] == true) {
        print('✅ Transaction created successfully!');
        return response;
      }
      
      print('⚠️ Transaction creation failed (success != true)');
      return null;
    } catch (e, stackTrace) {
      print('❌❌❌ CRITICAL ERROR in TransactionService ❌❌❌');
      print('Error: $e');
      print('Stack trace:');
      print(stackTrace);
      return null;
    }
  }

  // Get transactions (for history)
  static Future<List<dynamic>> getTransactions({
    String? statusBayar,
    int? cabangId,
    String? serviceType,
  }) async {
    try {
      String endpoint = '/transactions?';
      
      if (statusBayar != null) endpoint += 'status_bayar=$statusBayar&';
      if (cabangId != null) endpoint += 'cabang_id=$cabangId&';
      if (serviceType != null) endpoint += 'service_type=$serviceType&';
      
      final response = await ApiService.get(endpoint);
      
      if (response['success'] == true && response['data'] != null) {
        return response['data'];
      }
      
      return [];
    } catch (e) {
      print('❌ Error getting transactions: $e');
      return [];
    }
  }

  // Get transaction by ID
  static Future<Map<String, dynamic>?> getTransactionById(String id) async {
    try {
      final response = await ApiService.get('/transactions/$id');
      
      if (response['success'] == true && response['data'] != null) {
        return response['data'];
      }
      
      return null;
    } catch (e) {
      print('❌ Error getting transaction: $e');
      return null;
    }
  }
}