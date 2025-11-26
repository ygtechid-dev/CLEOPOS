import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/cashier_provider.dart';
import '../services/report_service.dart'; // ✅ Import ReportService
import 'package:intl/intl.dart';

class CloseCashierDialog extends StatefulWidget {
  const CloseCashierDialog({super.key});

  @override
  State<CloseCashierDialog> createState() => _CloseCashierDialogState();
}

class _CloseCashierDialogState extends State<CloseCashierDialog> {
  final _formKey = GlobalKey<FormState>();
  final _closingCashController = TextEditingController();
  bool _isLoading = false;
  bool _isLoadingSalesData = false;
  
  // ✅ Data dari ReportService
  double _totalSales = 0;
  int _totalTransactions = 0;

  @override
  void initState() {
    super.initState();
    _loadSalesData();
  }

  @override
  void dispose() {
    _closingCashController.dispose();
    super.dispose();
  }

  String _formatCurrency(double amount) {
    return 'Rp ${amount.toStringAsFixed(0).replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]}.',
    )}';
  }

  String _formatDateTime(DateTime dateTime) {
    return DateFormat('dd MMM yyyy, HH:mm').format(dateTime);
  }

  // ✅ AMBIL DATA SALES DARI REPORT SERVICE
  Future<void> _loadSalesData() async {
    setState(() => _isLoadingSalesData = true);
    
    try {
      final session = context.read<CashierProvider>().currentSession;
      if (session == null) return;

      // Ambil sales report dari session open sampai sekarang
      final salesData = await ReportService.getSalesReport(
        outletId: session.outletId,
        startDate: session.openTime,
        endDate: DateTime.now(),
      );

      if (salesData != null && salesData['success'] == true) {
        final summary = salesData['summary'] ?? {};
        setState(() {
          _totalSales = (summary['total_sales'] ?? 0).toDouble();
          _totalTransactions = (summary['total_transactions'] ?? 0);
        });
      }
    } catch (e) {
      print('❌ Error loading sales data: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load sales data: $e')),
        );
      }
    } finally {
      setState(() => _isLoadingSalesData = false);
    }
  }

  Future<void> _handleCloseCashier() async {
    if (!_formKey.currentState!.validate()) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Confirm Close Cashier?'),
        content: const Text(
          'You will not be able to make transactions after closing. Make sure all transactions are complete.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: const Text('Yes, Close'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => _isLoading = true);

    final closingCash = double.tryParse(_closingCashController.text) ?? 0;

    // ✅ CLOSE DENGAN DATA SALES DARI API
    final success = await context.read<CashierProvider>().closeCashier(
      closingCash: closingCash,
      totalSales: _totalSales,
      totalTransactions: _totalTransactions,
    );

    if (mounted) {
      setState(() => _isLoading = false);

      if (success) {
        Navigator.pop(context, true);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✓ Cashier closed successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to close cashier'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<CashierProvider>(
      builder: (context, provider, _) {
        final session = provider.currentSession;
        
        if (session == null) {
          return const AlertDialog(
            content: Text('No active session'),
          );
        }

        final duration = DateTime.now().difference(session.openTime);
        final hours = duration.inHours;
        final minutes = duration.inMinutes % 60;

        return Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: Container(
            width: 500,
            padding: const EdgeInsets.all(24),
            child: _isLoadingSalesData
                ? const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(),
                        SizedBox(height: 16),
                        Text('Loading sales data...'),
                      ],
                    ),
                  )
                : Form(
                    key: _formKey,
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.done_all_rounded,
                            size: 60,
                            color: Colors.orange,
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'Close Cashier',
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'End your cashier session',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey[600],
                            ),
                          ),
                          const SizedBox(height: 24),
                          
                          // Session Info
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              children: [
                                _buildInfoRow('Outlet', session.outletName),
                                const Divider(height: 16),
                                _buildInfoRow('Opened', _formatDateTime(session.openTime)),
                                const Divider(height: 16),
                                _buildInfoRow('Duration', '$hours hr $minutes min'),
                                const Divider(height: 16),
                                _buildInfoRow('Opening Cash', _formatCurrency(session.openingCash)),
                              ],
                            ),
                          ),
                          
                          const SizedBox(height: 16),
                          
                          // ✅ SALES DATA FROM API
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.green.shade50,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.green.shade200),
                            ),
                            child: Column(
                              children: [
                                const Text(
                                  'Sales Summary',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                _buildInfoRow('Total Transactions', '$_totalTransactions'),
                                const Divider(height: 16),
                                _buildInfoRow(
                                  'Total Sales', 
                                  _formatCurrency(_totalSales),
                                  valueColor: Colors.green.shade700,
                                  valueBold: true,
                                ),
                              ],
                            ),
                          ),
                          
                          const SizedBox(height: 24),
                          
                          TextFormField(
                            controller: _closingCashController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Closing Cash *',
                              hintText: 'Enter ending cash amount',
                              prefixText: 'Rp ',
                              border: OutlineInputBorder(),
                              helperText: 'Count all cash in drawer',
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Please enter closing cash';
                              }
                              if (double.tryParse(value) == null) {
                                return 'Please enter valid number';
                              }
                              return null;
                            },
                          ),
                          
                          const SizedBox(height: 24),
                          
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: _isLoading ? null : () => Navigator.pop(context),
                                  child: const Text('Cancel'),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                flex: 2,
                                child: ElevatedButton(
                                  onPressed: _isLoading ? null : _handleCloseCashier,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.red,
                                    padding: const EdgeInsets.symmetric(vertical: 16),
                                  ),
                                  child: _isLoading
                                      ? const SizedBox(
                                          width: 20,
                                          height: 20,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            valueColor: AlwaysStoppedAnimation(Colors.white),
                                          ),
                                        )
                                      : const Text('Close Cashier'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
          ),
        );
      },
    );
  }

  Widget _buildInfoRow(String label, String value, {Color? valueColor, bool valueBold = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 14,
            color: Colors.grey[600],
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: valueBold ? FontWeight.bold : FontWeight.w600,
            color: valueColor,
          ),
        ),
      ],
    );
  }
}