import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../models/cashier_session.dart';

class CashierProvider with ChangeNotifier {
  final String baseUrl = 'https://api.cleobarbercoffee.id/api';
  
  CashierSession? _currentSession;
  bool _isLoading = false;
  String? _error;

  CashierSession? get currentSession => _currentSession;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get hasActiveSession => _currentSession != null && _currentSession!.isOpen;
  bool get isOutletLocked => hasActiveSession;

  // ==================== OPEN CASHIER ====================
  
  Future<CashierSession?> openCashier({
    required int outletId,
    required String outletName,
    required double openingCash,
    int? cashierId,
    String? cashierName,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final payload = {
        'outlet_id': outletId,
        'outlet_name': outletName,
        'opening_cash': openingCash,
        if (cashierId != null) 'cashier_id': cashierId,
        if (cashierName != null) 'cashier_name': cashierName,
        'open_time': DateTime.now().toIso8601String(),
        'status': 'open',
      };

      final response = await http.post(
        Uri.parse('$baseUrl/cashier-sessions'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode(payload),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = json.decode(response.body);
        if (data['success']) {
          _currentSession = CashierSession.fromJson(data['data']);
          await _saveSessionToLocal(_currentSession!);
          notifyListeners();
          return _currentSession;
        }
      }
      
      _error = 'Failed to open cashier';
      return null;
    } catch (e) {
      _error = e.toString();
      print('❌ Open cashier error: $e');
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ==================== CLOSE CASHIER ====================
  
  Future<bool> closeCashier({
    required double closingCash,
    required double totalSales,
    required int totalTransactions,
  }) async {
    if (_currentSession == null) {
      _error = 'No active session';
      return false;
    }

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final payload = {
        'closing_cash': closingCash,
        'close_time': DateTime.now().toIso8601String(),
        'total_sales': totalSales,
        'total_transactions': totalTransactions,
        'status': 'closed',
      };

      final response = await http.put(
        Uri.parse('$baseUrl/cashier-sessions/${_currentSession!.id}/close'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode(payload),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success']) {
          _currentSession = null;
          await _clearSessionFromLocal();
          notifyListeners();
          return true;
        }
      }
      
      _error = 'Failed to close cashier';
      return false;
    } catch (e) {
      _error = e.toString();
      print('❌ Close cashier error: $e');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ==================== LOAD SESSION ====================
  
  Future<void> loadSession() async {
    try {
      final session = await _getSessionFromLocal();
      if (session != null && session.isOpen) {
        _currentSession = session;
        notifyListeners();
      }
    } catch (e) {
      print('❌ Load session error: $e');
    }
  }

  // ==================== LOCAL STORAGE ====================
  
  Future<void> _saveSessionToLocal(CashierSession session) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('cashier_session', json.encode(session.toJson()));
  }

  Future<CashierSession?> _getSessionFromLocal() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString('cashier_session');
    if (jsonString != null) {
      try {
        return CashierSession.fromJson(json.decode(jsonString));
      } catch (e) {
        print('Error parsing session: $e');
        return null;
      }
    }
    return null;
  }

  Future<void> _clearSessionFromLocal() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('cashier_session');
  }

  // ==================== HELPERS ====================
  
  void clearError() {
    _error = null;
    notifyListeners();
  }

  Future<void> forceCloseSession() async {
    _currentSession = null;
    await _clearSessionFromLocal();
    notifyListeners();
  }
}