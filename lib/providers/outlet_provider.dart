import 'package:flutter/material.dart';
import '../models/outlet.dart';
import '../services/outlet_service.dart';

class OutletProvider with ChangeNotifier {
  List<Outlet> _outlets = [];
  Outlet? _selectedOutlet;
  bool _isLoading = false;
  String? _error;

  // Getters
  List<Outlet> get outlets => _outlets;
  Outlet? get selectedOutlet => _selectedOutlet;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get hasSelectedOutlet => _selectedOutlet != null;

  // Load all outlets
  Future<void> loadOutlets() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _outlets = await OutletService.getAllOutlets();
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = 'Failed to load outlets: $e';
      _isLoading = false;
      notifyListeners();
    }
  }

  // Select outlet
  void selectOutlet(Outlet outlet) {
    _selectedOutlet = outlet;
    notifyListeners();
  }

  // Clear selection
  void clearSelection() {
    _selectedOutlet = null;
    notifyListeners();
  }

  // Get outlet by ID
  Outlet? getOutletById(int id) {
    try {
      return _outlets.firstWhere((outlet) => outlet.id == id);
    } catch (e) {
      return null;
    }
  }
}