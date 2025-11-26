import '../models/barber_service.dart';
import 'api_service.dart';

class BarberServiceApi {
  // Get all barber services (pricelist)
  static Future<List<BarberService>> getBarberServices() async {
    try {
      final response = await ApiService.get('/pricelist-barber?is_active=true');
      
      List<dynamic> data = [];
      
      if (response is Map<String, dynamic>) {
        if (response['success'] == true && response['data'] != null) {
          data = response['data'] as List<dynamic>;
        }
      } else if (response is List) {
        data = response as List<dynamic>;
      }
      
      return data.map((json) => BarberService.fromJson(json)).toList();
    } catch (e) {
      print('❌ Error getting barber services: $e');
      return [];
    }
  }

  // Get barber services by category
  static Future<List<BarberService>> getServicesByCategory(String category) async {
    try {
      final response = await ApiService.get('/pricelist-barber?category=$category&is_active=true');
      
      List<dynamic> data = [];
      
      if (response is Map<String, dynamic>) {
        if (response['success'] == true && response['data'] != null) {
          data = response['data'] as List<dynamic>;
        }
      } else if (response is List) {
        data = response as List<dynamic>;
      }
      
      return data.map((json) => BarberService.fromJson(json)).toList();
    } catch (e) {
      print('❌ Error getting services by category: $e');
      return [];
    }
  }

  // Get barber services grouped by category
  static Future<Map<String, List<BarberService>>> getServicesGrouped() async {
    try {
      final services = await getBarberServices();
      
      final Map<String, List<BarberService>> grouped = {};
      
      for (var service in services) {
        final category = service.category ?? 'Other';
        if (!grouped.containsKey(category)) {
          grouped[category] = [];
        }
        grouped[category]!.add(service);
      }
      
      return grouped;
    } catch (e) {
      print('❌ Error grouping services: $e');
      return {};
    }
  }
}