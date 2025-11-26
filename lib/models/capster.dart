class Capster {
  final int id;
  final String name;
  final String? phone;
  final String? specialization;
  final int? experienceYears;
  final double? rating;
  final String? photoUrl;
  final bool isActive;

  Capster({
    required this.id,
    required this.name,
    this.phone,
    this.specialization,
    this.experienceYears,
    this.rating,
    this.photoUrl,
    this.isActive = true,
  });

  factory Capster.fromJson(Map<String, dynamic> json) {
    return Capster(
      id: json['id'] ?? 0,
      name: json['name'] ?? '',
      phone: json['phone'],
      specialization: json['specialization'],
      experienceYears: json['experience_years'],
      rating: json['rating']?.toDouble(),
      photoUrl: json['photo_url'],
      isActive: json['is_active'] ?? true,
    );
  }

  String get displayRating {
    if (rating == null) return '-';
    return '⭐ ${rating!.toStringAsFixed(1)}';
  }

  String get experienceText {
    if (experienceYears == null || experienceYears == 0) return 'Baru';
    return '$experienceYears tahun pengalaman';
  }

  String get displayName => name;
  
  String get avatarInitial {
    if (name.isEmpty) return '?';
    return name[0].toUpperCase();
  }
}