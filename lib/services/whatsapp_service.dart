import 'dart:convert';
import 'package:http/http.dart' as http;

class WhatsAppService {
  // Ganti dengan API Key Fonnte kamu
  static const String _fontteApiKey = 'ScSuD6CbrZakniT79zut';
  static const String _fontteUrl = 'https://api.fonnte.com/send';

  static Future<bool> sendReceipt({
    required String phoneNumber,
    required Map<String, dynamic> transactionData,
  }) async {
    try {
      // Format phone number (remove leading 0, add 62)
      String formattedPhone = phoneNumber;
      if (formattedPhone.startsWith('0')) {
        formattedPhone = '62${formattedPhone.substring(1)}';
      }

      // Build message
      final message = _buildReceiptMessage(transactionData);

      // Send via Fonnte
      final response = await http.post(
        Uri.parse(_fontteUrl),
        headers: {
          'Authorization': _fontteApiKey,
        },
        body: {
          'target': formattedPhone,
          'message': message,
        },
      );

      if (response.statusCode == 200) {
        final result = json.decode(response.body);
        return result['status'] == true;
      }

      return false;
    } catch (e) {
      print('❌ WhatsApp send error: $e');
      return false;
    }
  }

  static String _buildReceiptMessage(Map<String, dynamic> data) {
    final buffer = StringBuffer();

    buffer.writeln('🧾 *STRUK PEMBAYARAN*');
    buffer.writeln('*CLEO BARBER & COFFEE*');
    buffer.writeln('━━━━━━━━━━━━━━━━━━━━');
    buffer.writeln('');
    buffer.writeln('No Trans: ${data['id']}');
    buffer.writeln('Tanggal: ${DateTime.now().toString().substring(0, 16)}');
    buffer.writeln('Outlet: ${data['cabang_name']}');
    buffer.writeln('Service: ${data['service_type']}');
    
    if (data['capster_name'] != null) {
      buffer.writeln('Capster: ${data['capster_name']}');
    }
    
    buffer.writeln('');
    buffer.writeln('*ITEMS:*');
    
    final items = data['transaction_items'] ?? [];
    for (var item in items) {
      buffer.writeln('${item['quantity']}x ${item['item_name']}');
      buffer.writeln('   ${_formatPrice(item['subtotal'])}');
    }
    
    buffer.writeln('');
    buffer.writeln('━━━━━━━━━━━━━━━━━━━━');
    buffer.writeln('Subtotal: ${_formatPrice(data['subtotal'])}');
    
    if ((data['discount_amount'] ?? 0) > 0) {
      buffer.writeln('Discount: -${_formatPrice(data['discount_amount'])}');
    }
    
    buffer.writeln('*TOTAL: ${_formatPrice(data['total_amount'])}*');
    buffer.writeln('');
    buffer.writeln('Payment: ${data['metode_bayar']}');
    buffer.writeln('');
    buffer.writeln('Terima kasih atas kunjungan Anda! 🙏');

    return buffer.toString();
  }

  static String _formatPrice(dynamic price) {
    final amount = price is int ? price : (price as double).toInt();
    return 'Rp ${amount.toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]}.',
    )}';
  }
}