import 'package:flutter/material.dart';

enum ServiceType { cafe, barber }

class ServiceTypeProvider with ChangeNotifier {
  ServiceType _selectedType = ServiceType.cafe;

  ServiceType get selectedType => _selectedType;
  bool get isCafe => _selectedType == ServiceType.cafe;
  bool get isBarber => _selectedType == ServiceType.barber;

  String get selectedTypeString => _selectedType == ServiceType.cafe ? 'Cafe' : 'Barber';

  void selectCafe() {
    _selectedType = ServiceType.cafe;
    notifyListeners();
  }

  void selectBarber() {
    _selectedType = ServiceType.barber;
    notifyListeners();
  }

  void toggleServiceType() {
    _selectedType = _selectedType == ServiceType.cafe 
        ? ServiceType.barber 
        : ServiceType.cafe;
    notifyListeners();
  }
}