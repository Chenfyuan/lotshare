class MetroCity {
  MetroCity({
    required this.code,
    required this.name,
    required this.countryCode,
  });

  final String code;
  final String name;
  final String countryCode;

  factory MetroCity.fromJson(Map<String, dynamic> json) {
    return MetroCity(
      code: json['code'] as String? ?? '',
      name: json['name'] as String? ?? '',
      countryCode: json['countryCode'] as String? ?? 'CN',
    );
  }
}

class MetroLine {
  MetroLine({
    this.id,
    required this.code,
    required this.name,
    this.colorHex,
    this.cityCode,
    this.cityName,
  });

  final int? id;
  final String code;
  final String name;
  final String? colorHex;
  final String? cityCode;
  final String? cityName;

  factory MetroLine.fromJson(Map<String, dynamic> json) {
    final dynamic rawId = json['id'];
    return MetroLine(
      id: rawId is num ? rawId.toInt() : null,
      code: json['code'] as String? ?? '',
      name: json['name'] as String? ?? '',
      colorHex: json['colorHex'] as String?,
      cityCode: json['cityCode'] as String?,
      cityName: json['cityName'] as String?,
    );
  }
}

class MetroStation {
  MetroStation({
    this.id,
    required this.code,
    required this.name,
    required this.sequenceIndex,
    required this.hasRestroom,
    this.restroomLocation,
    this.latitude,
    this.longitude,
    this.lineCode,
    this.lineName,
    this.cityCode,
    this.cityName,
  });

  final int? id;
  final String code;
  final String name;
  final int sequenceIndex;
  final bool hasRestroom;
  final String? restroomLocation;
  final double? latitude;
  final double? longitude;
  final String? lineCode;
  final String? lineName;
  final String? cityCode;
  final String? cityName;

  factory MetroStation.fromJson(Map<String, dynamic> json) {
    final dynamic rawId = json['id'];
    final dynamic rawSequence = json['sequenceIndex'];
    final dynamic rawLatitude = json['latitude'];
    final dynamic rawLongitude = json['longitude'];
    return MetroStation(
      id: rawId is num ? rawId.toInt() : null,
      code: json['code'] as String? ?? '',
      name: json['name'] as String? ?? '',
      sequenceIndex: rawSequence is num ? rawSequence.toInt() : 0,
      hasRestroom: json['hasRestroom'] == true,
      restroomLocation: json['restroomLocation'] as String?,
      latitude: rawLatitude is num ? rawLatitude.toDouble() : null,
      longitude: rawLongitude is num ? rawLongitude.toDouble() : null,
      lineCode: json['lineCode'] as String?,
      lineName: json['lineName'] as String?,
      cityCode: json['cityCode'] as String?,
      cityName: json['cityName'] as String?,
    );
  }
}

class MetroStationRestroom {
  MetroStationRestroom({
    this.id,
    this.stationId,
    this.stationCode,
    this.stationName,
    this.lineCode,
    this.lineName,
    this.cityCode,
    this.cityName,
    this.zoneTag,
    required this.locationDesc,
    this.note,
    required this.featureTags,
    required this.isAvailable,
    required this.reviewStatus,
    this.reviewNote,
  });

  final int? id;
  final int? stationId;
  final String? stationCode;
  final String? stationName;
  final String? lineCode;
  final String? lineName;
  final String? cityCode;
  final String? cityName;
  final String? zoneTag;
  final String locationDesc;
  final String? note;
  final List<String> featureTags;
  final bool isAvailable;
  final String reviewStatus;
  final String? reviewNote;

  factory MetroStationRestroom.fromJson(Map<String, dynamic> json) {
    final dynamic rawId = json['id'];
    final dynamic rawStationId = json['stationId'];
    final dynamic rawTags = json['featureTags'];
    return MetroStationRestroom(
      id: rawId is num ? rawId.toInt() : null,
      stationId: rawStationId is num ? rawStationId.toInt() : null,
      stationCode: json['stationCode'] as String?,
      stationName: json['stationName'] as String?,
      lineCode: json['lineCode'] as String?,
      lineName: json['lineName'] as String?,
      cityCode: json['cityCode'] as String?,
      cityName: json['cityName'] as String?,
      zoneTag: json['zoneTag'] as String?,
      locationDesc: json['locationDesc'] as String? ?? '',
      note: json['note'] as String?,
      featureTags: rawTags is List
          ? rawTags
              .whereType<String>()
              .map((tag) => tag.trim())
              .where((tag) => tag.isNotEmpty)
              .toList()
          : const <String>[],
      isAvailable: json['isAvailable'] != false,
      reviewStatus: json['reviewStatus'] as String? ?? 'PENDING',
      reviewNote: json['reviewNote'] as String?,
    );
  }
}
