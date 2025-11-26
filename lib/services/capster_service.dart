import '../models/capster.dart';
import 'api_service.dart';

class CapsterService {
  // Get all capsters
  static Future<List<Capster>> getAllCapsters() async {
    try {
      final response = await ApiService.get('/capsters?is_active=true');
      
      List<dynamic> data = [];
      
      if (response is Map<String, dynamic>) {
        if (response['success'] == true && response['data'] != null) {
          data = response['data'] as List<dynamic>;
        }
      } else if (response is List) {
        data = response as List<dynamic>;
      }
      
      return data.map((json) => Capster.fromJson(json)).toList();
    } catch (e) {
      print('❌ Error getting capsters: $e');
      return [];
    }
  }

  // Get capsters by outlet
  static Future<List<Capster>> getCapstersByOutlet(int outletId) async {
    try {
      final response = await ApiService.get('/capsters/by-outlet/$outletId');
      
      List<dynamic> data = [];
      
      if (response is Map<String, dynamic>) {
        if (response['success'] == true && response['data'] != null) {
          data = response['data'] as List<dynamic>;
        }
      } else if (response is List) {
        data = response as List<dynamic>;
      }
      
      return data.map((json) => Capster.fromJson(json)).toList();
    } catch (e) {
      print('❌ Error getting capsters by outlet: $e');
      return [];
    }
  }

  // Get capster by ID
  static Future<Capster?> getCapsterById(int id) async {
    try {
      final response = await ApiService.get('/capsters/$id');
      
      if (response is Map<String, dynamic>) {
        if (response['success'] == true && response['data'] != null) {
          return Capster.fromJson(response['data']);
        } else if (response.containsKey('id')) {
          return Capster.fromJson(response);
        }
      }
      
      return null;
    } catch (e) {
      print('❌ Error getting capster: $e');
      return null;
    }
  }
}