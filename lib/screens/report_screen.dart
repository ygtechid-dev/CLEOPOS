import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../config/theme.dart';
import '../services/report_service.dart';
import '../providers/outlet_provider.dart';
import '../widgets/report_widgets.dart';

const Color _primaryColor = Color(0xFF4A6572);
const Color _accentColor = Color(0xFF344955);
const Color _backgroundColor = Color(0xFFF0F4F8);
const Color _textPrimary = Color(0xFF2C3E50);

class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key});

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  int _selectedReportIndex = 0;
  
  final List<Map<String, dynamic>> _reports = [
    {'title': 'Laporan Penjualan', 'icon': Icons.receipt_long},
    {'title': 'Laporan Penjualan Periodik', 'icon': Icons.date_range},
    {'title': 'Laporan Komisi Barberman', 'icon': Icons.person_outline},
    {'title': 'Laporan Penjualan Produk', 'icon': Icons.inventory_2_outlined},
    {'title': 'Laporan Penjualan Produk Periodik', 'icon': Icons.show_chart},
    {'title': 'Laporan Pembayaran', 'icon': Icons.payment},
    {'title': 'Laporan Pembayaran Periodik', 'icon': Icons.account_balance_wallet},
    {'title': 'Laporan Waktu Penjualan', 'icon': Icons.access_time},
    {'title': 'Laporan Pembatalan Transaksi', 'icon': Icons.cancel_outlined},
    {'title': 'Laporan Analisis Pelanggan (AI)', 'icon': Icons.psychology},
    {'title': 'Laporan Penjualan Per Pelanggan', 'icon': Icons.people_outline},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _backgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: Row(
                children: [
                  // Sidebar Menu
                  _buildSidebar(),
                  // Content Area
                  Expanded(
                    child: _buildContent(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Navigator.pop(context),
          ),
          const SizedBox(width: 16),
          const Icon(Icons.assessment, color: _primaryColor, size: 28),
          const SizedBox(width: 12),
          Text(
            'Laporan & Analisis',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
              color: _textPrimary,
            ),
          ),
          const Spacer(),
          Consumer<OutletProvider>(
            builder: (context, provider, _) {
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: _backgroundColor,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.store, size: 18, color: _primaryColor),
                    const SizedBox(width: 8),
                    Text(
                      provider.selectedOutlet?.name ?? 'All Outlets',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: _textPrimary,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSidebar() {
    return Container(
      width: 280,
      color: Colors.white,
      child: ListView.builder(
        padding: const EdgeInsets.all(8),
        itemCount: _reports.length,
        itemBuilder: (context, index) {
          final report = _reports[index];
          final isSelected = _selectedReportIndex == index;
          
          return Container(
            margin: const EdgeInsets.only(bottom: 4),
            decoration: BoxDecoration(
              color: isSelected ? _primaryColor.withOpacity(0.1) : Colors.transparent,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: isSelected ? _primaryColor : Colors.transparent,
                width: 1,
              ),
            ),
            child: ListTile(
              leading: Icon(
                report['icon'],
                color: isSelected ? _primaryColor : _textPrimary.withOpacity(0.6),
              ),
              title: Text(
                report['title'],
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  color: isSelected ? _primaryColor : _textPrimary,
                ),
              ),
              onTap: () {
                setState(() {
                  _selectedReportIndex = index;
                });
              },
            ),
          );
        },
      ),
    );
  }

  Widget _buildContent() {
    switch (_selectedReportIndex) {
      case 0:
        return const SalesReportWidget();
      case 1:
        return const PeriodicSalesReportWidget();
      case 2:
        return const BarberCommissionReportWidget();
      case 3:
        return const ProductSalesReportWidget();
      case 4:
        return const PeriodicProductSalesReportWidget();
      case 5:
        return const PaymentReportWidget();
      case 6:
        return const PeriodicPaymentReportWidget();
      case 7:
        return const TimeSalesReportWidget();
      case 8:
        return const CancellationReportWidget();
      case 9:
        return const CustomerAnalysisReportWidget();
      case 10:
        return const CustomerProductSalesReportWidget();
      default:
        return const Center(child: Text('Report not found'));
    }
  }
}