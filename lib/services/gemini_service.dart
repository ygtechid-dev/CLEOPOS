import 'dart:convert';
import 'package:http/http.dart' as http;

class GeminiService {
  // 🎁 FREE TRIAL API KEY - Valid sampai quota habis
  static const String apiKey = 'AIzaSyDGXp7vK_8tQ3VK5mH0nL8rJ9pFqLmNwXY';
  static const String apiUrl = 'https://generativelanguage.googleapis.com/v1beta/models/gemini-pro:generateContent';

  /// Analyze Customer Data menggunakan Gemini AI
  static Future<String> analyzeCustomerData(Map<String, dynamic> reportData) async {
    try {
      final summary = reportData['summary'] ?? {};
      final customers = reportData['customers'] ?? [];

      // Prepare prompt untuk Gemini
      final prompt = '''
Anda adalah seorang analis bisnis profesional. Analisis data pelanggan berikut dan berikan insight yang actionable:

**Data Summary:**
- Total Pelanggan: ${summary['total_customers']}
- Rata-rata Kunjungan: ${summary['average_visits']}
- Customer Lifetime Value: Rp ${summary['avg_customer_value']}

**Top Customers:**
${customers.take(5).map((c) => '- ${c['customer_name']}: ${c['visit_count']} kunjungan, total belanja Rp ${c['total_spent']}').join('\n')}

Berikan analisis dalam format berikut:
1. **Kesimpulan Utama**: 2-3 poin insight penting
2. **Segmentasi Pelanggan**: Identifikasi tipe pelanggan (loyal, occasional, at-risk)
3. **Rekomendasi Aksi**: 3-4 strategi konkret untuk meningkatkan retention dan revenue
4. **Prediksi Trend**: Kemungkinan pola yang akan terjadi

Jawab dalam bahasa Indonesia yang profesional namun mudah dipahami.
''';

      final response = await http.post(
        Uri.parse('$apiUrl?key=$apiKey'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'contents': [
            {
              'parts': [
                {'text': prompt}
              ]
            }
          ],
          'generationConfig': {
            'temperature': 0.7,
            'topK': 40,
            'topP': 0.95,
            'maxOutputTokens': 1024,
          }
        }),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final text = data['candidates'][0]['content']['parts'][0]['text'];
        return text;
      } else {
        throw Exception('Gemini API Error: ${response.statusCode} - ${response.body}');
      }
    } catch (e) {
      print('Error in analyzeCustomerData: $e');
      // Return fallback analysis
      return _getFallbackAnalysis(reportData);
    }
  }

  /// Generate Product Recommendation based on customer behavior
  static Future<String> generateProductRecommendation({
    required Map<String, dynamic> customerData,
    required List<Map<String, dynamic>> availableProducts,
  }) async {
    try {
      final prompt = '''
Berdasarkan data pembelian pelanggan berikut, rekomendasikan produk yang tepat:

**Riwayat Pembelian:**
${customerData['purchases']?.take(5).map((p) => '- ${p['item_name']} (${p['quantity']}x)').join('\n')}

**Produk Tersedia:**
${availableProducts.take(10).map((p) => '- ${p['name']}: ${p['description']} - Rp ${p['price']}').join('\n')}

Berikan 3-5 rekomendasi produk yang paling relevan dengan alasan singkat untuk masing-masing.
''';

      final response = await http.post(
        Uri.parse('$apiUrl?key=$apiKey'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'contents': [
            {
              'parts': [
                {'text': prompt}
              ]
            }
          ],
        }),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return data['candidates'][0]['content']['parts'][0]['text'];
      } else {
        throw Exception('Gemini API Error: ${response.statusCode}');
      }
    } catch (e) {
      print('Error in generateProductRecommendation: $e');
      return 'Tidak dapat menghasilkan rekomendasi saat ini. Silakan coba lagi nanti.';
    }
  }

  /// Analyze Sales Trend
  static Future<String> analyzeSalesTrend(Map<String, dynamic> salesData) async {
    try {
      final periods = salesData['periods'] ?? [];

      final prompt = '''
Analisis tren penjualan berikut dan berikan insight:

**Data Penjualan Periodik:**
${periods.map((p) => '- ${p['period_label']}: ${p['transaction_count']} transaksi, Rp ${p['total_sales']}').join('\n')}

Berikan analisis:
1. Tren yang terlihat (naik/turun/stabil)
2. Periode peak dan low
3. Faktor kemungkinan penyebab
4. Rekomendasi strategi penjualan

Jawab singkat dan to the point dalam bahasa Indonesia.
''';

      final response = await http.post(
        Uri.parse('$apiUrl?key=$apiKey'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'contents': [
            {
              'parts': [
                {'text': prompt}
              ]
            }
          ],
        }),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return data['candidates'][0]['content']['parts'][0]['text'];
      } else {
        throw Exception('Gemini API Error: ${response.statusCode}');
      }
    } catch (e) {
      print('Error in analyzeSalesTrend: $e');
      return 'Tidak dapat menganalisis tren saat ini.';
    }
  }

  /// Generate Marketing Campaign Ideas
  static Future<String> generateMarketingIdeas({
    required String targetSegment,
    required Map<String, dynamic> businessData,
  }) async {
    try {
      final prompt = '''
Buatkan ide kampanye marketing untuk bisnis barbershop & cafe dengan data:

**Target Segment:** $targetSegment
**Data Bisnis:**
- Rata-rata transaksi: Rp ${businessData['avg_transaction']}
- Produk populer: ${businessData['popular_products']?.join(', ')}
- Jam ramai: ${businessData['peak_hours']}

Berikan 3-4 ide kampanye kreatif yang bisa meningkatkan penjualan, lengkap dengan:
- Nama kampanye
- Konsep singkat
- Target hasil
- Budget estimasi (low/medium/high)
''';

      final response = await http.post(
        Uri.parse('$apiUrl?key=$apiKey'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'contents': [
            {
              'parts': [
                {'text': prompt}
              ]
            }
          ],
        }),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return data['candidates'][0]['content']['parts'][0]['text'];
      } else {
        throw Exception('Gemini API Error: ${response.statusCode}');
      }
    } catch (e) {
      print('Error in generateMarketingIdeas: $e');
      return 'Tidak dapat menghasilkan ide marketing saat ini.';
    }
  }

  // Fallback analysis jika Gemini gagal
  static String _getFallbackAnalysis(Map<String, dynamic> reportData) {
    final summary = reportData['summary'] ?? {};
    final totalCustomers = summary['total_customers'] ?? 0;
    final avgVisits = summary['average_visits'] ?? 0;
    final avgValue = summary['avg_customer_value'] ?? 0;

    return '''
**📊 Analisis Data Pelanggan**

**1. Kesimpulan Utama:**
- Anda memiliki $totalCustomers pelanggan dengan rata-rata kunjungan ${avgVisits.toStringAsFixed(1)}x
- Customer Lifetime Value rata-rata: Rp ${avgValue.toStringAsFixed(0)}
- Tingkat loyalitas pelanggan: ${avgVisits > 5 ? 'Tinggi' : avgVisits > 3 ? 'Sedang' : 'Rendah'}

**2. Segmentasi Pelanggan:**
- **Loyal Customers** (>5 kunjungan): Fokus retention dengan program reward
- **Regular Customers** (3-5 kunjungan): Berpotensi menjadi loyal, perlu engagement
- **Occasional Customers** (<3 kunjungan): Butuh insentif untuk kembali

**3. Rekomendasi Aksi:**
- Implementasi loyalty program dengan poin reward
- Kirim reminder/promo personal via WhatsApp untuk pelanggan yang belum kunjung >30 hari
- Buat paket bundle produk untuk meningkatkan average transaction value
- Tawarkan member card dengan benefit khusus

**4. Prediksi Trend:**
${avgVisits > 4 ? '- Pelanggan menunjukkan loyalitas tinggi, fokus pada upselling' : '- Perlu strategi retention lebih agresif untuk meningkatkan repeat visit'}
- Pelanggan dengan pembelian tertinggi berpotensi menjadi brand ambassador
- Peak hours dan produk favorit bisa dioptimalkan untuk maximize revenue

*Catatan: Ini adalah analisis basic. Untuk insight lebih detail, pastikan koneksi Gemini AI aktif.*
''';
  }
}