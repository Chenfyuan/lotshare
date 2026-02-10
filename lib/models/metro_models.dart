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
    required this.code,
    required this.name,
    this.colorHex,
    this.cityCode,
    this.cityName,
  });

  final String code;
  final String name;
  final String? colorHex;
  final String? cityCode;
  final String? cityName;

  factory MetroLine.fromJson(Map<String, dynamic> json) {
    return MetroLine(
      code: json['code'] as String? ?? '',
      name: json['name'] as String? ?? '',
      colorHex: json['colorHex'] as String?,
      cityCode: json['cityCode'] as String?,
      cityName: json['cityName'] as String?,
    );
  }
}
