import 'package:flutter/material.dart';
import '../models/barber_service.dart';
import '../models/capster.dart';
import '../services/barber_service.dart' as barber_api;
import '../services/capster_service.dart';

class BarberProvider with ChangeNotifier {
  List<BarberService> _services = [];
  List<Capster> _capsters = [];
  Capster? _selectedCapster;
  bool _isLoading = false;
  String? _error;

  // Getters
  List<BarberService> get services => _services;
  List<Capster> get capsters => _capsters;
  Capster? get selectedCapster => _selectedCapster;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get hasSelectedCapster => _selectedCapster != null;

  // Load barber services
  Future<void> loadServices() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _services = await barber_api.BarberServiceApi.getBarberServices();
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = 'Failed to load services: $e';
      _isLoading = false;
      notifyListeners();
    }
  }

  // Load capsters by outlet
  Future<void> loadCapstersByOutlet(int outletId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _capsters = await CapsterService.getCapstersByOutlet(outletId);
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = 'Failed to load capsters: $e';
      _isLoading = false;
      notifyListeners();
    }
  }

  // Select capster
  void selectCapster(Capster capster) {
    _selectedCapster = capster;
    notifyListeners();
  }

  // Clear capster selection
  void clearCapsterSelection() {
    _selectedCapster = null;
    notifyListeners();
  }

  // Get services grouped by category
  Map<String, List<BarberService>> get servicesGrouped {
    final Map<String, List<BarberService>> grouped = {};

    for (var service in _services) {
      final category = service.category ?? 'Other';
      if (!grouped.containsKey(category)) {
        grouped[category] = [];
      }
      grouped[category]!.add(service);
    }

    return grouped;
  }

  // Get categories
  List<String> get categories {
    return servicesGrouped.keys.toList();
  }
}