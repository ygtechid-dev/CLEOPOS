import '../models/product.dart';
import 'api_service.dart';

class ProductService {
  // Get all products (cafe items)
  static Future<List<Product>> getProducts() async {
    try {
      final response = await ApiService.get('/inventory');
      
      List<dynamic> data = [];
      
      // Handle different response formats
      if (response is Map<String, dynamic>) {
        if (response['success'] == true && response['data'] != null) {
          data = response['data'] as List<dynamic>;
        } else if (response.containsKey('data')) {
          data = response['data'] as List<dynamic>? ?? [];
        }
      } else if (response is List) {
        data = response as List<dynamic>;
      }
      
      return data.map((json) => Product.fromJson(json)).toList();
    } catch (e) {
      print('❌ Error getting products: $e');
      return [];
    }
  }

  // Get product by ID
  static Future<Product?> getProductById(int id) async {
    try {
      final response = await ApiService.get('/inventory/$id');
      
      if (response is Map<String, dynamic>) {
        if (response['success'] == true && response['data'] != null) {
          return Product.fromJson(response['data']);
        } else if (response.containsKey('id')) {
          return Product.fromJson(response);
        }
      }
      
      return null;
    } catch (e) {
      print('❌ Error getting product: $e');
      return null;
    }
  }

  // Search products
  static Future<List<Product>> searchProducts(String query) async {
    try {
      final products = await getProducts();
      
      if (query.isEmpty) return products;
      
      return products.where((product) {
        return product.name.toLowerCase().contains(query.toLowerCase());
      }).toList();
    } catch (e) {
      print('❌ Error searching products: $e');
      return [];
    }
  }
}