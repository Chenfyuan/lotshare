class Location {
  final String id;
  final String name;
  final String address;
  final double latitude;
  final double longitude;
  final double rating;
  final int reviewCount;
  final String? imageUrl;
  final List<String> facilities;
  final List<String> tags;
  final String? status;
  final String? distance;
  final bool isFavorite;
  final bool isRecommended;
  final String? openingHours;
  final String? description;

  Location({
    required this.id,
    required this.name,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.rating,
    this.reviewCount = 0,
    this.imageUrl,
    this.facilities = const [],
    this.tags = const [],
    this.status,
    this.distance,
    this.isFavorite = false,
    this.isRecommended = false,
    this.openingHours,
    this.description,
  });

  factory Location.fromJson(Map<String, dynamic> json) {
    return Location(
      id: json['id'] as String,
      name: json['name'] as String,
      address: json['address'] as String,
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      rating: (json['rating'] as num).toDouble(),
      reviewCount: json['reviewCount'] as int? ?? 0,
      imageUrl: json['imageUrl'] as String?,
      facilities: (json['facilities'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          [],
      tags: (json['tags'] as List<dynamic>?)?.map((e) => e as String).toList() ??
          [],
      status: json['status'] as String?,
      distance: json['distance'] as String?,
      isFavorite: json['isFavorite'] as bool? ?? false,
      isRecommended: json['isRecommended'] as bool? ?? false,
      openingHours: json['openingHours'] as String?,
      description: json['description'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'address': address,
      'latitude': latitude,
      'longitude': longitude,
      'rating': rating,
      'reviewCount': reviewCount,
      'imageUrl': imageUrl,
      'facilities': facilities,
      'tags': tags,
      'status': status,
      'distance': distance,
      'isFavorite': isFavorite,
      'isRecommended': isRecommended,
      'openingHours': openingHours,
      'description': description,
    };
  }

  Location copyWith({
    String? id,
    String? name,
    String? address,
    double? latitude,
    double? longitude,
    double? rating,
    int? reviewCount,
    String? imageUrl,
    List<String>? facilities,
    List<String>? tags,
    String? status,
    String? distance,
    bool? isFavorite,
    bool? isRecommended,
    String? openingHours,
    String? description,
  }) {
    return Location(
      id: id ?? this.id,
      name: name ?? this.name,
      address: address ?? this.address,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      rating: rating ?? this.rating,
      reviewCount: reviewCount ?? this.reviewCount,
      imageUrl: imageUrl ?? this.imageUrl,
      facilities: facilities ?? this.facilities,
      tags: tags ?? this.tags,
      status: status ?? this.status,
      distance: distance ?? this.distance,
      isFavorite: isFavorite ?? this.isFavorite,
      isRecommended: isRecommended ?? this.isRecommended,
      openingHours: openingHours ?? this.openingHours,
      description: description ?? this.description,
    );
  }
}
