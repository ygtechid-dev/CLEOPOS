import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/printer_setting.dart';

class PrinterSettingProvider extends ChangeNotifier {
  static const String _kasirKey = 'kasirPrinterSetting';
  static const String _dapurKey = 'dapurPrinterSetting';

  PrinterSetting? _kasirPrinter;
  PrinterSetting? _dapurPrinter;
  bool _isLoading = true;

  PrinterSetting? get kasirPrinter => _kasirPrinter;
  PrinterSetting? get dapurPrinter => _dapurPrinter;
  bool get isLoading => _isLoading;

  PrinterSettingProvider() {
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    _isLoading = true;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    
    _kasirPrinter = PrinterSetting.decode(prefs.getString(_kasirKey));
    _dapurPrinter = PrinterSetting.decode(prefs.getString(_dapurKey));

    _isLoading = false;
    notifyListeners();
    print('✅ Printer Settings Loaded: Kasir=${_kasirPrinter}, Dapur=${_dapurPrinter}');
  }

  Future<void> saveKasirPrinter(PrinterSetting setting) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kasirKey, PrinterSetting.encode(setting));
    _kasirPrinter = setting;
    notifyListeners();
  }

  Future<void> saveDapurPrinter(PrinterSetting setting) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_dapurKey, PrinterSetting.encode(setting));
    _dapurPrinter = setting;
    notifyListeners();
  }
  
  // Untuk menghapus setting (opsional, tapi berguna)
  Future<void> clearSettings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kasirKey);
    await prefs.remove(_dapurKey);
    _kasirPrinter = null;
    _dapurPrinter = null;
    notifyListeners();
  }
}