import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PrinterService {
  static const String _kasirKey = 'kasir_printer_data';
  static const String _dapurKey = 'dapur_printer_data';
  static const String _barKey = 'bar_printer_data'; // ✅ TAMBAH

  // --- Utility untuk Simpan/Muat Data Printer ---

  static Future<Map<String, String>?> _loadPrinterData(String type) async {
    final prefs = await SharedPreferences.getInstance();
    final key = type == 'kasir' 
        ? _kasirKey 
        : type == 'dapur' 
            ? _dapurKey 
            : _barKey; // ✅ TAMBAH
    
    final jsonString = prefs.getString(key);
    if (jsonString != null) {
      try {
        return Map<String, String>.from(json.decode(jsonString));
      } catch (e) {
        print('Error decoding printer data for $type: $e');
        return null;
      }
    }
    return null;
  }

  static Future<void> _savePrinterData(String type, BluetoothInfo device) async {
    final prefs = await SharedPreferences.getInstance();
    final key = type == 'kasir' 
        ? _kasirKey 
        : type == 'dapur' 
            ? _dapurKey 
            : _barKey; // ✅ TAMBAH
    
    final data = {
      'name': device.name,
      'address': device.macAdress,
    };
    await prefs.setString(key, json.encode(data));
  }
  
  // ---------------------------------------------

  /// Pilih printer Bluetooth dan simpan ke SharedPreferences
  static Future<String?> selectPrinter(
    BuildContext context, {
    required String printerType,
  }) async {
    try {
      final List<BluetoothInfo> devices = await PrintBluetoothThermal.pairedBluetooths;

      if (devices.isEmpty) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('❌ No paired printers found. Please pair your printer in Bluetooth settings first.'),
              duration: Duration(seconds: 4),
              backgroundColor: Colors.red,
            ),
          );
        }
        return null;
      }

      final selectedDevice = await showDialog<BluetoothInfo>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('Select Printer ${printerType.toUpperCase()}'),
          content: SizedBox(
            width: 300,
            height: 400,
            child: ListView.builder(
              itemCount: devices.length,
              itemBuilder: (context, index) {
                final device = devices[index];
                return ListTile(
                  leading: const Icon(Icons.print, color: Color(0xFF1E3A8A)),
                  title: Text(device.name),
                  subtitle: Text(device.macAdress),
                  onTap: () => Navigator.pop(context, device),
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
          ],
        ),
      );

      if (selectedDevice != null) {
        await _savePrinterData(printerType, selectedDevice);
        
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('✅ Printer ${printerType.toUpperCase()} set to ${selectedDevice.name}'),
              backgroundColor: Colors.green,
            ),
          );
        }
        return selectedDevice.name;
      }
    } catch (e) {
      print('❌ Error selecting printer: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }

    return null;
  }

  /// Print Test
  static Future<bool> testPrint(BuildContext context, String printerType) async {
    final printerData = await _loadPrinterData(printerType);
    if (printerData == null || printerData['address'] == null) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Printer $printerType not configured!'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return false;
    }

    try {
      final connected = await PrintBluetoothThermal.connect(macPrinterAddress: printerData['address']!);
      
      if (!connected) {
        throw Exception('Failed to connect to printer');
      }

      List<int> bytes = [];
      
      bytes += _addLine('=== TEST PRINT ===', size: 2, align: 1);
      bytes += _addLine('${printerType.toUpperCase()} PRINTER', size: 1, align: 1);
      bytes += _addLine('');
      bytes += _addLine('Device: ${printerData['name']}');
      bytes += _addLine('Status: Connected ✓');
      bytes += _addLine('');
      bytes += _addLine('Date: ${DateTime.now().toString().substring(0, 16)}');
      bytes += _addLine('');
      bytes += _addLine('');
      bytes += _addLine('');

      await PrintBluetoothThermal.writeBytes(bytes);
      
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('✅ Test print to ${printerData['name']} SUCCESS!'),
            backgroundColor: Colors.green,
          ),
        );
      }
      return true;
      
    } catch (e) {
      print('❌ Test print error: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Failed to print: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return false;
    }
  }

  /// ----------------------------------------------------
  /// 🎯 FUNGSI UTAMA: Print Struk Transaksi
  /// ----------------------------------------------------
  static Future<bool> printReceipt({
    required BuildContext context,
    required Map<String, dynamic> transactionData,
    required List<String> printerTypes,
  }) async {
    bool allSuccess = true;

    for (String type in printerTypes) {
      final printerData = await _loadPrinterData(type);
      
      if (printerData == null || printerData['address'] == null) {
        print('❌ Printer $type not configured. Skipping.');
        allSuccess = false;
        continue;
      }
      
      // ✅ Filter printer berdasarkan service type
      final serviceType = transactionData['service_type'] ?? '';
      
      // Dapur: hanya untuk Cafe items
      if (type == 'dapur') {
        final items = transactionData['transaction_items'] ?? [];
        final hasCafeItems = items.any((item) => item['item_type'] == 'Cafe');
        
        if (!hasCafeItems) {
          print('⚠️ No Cafe items. Skipping kitchen printer.');
          continue;
        }
      }
      
      // ✅ Bar: hanya untuk Barber items
      if (type == 'bar') {
        final items = transactionData['transaction_items'] ?? [];
        final hasBarberItems = items.any((item) => item['item_type'] == 'Barber');
        
        if (!hasBarberItems) {
          print('⚠️ No Barber items. Skipping bar printer.');
          continue;
        }
      }

      try {
        final connected = await PrintBluetoothThermal.connect(
          macPrinterAddress: printerData['address']!,
        );
        
        if (!connected) {
          throw Exception('Failed to connect to ${printerData['name']}');
        }

        List<int> bytes = [];
        
        if (type == 'kasir') {
          bytes = _buildKasirReceipt(transactionData);
        } else if (type == 'dapur') {
          bytes = _buildDapurReceipt(transactionData);
        } else if (type == 'bar') { // ✅ TAMBAH
          bytes = _buildBarReceipt(transactionData);
        }

        await PrintBluetoothThermal.writeBytes(bytes);
        
        print('✅ Print to $type SUCCESS.');

      } catch (e) {
        print('❌ Print to $type error: $e');
        allSuccess = false;
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('❌ Failed to print to $type (${printerData['name']})'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }

    return allSuccess;
  }

  /// Struk untuk Kasir
  static List<int> _buildKasirReceipt(Map<String, dynamic> data) {
    List<int> bytes = [];

    bytes += _addLine('');
    bytes += _addLine('CLEO BARBER & COFFEE', size: 2, align: 1, bold: true);
    bytes += _addLine(data['outlet_name'] ?? 'Outlet', size: 1, align: 1);
    bytes += _addLine('');
    
    bytes += _addLine('No: ${data['id'] ?? '-'}');
    bytes += _addLine('Date: ${DateTime.now().toString().substring(0, 16)}');
    bytes += _addLine('Service: ${data['service_type'] ?? '-'}');
    
    if (data['capster_name'] != null) {
      bytes += _addLine('Capster: ${data['capster_name']}');
    }
    
    if (data['service_type'] == 'Cafe') {
      if (data['metode_serving'] != null && data['metode_serving'] != 'N/A') {
        bytes += _addLine('Type: ${data['metode_serving']}');
      }
      if (data['no_meja'] != null && data['no_meja'] != 'N/A') {
        bytes += _addLine('Table: ${data['no_meja']}');
      }
    }
    
    bytes += _addLine('');
    bytes += _addLine('--------------------------------');
    
    final items = data['transaction_items'] ?? [];
    for (var item in items) {
      bytes += _addLine('${item['quantity']}x ${item['item_name']}', bold: true);
      bytes += _addLine('    ${formatPrice(item['subtotal'])}', align: 2);
    }
    
    bytes += _addLine('');
    bytes += _addLine('--------------------------------');
    
    bytes += _addLine('Subtotal: ${formatPrice(data['subtotal'] ?? 0)}', align: 2);
    
    if ((data['discount_amount'] ?? 0) > 0) {
      bytes += _addLine('Discount: -${formatPrice(data['discount_amount'])}', align: 2);
    }
    
    bytes += _addLine('');
    bytes += _addLine('TOTAL: ${formatPrice(data['total_amount'] ?? 0)}', size: 2, align: 1, bold: true);
    bytes += _addLine('');
    
    bytes += _addLine('Payment: ${data['metode_bayar'] ?? '-'}');
    
    bytes += _addLine('');
    bytes += _addLine('');
    bytes += _addLine('Thank You!', size: 1, align: 1);
    bytes += _addLine('');
    bytes += _addLine('');
    bytes += _addLine('');

    return bytes;
  }

  /// Struk untuk Dapur (Cafe items only)
  static List<int> _buildDapurReceipt(Map<String, dynamic> data) {
    List<int> bytes = [];

    bytes += _addLine('');
    bytes += _addLine('=== ORDER DAPUR ===', size: 2, align: 1, bold: true);
    bytes += _addLine('');
    
    bytes += _addLine('Table: ${data['no_meja'] ?? '-'}', size: 2, align: 1, bold: true);
    bytes += _addLine('Time: ${DateTime.now().toString().substring(11, 16)}', size: 1, align: 1);
    
    bytes += _addLine('');
    bytes += _addLine('--------------------------------');
    
    final items = (data['transaction_items'] ?? [])
        .where((item) => item['item_type'] == 'Cafe')
        .toList();
        
    for (var item in items) {
      bytes += _addLine('${item['quantity']}x ${item['item_name']}', size: 1, bold: true);
      
      if (item['notes'] != null && item['notes'].isNotEmpty) {
        bytes += _addLine('   Notes: ${item['notes']}');
      }
      bytes += _addLine('');
    }
    
    bytes += _addLine('');
    bytes += _addLine('--- END ORDER ---', size: 1, align: 1, bold: true);
    bytes += _addLine('');
    bytes += _addLine('');
    bytes += _addLine('');

    return bytes;
  }

  /// ✅ TAMBAH - Struk untuk Bar (Barber items only)
  static List<int> _buildBarReceipt(Map<String, dynamic> data) {
    List<int> bytes = [];

    bytes += _addLine('');
    bytes += _addLine('=== ORDER BARBER ===', size: 2, align: 1, bold: true);
    bytes += _addLine('');
    
    if (data['capster_name'] != null) {
      bytes += _addLine('Capster: ${data['capster_name']}', size: 2, align: 1, bold: true);
    }
    
    bytes += _addLine('Time: ${DateTime.now().toString().substring(11, 16)}', size: 1, align: 1);
    
    bytes += _addLine('');
    bytes += _addLine('--------------------------------');
    
    // Filter Barber items only
    final items = (data['transaction_items'] ?? [])
        .where((item) => item['item_type'] == 'Barber')
        .toList();
        
    for (var item in items) {
      bytes += _addLine('${item['quantity']}x ${item['item_name']}', size: 1, bold: true);
      
      if (item['notes'] != null && item['notes'].isNotEmpty) {
        bytes += _addLine('   Notes: ${item['notes']}');
      }
      bytes += _addLine('');
    }
    
    bytes += _addLine('');
    bytes += _addLine('--- END ORDER ---', size: 1, align: 1, bold: true);
    bytes += _addLine('');
    bytes += _addLine('');
    bytes += _addLine('');

    return bytes;
  }

  /// Helper: Add line to receipt
  static List<int> _addLine(String text, {int size = 0, int align = 0, bool bold = false}) {
    List<int> bytes = [];
    
    if (size == 1) {
      bytes += [0x1D, 0x21, 0x11];
    } else if (size == 2) {
      bytes += [0x1D, 0x21, 0x22];
    } else {
      bytes += [0x1D, 0x21, 0x00];
    }
    
    if (bold) {
      bytes += [0x1B, 0x45, 0x01];
    }
    
    bytes += [0x1B, 0x61, align];
    
    bytes += text.codeUnits;
    bytes += [0x0A];
    
    if (bold) {
      bytes += [0x1B, 0x45, 0x00];
    }
    
    return bytes;
  }

  /// Format Rupiah
  static String formatPrice(dynamic price) {
    final amount = (price is num) ? price.toInt() : 0;
    return 'Rp ${amount.toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]}.',
    )}';
  }
  
  static Future<bool> isConnected() async {
    return await PrintBluetoothThermal.connectionStatus;
  }
  
  static Future<void> disconnect() async {
    await PrintBluetoothThermal.disconnect;
  }
}