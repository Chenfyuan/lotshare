import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/amap_config.dart';
import 'api_response.dart';

class AmapWeatherInfo {
  const AmapWeatherInfo({
    required this.city,
    required this.weather,
    required this.temperature,
    required this.reportTime,
    required this.province,
    required this.humidity,
    required this.windDirection,
    required this.windPower,
  });

  final String city;
  final String weather;
  final String temperature;
  final String reportTime;
  final String province;
  final String humidity;
  final String windDirection;
  final String windPower;
}

class AmapWeatherService {
  static const String _baseHost = 'restapi.amap.com';
  static const String _weatherPath = '/v3/weather/weatherInfo';

  Future<ApiResponse<AmapWeatherInfo>> fetchLiveWeather({
    required String city,
    String? errorLabel,
    String? emptyLabel,
  }) async {
    final params = <String, String>{
      'key': AMapConfig.webServiceKey,
      'city': city,
      'extensions': 'base',
    };
    final uri = Uri.https(_baseHost, _weatherPath, params);
    final fallbackError = errorLabel ?? '获取天气失败';
    try {
      final response = await http.get(uri);
      if (response.statusCode != 200) {
        return ApiResponse.error(fallbackError);
      }
      final Map<String, dynamic> json =
          jsonDecode(response.body) as Map<String, dynamic>;
      if (json['status'] != '1') {
        final info = json['info'] as String? ?? fallbackError;
        final infoCode = json['infocode']?.toString();
        final message = infoCode == null || infoCode.isEmpty
            ? info
            : '$info ($infoCode)';
        return ApiResponse.error(message);
      }
      final lives = json['lives'];
      if (lives is! List || lives.isEmpty) {
        return ApiResponse.error(emptyLabel ?? fallbackError);
      }
      final live = lives.first as Map<String, dynamic>? ?? {};
      final cityName = (live['city'] as String?)?.trim() ?? '';
      final province = (live['province'] as String?)?.trim() ?? '';
      final weather = (live['weather'] as String?)?.trim() ?? '';
      final temperature = (live['temperature'] as String?)?.trim() ?? '';
      final humidity = (live['humidity'] as String?)?.trim() ?? '';
      final windDirection =
          (live['winddirection'] as String?)?.trim() ?? '';
      final windPower = (live['windpower'] as String?)?.trim() ?? '';
      final reportTime = (live['reporttime'] as String?)?.trim() ?? '';
      if (weather.isEmpty && temperature.isEmpty) {
        return ApiResponse.error(emptyLabel ?? fallbackError);
      }
      return ApiResponse.success(
        AmapWeatherInfo(
          city: cityName,
          province: province,
          weather: weather,
          temperature: temperature,
          reportTime: reportTime,
          humidity: humidity,
          windDirection: windDirection,
          windPower: windPower,
        ),
      );
    } catch (_) {
      return ApiResponse.error(fallbackError);
    }
  }
}
