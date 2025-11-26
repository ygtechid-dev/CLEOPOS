import '../models/outlet.dart';
import 'api_service.dart';

class OutletService {
  // Get all outlets
  static Future<List<Outlet>> getAllOutlets() async {
    try {
      final response = await ApiService.get('/outlets?is_active=true');
      
      List<dynamic> data = [];
      
      if (response is Map<String, dynamic>) {
        if (response['success'] == true && response['data'] != null) {
          data = response['data'] as List<dynamic>;
        }
      } else if (response is List) {
        data = response as List<dynamic>;
      }
      
      return data.map((json) => Outlet.fromJson(json)).toList();
    } catch (e) {
      print('❌ Error getting outlets: $e');
      return [];
    }
  }

  // Get outlet by ID
  static Future<Outlet?> getOutletById(int id) async {
    try {
      final response = await ApiService.get('/outlets/$id');
      
      if (response is Map<String, dynamic>) {
        if (response['success'] == true && response['data'] != null) {
          return Outlet.fromJson(response['data']);
        } else if (response.containsKey('id')) {
          return Outlet.fromJson(response);
        }
      }
      
      return null;
    } catch (e) {
      print('❌ Error getting outlet: $e');
      return null;
    }
  }
}