class Outlet {
  final int id;
  final String name;
  final String address;
  final String? phone;
  final double? latitude;
  final double? longitude;
  final String? photoUrl;
  final String? openHours;
  final List<String>? facilities;
  final bool isActive;
  final double? rating;
  final int? totalReviews;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  Outlet({
    required this.id,
    required this.name,
    required this.address,
    this.phone,
    this.latitude,
    this.longitude,
    this.photoUrl,
    this.openHours,
    this.facilities,
    this.isActive = true,
    this.rating,
    this.totalReviews,
    this.createdAt,
    this.updatedAt,
  });

  factory Outlet.fromJson(Map<String, dynamic> json) {
    return Outlet(
      id: json['id'] ?? 0,
      name: json['name'] ?? '',
      address: json['address'] ?? '',
      phone: json['phone'],
      latitude: json['latitude']?.toDouble(),
      longitude: json['longitude']?.toDouble(),
      photoUrl: json['photo_url'],
      openHours: json['open_hours'],
      facilities: json['facilities'] != null
          ? List<String>.from(json['facilities'])
          : null,
      isActive: json['is_active'] ?? true,
      rating: json['rating']?.toDouble(),
      totalReviews: json['total_reviews'],
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'])
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'address': address,
      'phone': phone,
      'latitude': latitude,
      'longitude': longitude,
      'photo_url': photoUrl,
      'open_hours': openHours,
      'facilities': facilities,
      'is_active': isActive,
      'rating': rating,
      'total_reviews': totalReviews,
    };
  }

  String get displayRating {
    if (rating == null) return '-';
    return rating!.toStringAsFixed(1);
  }

  String get displayReviews {
    if (totalReviews == null) return '0 reviews';
    return '$totalReviews reviews';
  }

  String get facilitiesText {
    if (facilities == null || facilities!.isEmpty) return '-';
    return facilities!.join(', ');
  }

  bool get hasWifi => facilities?.contains('WiFi') ?? false;
  bool get hasAC => facilities?.contains('AC') ?? false;
  bool get hasCoffeeShop => facilities?.contains('Coffee Shop') ?? false;
}