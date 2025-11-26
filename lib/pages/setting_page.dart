import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/printer_setting.dart';
import '../providers/printer_setting_provider.dart';
import '../config/theme.dart'; // Asumsi Anda punya AppTheme

class PrinterSettingsPage extends StatelessWidget {
  const PrinterSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pengaturan Printer'),
        backgroundColor: AppTheme.primaryColor,
      ),
      body: Consumer<PrinterSettingProvider>(
        builder: (context, settings, child) {
          if (settings.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              _buildPrinterSection(
                context,
                title: 'Printer Kasir (Struk Utama)',
                currentSetting: settings.kasirPrinter,
                onSave: settings.saveKasirPrinter,
              ),
              const Divider(height: 40),
              _buildPrinterSection(
                context,
                title: 'Printer Dapur (Kitchen Order Ticket)',
                currentSetting: settings.dapurPrinter,
                onSave: settings.saveDapurPrinter,
              ),
              const Divider(height: 40),
              ElevatedButton(
                onPressed: () => settings.clearSettings(),
                style: ElevatedButton.styleFrom(backgroundColor: AppTheme.errorColor),
                child: const Text('Reset Semua Pengaturan Printer'),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildPrinterSection(
    BuildContext context, {
    required String title,
    required PrinterSetting? currentSetting,
    required Future<void> Function(PrinterSetting) onSave,
  }) {
    final TextEditingController addressController =
        TextEditingController(text: currentSetting?.address);
    String connectionType = currentSetting?.connectionType ?? 'Bluetooth';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title,
            style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 15),
        
        Text('Alamat Printer Saat Ini: ${currentSetting ?? 'Belum disetel'}',
             style: const TextStyle(fontStyle: FontStyle.italic)),
        const SizedBox(height: 15),

        // Dropdown Tipe Koneksi
        StatefulBuilder(
          builder: (context, setState) {
            return DropdownButtonFormField<String>(
              decoration: const InputDecoration(labelText: 'Tipe Koneksi'),
              value: connectionType,
              items: const [
                DropdownMenuItem(value: 'Bluetooth', child: Text('Bluetooth')),
                DropdownMenuItem(value: 'IP', child: Text('Jaringan (IP)')),
              ],
              onChanged: (value) {
                if (value != null) setState(() => connectionType = value);
              },
            );
          },
        ),
        const SizedBox(height: 15),

        // Input Alamat
        TextField(
          controller: addressController,
          decoration: InputDecoration(
            labelText: connectionType == 'IP' ? 'IP Address (Cth: 192.168.1.100)' : 'Nama/MAC Bluetooth',
            border: const OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 20),

        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            OutlinedButton(
              onPressed: () {
                // Logic Test Print (membutuhkan integrasi printer asli)
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Simulasi Test Print sukses!')),
                );
              },
              child: const Text('Test Print'),
            ),
            const SizedBox(width: 10),
            ElevatedButton(
              onPressed: () async {
                if (addressController.text.trim().isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Alamat tidak boleh kosong!')),
                  );
                  return;
                }
                
                final newSetting = PrinterSetting(
                  connectionType: connectionType,
                  address: addressController.text.trim(),
                );
                await onSave(newSetting);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('$title berhasil disimpan!')),
                );
              },
              child: const Text('Simpan Konfigurasi'),
            ),
          ],
        ),
      ],
    );
  }
}