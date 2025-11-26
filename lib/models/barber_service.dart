class BarberService {
  final int id;
  final String serviceName;
  final String? description;
  final double price;
  final int? duration;
  final String? category;
  final String? imageUrl;
  final bool isActive;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final List<String>? outletNames;
  final int? totalOutlets;

  BarberService({
    required this.id,
    required this.serviceName,
    this.description,
    required this.price,
    this.duration,
    this.category,
    this.imageUrl,
    this.isActive = true,
    this.createdAt,
    this.updatedAt,
    this.outletNames,
    this.totalOutlets,
  });

  factory BarberService.fromJson(Map<String, dynamic> json) {
    return BarberService(
      id: json['id'] ?? 0,
      serviceName: json['service_name'] ?? '',
      description: json['description'],
      price: (json['price'] ?? 0).toDouble(),
      duration: json['duration'],
      category: json['category'],
      imageUrl: json['image_url'],
      isActive: json['is_active'] ?? true,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'])
          : null,
      outletNames: json['outlet_names'] != null
          ? List<String>.from(json['outlet_names'])
          : null,
      totalOutlets: json['total_outlets'],
    );
  }

  String get formattedPrice {
    return 'Rp ${price.toStringAsFixed(0).replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]}.',
    )}';
  }

  String get durationText {
    if (duration == null) return '-';
    return '$duration menit';
  }

  String get categoryLabel => category ?? 'Uncategorized';
}