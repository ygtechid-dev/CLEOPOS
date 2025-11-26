import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../services/report_service.dart';
import '../services/gemini_service.dart';
import '../providers/outlet_provider.dart';

// Import ini karena file report_widgets.dart ada di folder screens/
// Kalau Anda taruh di folder widgets/, ganti jadi: import '../services/...'

const Color _primaryColor = Color(0xFF4A6572);
const Color _backgroundColor = Color(0xFFF0F4F8);
const Color _textPrimary = Color(0xFF2C3E50);

// Base Widget untuk semua laporan
abstract class BaseReportWidget extends StatefulWidget {
  const BaseReportWidget({super.key});
}

abstract class BaseReportState<T extends BaseReportWidget> extends State<T> {
  bool _isLoading = false;
  DateTime? _startDate;
  DateTime? _endDate;

  Future<void> loadReport();

  Widget buildReportContent();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildDateFilter(),
          const SizedBox(height: 24),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : buildReportContent(),
          ),
        ],
      ),
    );
  }

  Widget _buildDateFilter() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: _buildDateButton(
                label: 'Start Date',
                date: _startDate,
                onTap: () async {
                  final date = await showDatePicker(
                    context: context,
                    initialDate: _startDate ?? DateTime.now(),
                    firstDate: DateTime(2020),
                    lastDate: DateTime.now(),
                  );
                  if (date != null) {
                    setState(() => _startDate = date);
                  }
                },
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildDateButton(
                label: 'End Date',
                date: _endDate,
                onTap: () async {
                  final date = await showDatePicker(
                    context: context,
                    initialDate: _endDate ?? DateTime.now(),
                    firstDate: _startDate ?? DateTime(2020),
                    lastDate: DateTime.now(),
                  );
                  if (date != null) {
                    setState(() => _endDate = date);
                  }
                },
              ),
            ),
            const SizedBox(width: 16),
            ElevatedButton.icon(
              onPressed: () async {
                setState(() => _isLoading = true);
                await loadReport();
                setState(() => _isLoading = false);
              },
              icon: const Icon(Icons.search),
              label: const Text('Generate'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDateButton({
    required String label,
    required DateTime? date,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade300),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            const Icon(Icons.calendar_today, size: 18),
            const SizedBox(width: 8),
            Text(
              date != null
                  ? DateFormat('dd MMM yyyy').format(date)
                  : label,
              style: TextStyle(
                color: date != null ? _textPrimary : Colors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String formatCurrency(dynamic amount) {
    final number = amount is String ? double.tryParse(amount) ?? 0 : amount;
    return NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(number);
  }
}

// 1. Laporan Penjualan
class SalesReportWidget extends BaseReportWidget {
  const SalesReportWidget({super.key});

  @override
  State<SalesReportWidget> createState() => _SalesReportWidgetState();
}

class _SalesReportWidgetState extends BaseReportState<SalesReportWidget> {
  Map<String, dynamic>? _reportData;

  @override
  Future<void> loadReport() async {
    final outlet = context.read<OutletProvider>().selectedOutlet;
    final data = await ReportService.getSalesReport(
      outletId: outlet?.id,
      startDate: _startDate,
      endDate: _endDate,
    );
    setState(() => _reportData = data);
  }

  @override
  Widget buildReportContent() {
    if (_reportData == null) {
      return const Center(child: Text('Klik Generate untuk melihat laporan'));
    }

    final summary = _reportData!['summary'] ?? {};
    final transactions = _reportData!['transactions'] ?? [];

    return Column(
      children: [
        // Summary Cards
        Row(
          children: [
            _buildSummaryCard(
              'Total Transaksi',
              '${summary['total_transactions'] ?? 0}',
              Icons.receipt_long,
              Colors.blue,
            ),
            const SizedBox(width: 16),
            _buildSummaryCard(
              'Total Penjualan',
              formatCurrency(summary['total_sales'] ?? 0),
              Icons.attach_money,
              Colors.green,
            ),
            const SizedBox(width: 16),
            _buildSummaryCard(
              'Rata-rata Transaksi',
              formatCurrency(summary['average_transaction'] ?? 0),
              Icons.trending_up,
              Colors.orange,
            ),
          ],
        ),
        const SizedBox(height: 24),
        // Transactions Table
        Expanded(
          child: Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    'Detail Transaksi',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    child: DataTable(
                      columns: const [
                        DataColumn(label: Text('No Invoice')),
                        DataColumn(label: Text('Tanggal')),
                        DataColumn(label: Text('Pelanggan')),
                        DataColumn(label: Text('Total')),
                        DataColumn(label: Text('Metode')),
                      ],
                      rows: transactions.map<DataRow>((tx) {
                        return DataRow(cells: [
                          DataCell(Text(tx['invoice_number'] ?? '-')),
                          DataCell(Text(DateFormat('dd/MM/yyyy HH:mm')
                              .format(DateTime.parse(tx['created_at'])))),
                          DataCell(Text(tx['customer_name'] ?? 'Walk-in')),
                          DataCell(Text(formatCurrency(tx['total_amount']))),
                          DataCell(Text(tx['metode_bayar'] ?? '-')),
                        ]);
                      }).toList(),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryCard(String title, String value, IconData icon, Color color) {
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 32),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 14,
                        color: Colors.grey,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      value,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// 2. Laporan Penjualan Periodik
class PeriodicSalesReportWidget extends BaseReportWidget {
  const PeriodicSalesReportWidget({super.key});

  @override
  State<PeriodicSalesReportWidget> createState() => _PeriodicSalesReportWidgetState();
}

class _PeriodicSalesReportWidgetState extends BaseReportState<PeriodicSalesReportWidget> {
  Map<String, dynamic>? _reportData;
  String _periodType = 'daily'; // daily, weekly, monthly

  @override
  Future<void> loadReport() async {
    final outlet = context.read<OutletProvider>().selectedOutlet;
    final data = await ReportService.getPeriodicSalesReport(
      outletId: outlet?.id,
      startDate: _startDate,
      endDate: _endDate,
      periodType: _periodType,
    );
    setState(() => _reportData = data);
  }

  @override
  Widget buildReportContent() {
    if (_reportData == null) {
      return const Center(child: Text('Klik Generate untuk melihat laporan'));
    }

    final periods = _reportData!['periods'] ?? [];

    return Column(
      children: [
        // Period Type Selector
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const Text('Periode: '),
                const SizedBox(width: 16),
                _buildPeriodButton('Harian', 'daily'),
                _buildPeriodButton('Mingguan', 'weekly'),
                _buildPeriodButton('Bulanan', 'monthly'),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        // Chart placeholder
        Expanded(
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Grafik Penjualan Periodik',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: ListView.builder(
                      itemCount: periods.length,
                      itemBuilder: (context, index) {
                        final period = periods[index];
                        return ListTile(
                          title: Text(period['period_label'] ?? '-'),
                          subtitle: Text('${period['transaction_count']} transaksi'),
                          trailing: Text(
                            formatCurrency(period['total_sales']),
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPeriodButton(String label, String value) {
    final isSelected = _periodType == value;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ElevatedButton(
        onPressed: () {
          setState(() => _periodType = value);
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: isSelected ? _primaryColor : Colors.grey.shade200,
          foregroundColor: isSelected ? Colors.white : _textPrimary,
        ),
        child: Text(label),
      ),
    );
  }
}

// 3. Laporan Komisi Barberman
class BarberCommissionReportWidget extends BaseReportWidget {
  const BarberCommissionReportWidget({super.key});

  @override
  State<BarberCommissionReportWidget> createState() => _BarberCommissionReportWidgetState();
}

class _BarberCommissionReportWidgetState extends BaseReportState<BarberCommissionReportWidget> {
  Map<String, dynamic>? _reportData;

  @override
  Future<void> loadReport() async {
    final outlet = context.read<OutletProvider>().selectedOutlet;
    final data = await ReportService.getBarberCommissionReport(
      outletId: outlet?.id,
      startDate: _startDate,
      endDate: _endDate,
    );
    setState(() => _reportData = data);
  }

  @override
  Widget buildReportContent() {
    if (_reportData == null) {
      return const Center(child: Text('Klik Generate untuk melihat laporan'));
    }

    final barbers = _reportData!['barbers'] ?? [];

    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Komisi Barberman',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              child: DataTable(
                columns: const [
                  DataColumn(label: Text('Nama Capster')),
                  DataColumn(label: Text('Total Service')),
                  DataColumn(label: Text('Total Penjualan')),
                  DataColumn(label: Text('Komisi (30%)')),
                ],
                rows: barbers.map<DataRow>((barber) {
                  final totalSales = double.parse(barber['total_sales'].toString());
                  final commission = totalSales * 0.3;
                  
                  return DataRow(cells: [
                    DataCell(Text(barber['capster_name'] ?? '-')),
                    DataCell(Text('${barber['service_count']}')),
                    DataCell(Text(formatCurrency(totalSales))),
                    DataCell(Text(
                      formatCurrency(commission),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.green,
                      ),
                    )),
                  ]);
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// 4. Laporan Penjualan Produk
class ProductSalesReportWidget extends BaseReportWidget {
  const ProductSalesReportWidget({super.key});

  @override
  State<ProductSalesReportWidget> createState() => _ProductSalesReportWidgetState();
}

class _ProductSalesReportWidgetState extends BaseReportState<ProductSalesReportWidget> {
  Map<String, dynamic>? _reportData;

  @override
  Future<void> loadReport() async {
    final outlet = context.read<OutletProvider>().selectedOutlet;
    final data = await ReportService.getProductSalesReport(
      outletId: outlet?.id,
      startDate: _startDate,
      endDate: _endDate,
    );
    setState(() => _reportData = data);
  }

  @override
  Widget buildReportContent() {
    if (_reportData == null) {
      return const Center(child: Text('Klik Generate untuk melihat laporan'));
    }

    final products = _reportData!['products'] ?? [];

    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Penjualan Produk',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              child: DataTable(
                columns: const [
                  DataColumn(label: Text('Produk')),
                  DataColumn(label: Text('Kategori')),
                  DataColumn(label: Text('Qty Terjual')),
                  DataColumn(label: Text('Total Penjualan')),
                ],
                rows: products.map<DataRow>((product) {
                  return DataRow(cells: [
                    DataCell(Text(product['product_name'] ?? '-')),
                    DataCell(Text(product['category'] ?? '-')),
                    DataCell(Text('${product['quantity_sold']}')),
                    DataCell(Text(formatCurrency(product['total_sales']))),
                  ]);
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// 5. Laporan Penjualan Produk Periodik
class PeriodicProductSalesReportWidget extends ProductSalesReportWidget {
  const PeriodicProductSalesReportWidget({super.key});
}

// 6. Laporan Pembayaran
class PaymentReportWidget extends BaseReportWidget {
  const PaymentReportWidget({super.key});

  @override
  State<PaymentReportWidget> createState() => _PaymentReportWidgetState();
}

class _PaymentReportWidgetState extends BaseReportState<PaymentReportWidget> {
  Map<String, dynamic>? _reportData;

  @override
  Future<void> loadReport() async {
    final outlet = context.read<OutletProvider>().selectedOutlet;
    final data = await ReportService.getPaymentReport(
      outletId: outlet?.id,
      startDate: _startDate,
      endDate: _endDate,
    );
    setState(() => _reportData = data);
  }

  @override
  Widget buildReportContent() {
    if (_reportData == null) {
      return const Center(child: Text('Klik Generate untuk melihat laporan'));
    }

    final paymentMethods = _reportData!['payment_methods'] ?? [];

    return Column(
      children: [
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.all(16),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              childAspectRatio: 1.5,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
            ),
            itemCount: paymentMethods.length,
            itemBuilder: (context, index) {
              final method = paymentMethods[index];
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        method['metode_bayar'] ?? '-',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${method['transaction_count']} transaksi',
                        style: const TextStyle(color: Colors.grey),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        formatCurrency(method['total_amount']),
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: _primaryColor,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

// 7. Laporan Pembayaran Periodik
class PeriodicPaymentReportWidget extends PaymentReportWidget {
  const PeriodicPaymentReportWidget({super.key});
}

// 8. Laporan Waktu Penjualan
class TimeSalesReportWidget extends BaseReportWidget {
  const TimeSalesReportWidget({super.key});

  @override
  State<TimeSalesReportWidget> createState() => _TimeSalesReportWidgetState();
}

class _TimeSalesReportWidgetState extends BaseReportState<TimeSalesReportWidget> {
  Map<String, dynamic>? _reportData;

  @override
  Future<void> loadReport() async {
    final outlet = context.read<OutletProvider>().selectedOutlet;
    final data = await ReportService.getTimeSalesReport(
      outletId: outlet?.id,
      startDate: _startDate,
      endDate: _endDate,
    );
    setState(() => _reportData = data);
  }

  @override
  Widget buildReportContent() {
    if (_reportData == null) {
      return const Center(child: Text('Klik Generate untuk melihat laporan'));
    }

    final hourlyData = _reportData!['hourly_sales'] ?? [];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Penjualan per Jam',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: ListView.builder(
                itemCount: hourlyData.length,
                itemBuilder: (context, index) {
                  final data = hourlyData[index];
                  final maxSales = hourlyData.map((e) => e['total_sales'] as num).reduce((a, b) => a > b ? a : b);
                  final percentage = (data['total_sales'] / maxSales) * 100;
                  
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('${data['hour']}:00'),
                            Text(
                              formatCurrency(data['total_sales']),
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        LinearProgressIndicator(
                          value: percentage / 100,
                          backgroundColor: Colors.grey.shade200,
                          valueColor: const AlwaysStoppedAnimation(_primaryColor),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// 9. Laporan Pembatalan Transaksi
class CancellationReportWidget extends BaseReportWidget {
  const CancellationReportWidget({super.key});

  @override
  State<CancellationReportWidget> createState() => _CancellationReportWidgetState();
}

class _CancellationReportWidgetState extends BaseReportState<CancellationReportWidget> {
  Map<String, dynamic>? _reportData;

  @override
  Future<void> loadReport() async {
    final outlet = context.read<OutletProvider>().selectedOutlet;
    final data = await ReportService.getCancellationReport(
      outletId: outlet?.id,
      startDate: _startDate,
      endDate: _endDate,
    );
    setState(() => _reportData = data);
  }

  @override
  Widget buildReportContent() {
    if (_reportData == null) {
      return const Center(child: Text('Klik Generate untuk melihat laporan'));
    }

    final cancellations = _reportData!['cancellations'] ?? [];
    final summary = _reportData!['summary'] ?? {};

    return Column(
      children: [
        // Summary Card
        Card(
          color: Colors.red.shade50,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildCancelStat('Total Pembatalan', '${summary['total_cancellations'] ?? 0}'),
                _buildCancelStat('Total Kerugian', formatCurrency(summary['total_loss'] ?? 0)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        // Cancellation List
        Expanded(
          child: Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    'Detail Pembatalan',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    child: DataTable(
                      columns: const [
                        DataColumn(label: Text('No Invoice')),
                        DataColumn(label: Text('Tanggal')),
                        DataColumn(label: Text('Total')),
                        DataColumn(label: Text('Alasan')),
                        DataColumn(label: Text('Dibatalkan Oleh')),
                      ],
                      rows: cancellations.map<DataRow>((cancel) {
                        return DataRow(cells: [
                          DataCell(Text(cancel['invoice_number'] ?? '-')),
                          DataCell(Text(DateFormat('dd/MM/yyyy HH:mm')
                              .format(DateTime.parse(cancel['cancelled_at'])))),
                          DataCell(Text(formatCurrency(cancel['total_amount']))),
                          DataCell(Text(cancel['cancellation_reason'] ?? '-')),
                          DataCell(Text(cancel['cancelled_by'] ?? '-')),
                        ]);
                      }).toList(),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCancelStat(String label, String value) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 14, color: Colors.grey),
        ),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: Colors.red,
          ),
        ),
      ],
    );
  }
}

// 10. Laporan Analisis Pelanggan (AI)
class CustomerAnalysisReportWidget extends BaseReportWidget {
  const CustomerAnalysisReportWidget({super.key});

  @override
  State<CustomerAnalysisReportWidget> createState() => _CustomerAnalysisReportWidgetState();
}

class _CustomerAnalysisReportWidgetState extends BaseReportState<CustomerAnalysisReportWidget> {
  Map<String, dynamic>? _reportData;
  String? _aiAnalysis;
  bool _isAnalyzing = false;

  @override
  Future<void> loadReport() async {
    final outlet = context.read<OutletProvider>().selectedOutlet;
    final data = await ReportService.getCustomerAnalysisReport(
      outletId: outlet?.id,
      startDate: _startDate,
      endDate: _endDate,
    );
    setState(() => _reportData = data);
  }

  Future<void> _generateAIAnalysis() async {
    if (_reportData == null) return;

    setState(() => _isAnalyzing = true);
    try {
      final analysis = await GeminiService.analyzeCustomerData(_reportData!);
      setState(() => _aiAnalysis = analysis);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal generate analisis: $e')),
        );
      }
    } finally {
      setState(() => _isAnalyzing = false);
    }
  }

  @override
  Widget buildReportContent() {
    if (_reportData == null) {
      return const Center(child: Text('Klik Generate untuk melihat laporan'));
    }

    final customers = _reportData!['customers'] ?? [];
    final summary = _reportData!['summary'] ?? {};

    return Column(
      children: [
        // Summary Cards
        Row(
          children: [
            Expanded(
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      const Text('Total Pelanggan', style: TextStyle(color: Colors.grey)),
                      const SizedBox(height: 8),
                      Text(
                        '${summary['total_customers'] ?? 0}',
                        style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      const Text('Rata-rata Kunjungan', style: TextStyle(color: Colors.grey)),
                      const SizedBox(height: 8),
                      Text(
                        '${summary['average_visits'] ?? 0}x',
                        style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      const Text('Customer Lifetime Value', style: TextStyle(color: Colors.grey)),
                      const SizedBox(height: 8),
                      Text(
                        formatCurrency(summary['avg_customer_value'] ?? 0),
                        style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        // AI Analysis Section
        Card(
          color: Colors.purple.shade50,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.psychology, color: Colors.purple),
                    const SizedBox(width: 8),
                    const Text(
                      'AI Analysis (Powered by Gemini)',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const Spacer(),
                    ElevatedButton.icon(
                      onPressed: _isAnalyzing ? null : _generateAIAnalysis,
                      icon: _isAnalyzing
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.auto_awesome),
                      label: Text(_isAnalyzing ? 'Analyzing...' : 'Generate AI Insight'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.purple,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (_aiAnalysis != null)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(_aiAnalysis!),
                  )
                else
                  const Text(
                    'Klik tombol di atas untuk mendapatkan insight AI tentang perilaku pelanggan',
                    style: TextStyle(fontStyle: FontStyle.italic, color: Colors.grey),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        // Customer Table
        Expanded(
          child: Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    'Top Customers',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    child: DataTable(
                      columns: const [
                        DataColumn(label: Text('Nama')),
                        DataColumn(label: Text('Total Kunjungan')),
                        DataColumn(label: Text('Total Pembelian')),
                        DataColumn(label: Text('Terakhir Kunjungan')),
                      ],
                      rows: customers.map<DataRow>((customer) {
                        return DataRow(cells: [
                          DataCell(Text(customer['customer_name'] ?? '-')),
                          DataCell(Text('${customer['visit_count']}x')),
                          DataCell(Text(formatCurrency(customer['total_spent']))),
                          DataCell(Text(DateFormat('dd/MM/yyyy')
                              .format(DateTime.parse(customer['last_visit'])))),
                        ]);
                      }).toList(),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// 11. Laporan Penjualan Per Pelanggan
class CustomerProductSalesReportWidget extends BaseReportWidget {
  const CustomerProductSalesReportWidget({super.key});

  @override
  State<CustomerProductSalesReportWidget> createState() => _CustomerProductSalesReportWidgetState();
}

class _CustomerProductSalesReportWidgetState extends BaseReportState<CustomerProductSalesReportWidget> {
  Map<String, dynamic>? _reportData;
  String? _selectedCustomerId;

  @override
  Future<void> loadReport() async {
    final outlet = context.read<OutletProvider>().selectedOutlet;
    final data = await ReportService.getCustomerProductSalesReport(
      outletId: outlet?.id,
      startDate: _startDate,
      endDate: _endDate,
      customerId: _selectedCustomerId,
    );
    setState(() => _reportData = data);
  }

  @override
  Widget buildReportContent() {
    if (_reportData == null) {
      return const Center(child: Text('Klik Generate untuk melihat laporan'));
    }

    final customerPurchases = _reportData!['customer_purchases'] ?? [];

    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const Text(
                  'Pembelian Per Pelanggan',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const Spacer(),
                // Customer Filter (bisa ditambahkan dropdown)
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              child: DataTable(
                columns: const [
                  DataColumn(label: Text('Pelanggan')),
                  DataColumn(label: Text('Produk/Service')),
                  DataColumn(label: Text('Qty')),
                  DataColumn(label: Text('Total')),
                  DataColumn(label: Text('Tanggal')),
                ],
                rows: customerPurchases.map<DataRow>((purchase) {
                  return DataRow(cells: [
                    DataCell(Text(purchase['customer_name'] ?? 'Walk-in')),
                    DataCell(Text(purchase['item_name'] ?? '-')),
                    DataCell(Text('${purchase['quantity']}')),
                    DataCell(Text(formatCurrency(purchase['total']))),
                    DataCell(Text(DateFormat('dd/MM/yyyy')
                        .format(DateTime.parse(purchase['created_at'])))),
                  ]);
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}