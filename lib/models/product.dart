class Product {
  final int id;
  final String name;
  final String unit;
  final int stock;
  final int minimumStock;
  final double harga;
  final DateTime? createdAt;

  Product({
    required this.id,
    required this.name,
    required this.unit,
    required this.stock,
    required this.minimumStock,
    required this.harga,
    this.createdAt,
  });

  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: json['id'] ?? 0,
      name: json['name'] ?? '',
      unit: json['unit'] ?? 'pcs',
      stock: json['stock'] ?? 0,
      minimumStock: json['minimum_stock'] ?? 0,
      harga: (json['harga'] ?? 0).toDouble(),
      createdAt: json['created_at'] != null 
          ? DateTime.parse(json['created_at']) 
          : null,
    );
  }

  String get formattedPrice {
    return 'Rp ${harga.toStringAsFixed(0).replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]}.',
    )}';
  }

  bool get isLowStock => stock <= minimumStock;
}