class ApiConfig {
  // Base URL - GANTI DENGAN IP BACKEND KAMU
  // static const String baseUrl = 'http://172.20.10.5:5000/api';
  static const String baseUrl = 'https://api.cleobarbercoffee.id/api';
  
  // Auth Endpoints
  static const String login = '/login';
  
  // Product Endpoints
  static const String products = '/inventory';
  
  // Transaction Endpoints
  static const String transactions = '/transactions';
  
  // User Endpoints
  static String userByQR(String qrCode) => '/users/qrcode/$qrCode';
  
  // Outlet Endpoints
  static const String outlets = '/outlets';
  
  // Headers
  static Map<String, String> get headers => {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
  };
  
  // Timeout
  static const Duration timeout = Duration(seconds: 30);
}