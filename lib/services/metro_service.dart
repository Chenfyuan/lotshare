import 'package:dio/dio.dart';
import '../config/backend_config.dart';
import '../models/metro_models.dart';

class MetroService {
  MetroService({Dio? dio}) : _dio = dio ?? _createDio();

  static Dio _createDio() {
    return Dio(
      BaseOptions(
        baseUrl: BackendConfig.baseUrl,
        connectTimeout: const Duration(seconds: 8),
        receiveTimeout: const Duration(seconds: 8),
        sendTimeout: const Duration(seconds: 8),
        headers: {
          'Accept': 'application/json',
        },
      ),
    );
  }

  final Dio _dio;
  List<MetroCity>? _citiesCache;
  DateTime? _citiesCachedAt;
  final Map<String, List<MetroLine>> _linesCache = {};
  final Map<String, DateTime> _linesCachedAt = {};
  final Map<String, List<MetroStation>> _stationsCache = {};
  final Map<String, DateTime> _stationsCachedAt = {};
  final Map<String, List<MetroStationRestroom>> _restroomsCache = {};
  final Map<String, DateTime> _restroomsCachedAt = {};

  static const Duration _cacheDuration = Duration(minutes: 5);

  Future<List<MetroCity>> fetchCities({bool forceRefresh = false}) async {
    if (!forceRefresh && _citiesCache != null && _citiesCachedAt != null) {
      if (DateTime.now().difference(_citiesCachedAt!) < _cacheDuration) {
        return _citiesCache!;
      }
    }
    final response = await _dio.get('/api/v1/cities', queryParameters: {
      'size': 200,
      'sort': 'name,asc',
    });
    final data = response.data;
    final content = _extractContent(data);
    final cities = content.map((e) => MetroCity.fromJson(e)).toList();
    _citiesCache = cities;
    _citiesCachedAt = DateTime.now();
    return cities;
  }

  Future<List<MetroLine>> fetchLines(String cityCode,
      {bool forceRefresh = false}) async {
    if (!forceRefresh && _linesCache.containsKey(cityCode)) {
      final cachedAt = _linesCachedAt[cityCode];
      if (cachedAt != null &&
          DateTime.now().difference(cachedAt) < _cacheDuration) {
        return _linesCache[cityCode]!;
      }
    }
    final response = await _dio.get('/api/v1/lines', queryParameters: {
      'cityCode': cityCode,
      'size': 200,
      'sort': 'id,asc',
    });
    final data = response.data;
    final content = _extractContent(data);
    final lines = content.map((e) => MetroLine.fromJson(e)).toList();
    _linesCache[cityCode] = lines;
    _linesCachedAt[cityCode] = DateTime.now();
    return lines;
  }

  Future<List<MetroStation>> fetchStations(
    String cityCode,
    String lineCode, {
    bool forceRefresh = false,
  }) async {
    final cacheKey = '$cityCode::$lineCode';
    if (!forceRefresh && _stationsCache.containsKey(cacheKey)) {
      final cachedAt = _stationsCachedAt[cacheKey];
      if (cachedAt != null &&
          DateTime.now().difference(cachedAt) < _cacheDuration) {
        return _stationsCache[cacheKey]!;
      }
    }
    final response = await _dio.get('/api/v1/stations', queryParameters: {
      'cityCode': cityCode,
      'lineCode': lineCode,
      'size': 500,
      'sort': 'sequenceIndex,asc',
    });
    final data = response.data;
    final content = _extractContent(data);
    final stations = content.map((e) => MetroStation.fromJson(e)).toList()
      ..sort((a, b) => a.sequenceIndex.compareTo(b.sequenceIndex));
    _stationsCache[cacheKey] = stations;
    _stationsCachedAt[cacheKey] = DateTime.now();
    return stations;
  }

  Future<MetroStationRestroom> createStationRestroom({
    required String cityCode,
    required String lineCode,
    required String stationCode,
    String? zoneTag,
    required String locationDesc,
    String? note,
    List<String>? featureTags,
    bool isAvailable = true,
  }) async {
    final response = await _dio.post(
      '/api/v1/stations/${Uri.encodeComponent(cityCode)}/${Uri.encodeComponent(lineCode)}/${Uri.encodeComponent(stationCode)}/restrooms',
      data: {
        'zoneTag': zoneTag,
        'locationDesc': locationDesc,
        'note': note,
        'featureTags': featureTags ?? const <String>[],
        'isAvailable': isAvailable,
      },
    );
    final data = response.data;
    if (data is Map<String, dynamic>) {
      return MetroStationRestroom.fromJson(data);
    }
    throw DioException(
      requestOptions: response.requestOptions,
      response: response,
      type: DioExceptionType.badResponse,
      message: '地铁站厕所接口返回格式不正确',
    );
  }

  Future<List<MetroStationRestroom>> fetchStationRestrooms(
    String cityCode,
    String lineCode,
    String stationCode, {
    bool forceRefresh = false,
  }) async {
    final cacheKey = '$cityCode::$lineCode::$stationCode';
    if (!forceRefresh && _restroomsCache.containsKey(cacheKey)) {
      final cachedAt = _restroomsCachedAt[cacheKey];
      if (cachedAt != null &&
          DateTime.now().difference(cachedAt) < _cacheDuration) {
        return _restroomsCache[cacheKey]!;
      }
    }
    final response = await _dio.get(
      '/api/v1/stations/${Uri.encodeComponent(cityCode)}/${Uri.encodeComponent(lineCode)}/${Uri.encodeComponent(stationCode)}/restrooms',
    );
    final data = response.data;
    final content = _extractContent(data);
    final restrooms =
        content.map((e) => MetroStationRestroom.fromJson(e)).toList();
    _restroomsCache[cacheKey] = restrooms;
    _restroomsCachedAt[cacheKey] = DateTime.now();
    return restrooms;
  }

  List<Map<String, dynamic>> _extractContent(dynamic data) {
    if (data is Map<String, dynamic> && data['content'] is List) {
      return List<Map<String, dynamic>>.from(data['content'] as List);
    }
    if (data is List) {
      return List<Map<String, dynamic>>.from(data);
    }
    return <Map<String, dynamic>>[];
  }
}
