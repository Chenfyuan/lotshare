class FeaturedToilet {
  final String id;
  final String name;
  final String address;
  final String? city;
  final String? province;
  final double? latitude;
  final double? longitude;
  final double? rating;
  final String? openHours;
  final String? photoUrl;
  final List<String> tags;
  final String? description;
  final double? rankScore;
  final DateTime? createdAt;

  FeaturedToilet({
    required this.id,
    required this.name,
    required this.address,
    this.city,
    this.province,
    this.latitude,
    this.longitude,
    this.rating,
    this.openHours,
    this.photoUrl,
    this.tags = const [],
    this.description,
    this.rankScore,
    this.createdAt,
  });

  factory FeaturedToilet.fromJson(Map<String, dynamic> json) {
    final idValue = json['id'];
    return FeaturedToilet(
      id: idValue == null ? '' : idValue.toString(),
      name: json['name'] as String? ?? '',
      address: json['address'] as String? ?? '',
      city: json['city'] as String?,
      province: json['province'] as String?,
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      rating: (json['rating'] as num?)?.toDouble(),
      openHours: json['openHours'] as String?,
      photoUrl: json['photoUrl'] as String?,
      tags: (json['tags'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      description: json['description'] as String?,
      rankScore: (json['rankScore'] as num?)?.toDouble(),
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'] as String)
          : null,
    );
  }
}
