import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../config/theme.dart';
import '../services/printer_service.dart';

const Color _primaryColor = Color(0xFF4A6572);
const Color _accentColor = Color(0xFF344955);
const Color _textPrimary = Color(0xFF2C3E50);

class PrinterSettingScreen extends StatefulWidget {
  const PrinterSettingScreen({super.key});

  @override
  State<PrinterSettingScreen> createState() => _PrinterSettingScreenState();
}

class _PrinterSettingScreenState extends State<PrinterSettingScreen> {
  String _kasirPrinterName = 'Not Set';
  String _dapurPrinterName = 'Not Set';
  String _barPrinterName = 'Not Set'; // ✅ TAMBAH

  @override
  void initState() {
    super.initState();
    _loadPrinterNames();
  }

  Future<void> _loadPrinterNames() async {
    final kasirData = await _loadNameFromPrefs('kasir');
    final dapurData = await _loadNameFromPrefs('dapur');
    final barData = await _loadNameFromPrefs('bar'); // ✅ TAMBAH

    if (mounted) {
      setState(() {
        _kasirPrinterName = kasirData ?? 'Not Set';
        _dapurPrinterName = dapurData ?? 'Not Set';
        _barPrinterName = barData ?? 'Not Set'; // ✅ TAMBAH
      });
    }
  }
  
  Future<String?> _loadNameFromPrefs(String type) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString('${type}_printer_data');
    if (jsonString != null) {
        try {
            final data = Map<String, dynamic>.from(json.decode(jsonString)); 
            return data['name'] ?? 'Set (Unknown Name)';
        } catch (e) {
            print('Error reading printer name from JSON: $e');
            return 'Set (Error Reading)';
        }
    }
    return null;
  }
  
  void _selectAndRefresh(String type) async {
    final selectedName = await PrinterService.selectPrinter(
      context, 
      printerType: type,
    ); 

    if (selectedName != null) {
      _loadPrinterNames();
    }
  }
  
  void _testPrint(String type) async {
    await PrinterService.testPrint(
      context, 
      type,    
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Printer Settings'),
        backgroundColor: _primaryColor,
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: Container(
          width: 600,
          padding: const EdgeInsets.all(32.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              Text(
                'Konfigurasi Bluetooth Printer',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: _textPrimary,
                ),
              ),
              const SizedBox(height: 30),

              _buildPrinterSection(
                context, 
                title: 'Kasir Printer (Struk Pelanggan)', 
                type: 'kasir',
                currentName: _kasirPrinterName,
              ),

              const SizedBox(height: 20),

              _buildPrinterSection(
                context, 
                title: 'Dapur Printer (Kitchen Order)', 
                type: 'dapur',
                currentName: _dapurPrinterName,
              ),

              const SizedBox(height: 20), // ✅ TAMBAH

              _buildPrinterSection( // ✅ TAMBAH SECTION BAR
                context, 
                title: 'Bar Printer (Barber Order)', 
                type: 'bar',
                currentName: _barPrinterName,
              ),
              
              const SizedBox(height: 40),
              
              ElevatedButton.icon(
                onPressed: _loadPrinterNames,
                icon: const Icon(Icons.refresh),
                label: const Text('Refresh Status'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.all(16),
                  backgroundColor: Colors.grey.shade100,
                  foregroundColor: _textPrimary,
                  elevation: 0,
                  side: BorderSide(color: Colors.grey.shade300)
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPrinterSection(BuildContext context, {
    required String title, 
    required String type, 
    required String currentName,
  }) {
    final isConnected = currentName != 'Not Set';
    final statusColor = isConnected ? Colors.green.shade700 : Colors.red.shade700;
    
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleLarge?.copyWith(color: _primaryColor)),
            const SizedBox(height: 10),
            
            Row(
              children: [
                Icon(isConnected ? Icons.bluetooth_connected : Icons.bluetooth_disabled, color: statusColor),
                const SizedBox(width: 8),
                Text(
                  'Current Device: $currentName',
                  style: TextStyle(fontWeight: FontWeight.bold, color: statusColor),
                ),
              ],
            ),
            
            const SizedBox(height: 15),

            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.search),
                    label: Text('Select ${title.split(' ').first}'),
                    onPressed: () => _selectAndRefresh(type),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      backgroundColor: _accentColor,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.print),
                    label: const Text('Test Print'),
                    onPressed: isConnected ? () => _testPrint(type) : null,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      side: const BorderSide(color: Colors.orange),
                      foregroundColor: Colors.orange,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}