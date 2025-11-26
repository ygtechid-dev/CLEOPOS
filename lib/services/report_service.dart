import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';

class ReportService {
  static const String baseUrl = 'https://api.cleobarbercoffee.id/api';

  static String? _formatDate(DateTime? date) {
    return date != null ? DateFormat('yyyy-MM-dd').format(date) : null;
  }

  // 1. Laporan Penjualan
  static Future<Map<String, dynamic>> getSalesReport({
    int? outletId,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/transactions');
      final response = await http.get(uri);

      if (response.statusCode == 200) {
        final jsonData = json.decode(response.body);
        final transactions = jsonData['data'] as List;

        // Filter transactions
        var filtered = transactions.where((tx) {
          if (outletId != null && tx['outlet_id'] != outletId) return false;
          if (startDate != null) {
            final txDate = DateTime.parse(tx['created_at']);
            if (txDate.isBefore(startDate)) return false;
          }
          if (endDate != null) {
            final txDate = DateTime.parse(tx['created_at']);
            if (txDate.isAfter(endDate.add(const Duration(days: 1)))) return false;
          }
          return tx['status_bayar'] == true;
        }).toList();

        // Calculate summary
        final totalSales = filtered.fold<double>(
          0, 
          (sum, tx) => sum + (tx['total_amount'] as num).toDouble()
        );
        final totalTransactions = filtered.length;
        final avgTransaction = totalTransactions > 0 ? totalSales / totalTransactions : 0;

        return {
          'summary': {
            'total_transactions': totalTransactions,
            'total_sales': totalSales,
            'average_transaction': avgTransaction,
          },
          'transactions': filtered.map((tx) => {
            'invoice_number': tx['kode_transaksi'],
            'created_at': tx['created_at'],
            'customer_name': tx['user_name'],
            'total_amount': tx['total_amount'],
            'metode_bayar': tx['metode_bayar'],
          }).toList(),
        };
      } else {
        throw Exception('Failed to load sales report');
      }
    } catch (e) {
      print('Error in getSalesReport: $e');
      return _getDummySalesReport();
    }
  }

  // 2. Laporan Penjualan Periodik
  static Future<Map<String, dynamic>> getPeriodicSalesReport({
    int? outletId,
    DateTime? startDate,
    DateTime? endDate,
    String periodType = 'daily',
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/transactions');
      final response = await http.get(uri);

      if (response.statusCode == 200) {
        final jsonData = json.decode(response.body);
        final transactions = jsonData['data'] as List;

        // Filter and group by period
        var filtered = transactions.where((tx) {
          if (outletId != null && tx['outlet_id'] != outletId) return false;
          if (tx['status_bayar'] != true) return false;
          final txDate = DateTime.parse(tx['created_at']);
          if (startDate != null && txDate.isBefore(startDate)) return false;
          if (endDate != null && txDate.isAfter(endDate.add(const Duration(days: 1)))) return false;
          return true;
        }).toList();

        // Group by period
        final Map<String, Map<String, dynamic>> grouped = {};
        for (var tx in filtered) {
          final txDate = DateTime.parse(tx['created_at']);
          String periodKey;
          String periodLabel;

          switch (periodType) {
            case 'daily':
              periodKey = DateFormat('yyyy-MM-dd').format(txDate);
              periodLabel = DateFormat('dd MMM yyyy').format(txDate);
              break;
            case 'weekly':
              final weekStart = txDate.subtract(Duration(days: txDate.weekday - 1));
              periodKey = DateFormat('yyyy-ww').format(weekStart);
              periodLabel = 'Week ${DateFormat('w').format(weekStart)}';
              break;
            case 'monthly':
              periodKey = DateFormat('yyyy-MM').format(txDate);
              periodLabel = DateFormat('MMM yyyy').format(txDate);
              break;
            default:
              periodKey = DateFormat('yyyy-MM-dd').format(txDate);
              periodLabel = DateFormat('dd MMM yyyy').format(txDate);
          }

          if (!grouped.containsKey(periodKey)) {
            grouped[periodKey] = {
              'period_label': periodLabel,
              'transaction_count': 0,
              'total_sales': 0.0,
            };
          }
          grouped[periodKey]!['transaction_count']++;
          grouped[periodKey]!['total_sales'] += (tx['total_amount'] as num).toDouble();
        }

        final periods = grouped.values.toList();
        return {'periods': periods};
      } else {
        throw Exception('Failed to load periodic sales report');
      }
    } catch (e) {
      print('Error in getPeriodicSalesReport: $e');
      return _getDummyPeriodicSalesReport(periodType);
    }
  }

  // 3. Laporan Komisi Barberman
  static Future<Map<String, dynamic>> getBarberCommissionReport({
    int? outletId,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/transactions');
      final response = await http.get(uri);

      if (response.statusCode == 200) {
        final jsonData = json.decode(response.body);
        final transactions = jsonData['data'] as List;

        // Filter barber transactions
        var filtered = transactions.where((tx) {
          if (tx['service_type'] != 'Barber') return false;
          if (tx['capster_id'] == null) return false;
          if (tx['status_bayar'] != true) return false;
          if (outletId != null && tx['outlet_id'] != outletId) return false;
          if (startDate != null) {
            final txDate = DateTime.parse(tx['created_at']);
            if (txDate.isBefore(startDate)) return false;
          }
          if (endDate != null) {
            final txDate = DateTime.parse(tx['created_at']);
            if (txDate.isAfter(endDate.add(const Duration(days: 1)))) return false;
          }
          return true;
        }).toList();

        // Group by capster
        final Map<int, Map<String, dynamic>> grouped = {};
        for (var tx in filtered) {
          final capsterId = tx['capster_id'];
          if (!grouped.containsKey(capsterId)) {
            grouped[capsterId] = {
              'capster_name': tx['capster_name'],
              'service_count': 0,
              'total_sales': 0.0,
            };
          }
          grouped[capsterId]!['service_count']++;
          grouped[capsterId]!['total_sales'] += (tx['total_amount'] as num).toDouble();
        }

        return {'barbers': grouped.values.toList()};
      } else {
        throw Exception('Failed to load barber commission report');
      }
    } catch (e) {
      print('Error in getBarberCommissionReport: $e');
      return _getDummyBarberCommissionReport();
    }
  }

  // 4. Laporan Penjualan Produk
  static Future<Map<String, dynamic>> getProductSalesReport({
    int? outletId,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/transactions');
      final response = await http.get(uri);

      if (response.statusCode == 200) {
        final jsonData = json.decode(response.body);
        final transactions = jsonData['data'] as List;

        // Filter cafe transactions
        var filtered = transactions.where((tx) {
          if (tx['service_type'] != 'Cafe') return false;
          if (tx['status_bayar'] != true) return false;
          if (outletId != null && tx['outlet_id'] != outletId) return false;
          if (startDate != null) {
            final txDate = DateTime.parse(tx['created_at']);
            if (txDate.isBefore(startDate)) return false;
          }
          if (endDate != null) {
            final txDate = DateTime.parse(tx['created_at']);
            if (txDate.isAfter(endDate.add(const Duration(days: 1)))) return false;
          }
          return true;
        }).toList();

        // Group by product
        final Map<String, Map<String, dynamic>> grouped = {};
        for (var tx in filtered) {
          final items = tx['transaction_items'] as List? ?? [];
          for (var item in items) {
            final productName = item['item_name'];
            if (!grouped.containsKey(productName)) {
              grouped[productName] = {
                'product_name': productName,
                'category': item['item_type'],
                'quantity_sold': 0,
                'total_sales': 0.0,
              };
            }
            grouped[productName]!['quantity_sold'] += item['quantity'] as int;
            grouped[productName]!['total_sales'] += (item['subtotal'] as num).toDouble();
          }
        }

        return {'products': grouped.values.toList()};
      } else {
        throw Exception('Failed to load product sales report');
      }
    } catch (e) {
      print('Error in getProductSalesReport: $e');
      return _getDummyProductSalesReport();
    }
  }

  // 6. Laporan Pembayaran
  static Future<Map<String, dynamic>> getPaymentReport({
    int? outletId,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/transactions');
      final response = await http.get(uri);

      if (response.statusCode == 200) {
        final jsonData = json.decode(response.body);
        final transactions = jsonData['data'] as List;

        var filtered = transactions.where((tx) {
          if (tx['status_bayar'] != true) return false;
          if (outletId != null && tx['outlet_id'] != outletId) return false;
          if (startDate != null) {
            final txDate = DateTime.parse(tx['created_at']);
            if (txDate.isBefore(startDate)) return false;
          }
          if (endDate != null) {
            final txDate = DateTime.parse(tx['created_at']);
            if (txDate.isAfter(endDate.add(const Duration(days: 1)))) return false;
          }
          return true;
        }).toList();

        // Group by payment method
        final Map<String, Map<String, dynamic>> grouped = {};
        for (var tx in filtered) {
          final method = tx['metode_bayar'] ?? 'Unknown';
          if (!grouped.containsKey(method)) {
            grouped[method] = {
              'metode_bayar': method,
              'transaction_count': 0,
              'total_amount': 0.0,
            };
          }
          grouped[method]!['transaction_count']++;
          grouped[method]!['total_amount'] += (tx['total_amount'] as num).toDouble();
        }

        return {'payment_methods': grouped.values.toList()};
      } else {
        throw Exception('Failed to load payment report');
      }
    } catch (e) {
      print('Error in getPaymentReport: $e');
      return _getDummyPaymentReport();
    }
  }

  // 8. Laporan Waktu Penjualan
  static Future<Map<String, dynamic>> getTimeSalesReport({
    int? outletId,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/transactions');
      final response = await http.get(uri);

      if (response.statusCode == 200) {
        final jsonData = json.decode(response.body);
        final transactions = jsonData['data'] as List;

        var filtered = transactions.where((tx) {
          if (tx['status_bayar'] != true) return false;
          if (outletId != null && tx['outlet_id'] != outletId) return false;
          if (startDate != null) {
            final txDate = DateTime.parse(tx['created_at']);
            if (txDate.isBefore(startDate)) return false;
          }
          if (endDate != null) {
            final txDate = DateTime.parse(tx['created_at']);
            if (txDate.isAfter(endDate.add(const Duration(days: 1)))) return false;
          }
          return true;
        }).toList();

        // Group by hour
        final Map<int, Map<String, dynamic>> grouped = {};
        for (var tx in filtered) {
          final txDate = DateTime.parse(tx['created_at']);
          final hour = txDate.hour;
          
          if (!grouped.containsKey(hour)) {
            grouped[hour] = {
              'hour': hour,
              'transaction_count': 0,
              'total_sales': 0.0,
            };
          }
          grouped[hour]!['transaction_count']++;
          grouped[hour]!['total_sales'] += (tx['total_amount'] as num).toDouble();
        }

        final hourlyData = grouped.values.toList()..sort((a, b) => a['hour'].compareTo(b['hour']));
        return {'hourly_sales': hourlyData};
      } else {
        throw Exception('Failed to load time sales report');
      }
    } catch (e) {
      print('Error in getTimeSalesReport: $e');
      return _getDummyTimeSalesReport();
    }
  }

  // 9. Laporan Pembatalan Transaksi
  static Future<Map<String, dynamic>> getCancellationReport({
    int? outletId,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/transactions');
      final response = await http.get(uri);

      if (response.statusCode == 200) {
        final jsonData = json.decode(response.body);
        final transactions = jsonData['data'] as List;

        var cancelled = transactions.where((tx) {
          if (tx['status_bayar'] == true) return false; // Only cancelled
          if (outletId != null && tx['outlet_id'] != outletId) return false;
          if (startDate != null) {
            final txDate = DateTime.parse(tx['created_at']);
            if (txDate.isBefore(startDate)) return false;
          }
          if (endDate != null) {
            final txDate = DateTime.parse(tx['created_at']);
            if (txDate.isAfter(endDate.add(const Duration(days: 1)))) return false;
          }
          return true;
        }).toList();

        final totalLoss = cancelled.fold<double>(
          0, 
          (sum, tx) => sum + (tx['total_amount'] as num).toDouble()
        );

        return {
          'summary': {
            'total_cancellations': cancelled.length,
            'total_loss': totalLoss,
          },
          'cancellations': cancelled.map((tx) => {
            'invoice_number': tx['kode_transaksi'],
            'cancelled_at': tx['updated_at'],
            'total_amount': tx['total_amount'],
            'cancellation_reason': tx['notes'] ?? '-',
            'cancelled_by': 'System',
          }).toList(),
        };
      } else {
        throw Exception('Failed to load cancellation report');
      }
    } catch (e) {
      print('Error in getCancellationReport: $e');
      return _getDummyCancellationReport();
    }
  }

  // 10. Laporan Analisis Pelanggan
  static Future<Map<String, dynamic>> getCustomerAnalysisReport({
    int? outletId,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/transactions');
      final response = await http.get(uri);

      if (response.statusCode == 200) {
        final jsonData = json.decode(response.body);
        final transactions = jsonData['data'] as List;

        var filtered = transactions.where((tx) {
          if (tx['status_bayar'] != true) return false;
          if (tx['user_id'] == null) return false; // Only members
          if (outletId != null && tx['outlet_id'] != outletId) return false;
          if (startDate != null) {
            final txDate = DateTime.parse(tx['created_at']);
            if (txDate.isBefore(startDate)) return false;
          }
          if (endDate != null) {
            final txDate = DateTime.parse(tx['created_at']);
            if (txDate.isAfter(endDate.add(const Duration(days: 1)))) return false;
          }
          return true;
        }).toList();

        // Group by customer
        final Map<int, Map<String, dynamic>> grouped = {};
        for (var tx in filtered) {
          final userId = tx['user_id'];
          if (!grouped.containsKey(userId)) {
            grouped[userId] = {
              'customer_name': tx['user_name'] ?? 'Unknown',
              'visit_count': 0,
              'total_spent': 0.0,
              'last_visit': tx['created_at'],
            };
          }
          grouped[userId]!['visit_count']++;
          grouped[userId]!['total_spent'] += (tx['total_amount'] as num).toDouble();
          
          // Update last visit
          final currentLast = DateTime.parse(grouped[userId]!['last_visit']);
          final txDate = DateTime.parse(tx['created_at']);
          if (txDate.isAfter(currentLast)) {
            grouped[userId]!['last_visit'] = tx['created_at'];
          }
        }

        final customers = grouped.values.toList()
          ..sort((a, b) => (b['total_spent'] as double).compareTo(a['total_spent'] as double));

        // Calculate summary
        final totalCustomers = customers.length;
        final avgVisits = totalCustomers > 0
            ? customers.fold<int>(0, (sum, c) => sum + (c['visit_count'] as int)) / totalCustomers
            : 0.0;
        final avgCustomerValue = totalCustomers > 0
            ? customers.fold<double>(0, (sum, c) => sum + (c['total_spent'] as double)) / totalCustomers
            : 0.0;

        return {
          'summary': {
            'total_customers': totalCustomers,
            'average_visits': avgVisits,
            'avg_customer_value': avgCustomerValue,
          },
          'customers': customers.take(50).toList(),
        };
      } else {
        throw Exception('Failed to load customer analysis report');
      }
    } catch (e) {
      print('Error in getCustomerAnalysisReport: $e');
      return _getDummyCustomerAnalysisReport();
    }
  }

  // 11. Laporan Penjualan Per Pelanggan
  static Future<Map<String, dynamic>> getCustomerProductSalesReport({
    int? outletId,
    DateTime? startDate,
    DateTime? endDate,
    String? customerId,
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/transactions');
      final response = await http.get(uri);

      if (response.statusCode == 200) {
        final jsonData = json.decode(response.body);
        final transactions = jsonData['data'] as List;

        var filtered = transactions.where((tx) {
          if (tx['status_bayar'] != true) return false;
          if (outletId != null && tx['outlet_id'] != outletId) return false;
          if (customerId != null && tx['user_id'].toString() != customerId) return false;
          if (startDate != null) {
            final txDate = DateTime.parse(tx['created_at']);
            if (txDate.isBefore(startDate)) return false;
          }
          if (endDate != null) {
            final txDate = DateTime.parse(tx['created_at']);
            if (txDate.isAfter(endDate.add(const Duration(days: 1)))) return false;
          }
          return true;
        }).toList();

        final List<Map<String, dynamic>> purchases = [];
        for (var tx in filtered) {
          final items = tx['transaction_items'] as List? ?? [];
          for (var item in items) {
            purchases.add({
              'customer_name': tx['user_name'] ?? 'Walk-in',
              'item_name': item['item_name'],
              'quantity': item['quantity'],
              'total': item['subtotal'],
              'created_at': tx['created_at'],
            });
          }
        }

        return {'customer_purchases': purchases};
      } else {
        throw Exception('Failed to load customer product sales report');
      }
    } catch (e) {
      print('Error in getCustomerProductSalesReport: $e');
      return _getDummyCustomerProductSalesReport();
    }
  }

  // ============= DUMMY DATA (fallback) =============
  static Map<String, dynamic> _getDummySalesReport() {
    return {
      'summary': {
        'total_transactions': 150,
        'total_sales': 45000000,
        'average_transaction': 300000,
      },
      'transactions': [],
    };
  }

  static Map<String, dynamic> _getDummyPeriodicSalesReport(String periodType) {
    return {'periods': []};
  }

  static Map<String, dynamic> _getDummyBarberCommissionReport() {
    return {'barbers': []};
  }

  static Map<String, dynamic> _getDummyProductSalesReport() {
    return {'products': []};
  }

  static Map<String, dynamic> _getDummyPaymentReport() {
    return {'payment_methods': []};
  }

  static Map<String, dynamic> _getDummyTimeSalesReport() {
    return {'hourly_sales': []};
  }

  static Map<String, dynamic> _getDummyCancellationReport() {
    return {
      'summary': {'total_cancellations': 0, 'total_loss': 0},
      'cancellations': [],
    };
  }

  static Map<String, dynamic> _getDummyCustomerAnalysisReport() {
    return {
      'summary': {'total_customers': 0, 'average_visits': 0, 'avg_customer_value': 0},
      'customers': [],
    };
  }

  static Map<String, dynamic> _getDummyCustomerProductSalesReport() {
    return {'customer_purchases': []};
  }
}