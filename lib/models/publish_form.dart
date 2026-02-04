class PublishForm {
  final List<String> photoPaths;
  final double? latitude;
  final double? longitude;
  final String? address;
  final List<String> selectedFacilities;
  final int rating;
  final String? description;

  PublishForm({
    this.photoPaths = const [],
    this.latitude,
    this.longitude,
    this.address,
    this.selectedFacilities = const [],
    this.rating = 0,
    this.description,
  });

  bool get isValid {
    return photoPaths.isNotEmpty &&
        latitude != null &&
        longitude != null &&
        rating > 0;
  }

  Map<String, dynamic> toJson() {
    return {
      'photoPaths': photoPaths,
      'latitude': latitude,
      'longitude': longitude,
      'address': address,
      'selectedFacilities': selectedFacilities,
      'rating': rating,
      'description': description,
    };
  }

  PublishForm copyWith({
    List<String>? photoPaths,
    double? latitude,
    double? longitude,
    String? address,
    List<String>? selectedFacilities,
    int? rating,
    String? description,
  }) {
    return PublishForm(
      photoPaths: photoPaths ?? this.photoPaths,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      address: address ?? this.address,
      selectedFacilities: selectedFacilities ?? this.selectedFacilities,
      rating: rating ?? this.rating,
      description: description ?? this.description,
    );
  }
}
