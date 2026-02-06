import 'dart:convert';
import 'dart:math';
import 'package:http/http.dart' as http;
import '../config/amap_config.dart';
import '../models/models.dart';
import 'api_response.dart';

class AmapSearchService {
  static const String _baseHost = 'restapi.amap.com';
  static const String _placePath = '/v3/place/text';

  Future<ApiResponse<List<Location>>> searchPlaces({
    required String keywords,
    double? latitude,
    double? longitude,
    int page = 1,
    int offset = 20,
    String? city,
    String? errorLabel,
    String? emptyNameLabel,
    String? emptyAddressLabel,
  }) async {
    final query = keywords.trim();
    if (query.isEmpty) {
      return ApiResponse.success(<Location>[]);
    }

    final params = <String, String>{
      'key': AMapConfig.webServiceKey,
      'keywords': query,
      'page': page.toString(),
      'offset': offset.toString(),
      'extensions': 'all',
    };

    if (latitude != null && longitude != null) {
      params['location'] = '${longitude.toStringAsFixed(6)},'
          '${latitude.toStringAsFixed(6)}';
    }

    if (city != null && city.isNotEmpty) {
      params['city'] = city;
    }

    final uri = Uri.https(_baseHost, _placePath, params);

    final fallbackError = errorLabel ?? '搜索失败，请稍后重试';

    try {
      final response = await http.get(uri);
      if (response.statusCode != 200) {
        return ApiResponse.error(fallbackError);
      }

      final Map<String, dynamic> json =
          jsonDecode(response.body) as Map<String, dynamic>;
      if (json['status'] != '1') {
        final infoCode = json['infocode']?.toString();
        if (errorLabel != null) {
          final suffix =
              infoCode == null || infoCode.isEmpty ? '' : ' ($infoCode)';
          return ApiResponse.error('$errorLabel$suffix');
        }
        final info = json['info'] as String? ?? fallbackError;
        final message = infoCode == null || infoCode.isEmpty
            ? info
            : '$info ($infoCode)';
        return ApiResponse.error(message);
      }

      final pois = (json['pois'] as List<dynamic>? ?? []);
      final results = <Location>[];
      for (final item in pois) {
        if (item is! Map<String, dynamic>) continue;
        final location = item['location'] as String?;
        if (location == null || !location.contains(',')) continue;
        final parts = location.split(',');
        final lng = double.tryParse(parts[0]);
        final lat = double.tryParse(parts[1]);
        if (lat == null || lng == null) continue;

        final name =
            (item['name'] as String?) ?? (emptyNameLabel ?? '未知地点');
        final address = _buildAddress(
          item,
          fallback: emptyAddressLabel ?? '未知地址',
        );
        String? distance = _formatDistance(item['distance']);
        if (distance == null && latitude != null && longitude != null) {
          final meters = _distanceMeters(
            latitude,
            longitude,
            lat,
            lng,
          );
          distance = _formatDistanceFromMeters(meters);
        }
        final tags = <String>[];
        final type = item['type'] as String?;
        if (type != null && type.isNotEmpty) {
          tags.add(type.split(';').first);
        }
        final rating = _parseRating(item['biz_ext']);
        final openingHours = _parseBusinessTime(item);
        String? imageUrl;
        final photos = item['photos'];
        if (photos is List && photos.isNotEmpty) {
          final first = photos.first;
          if (first is Map) {
            final url = first['url'];
            if (url is String && url.isNotEmpty) {
              imageUrl = url;
            }
          }
        }

        results.add(
          Location(
            id: (item['id'] as String?) ?? '$name-$lat-$lng',
            name: name,
            address: address,
            latitude: lat,
            longitude: lng,
            rating: rating,
            reviewCount: 0,
            imageUrl: imageUrl,
            facilities: const [],
            tags: tags,
            distance: distance,
            isFavorite: false,
            isRecommended: false,
            openingHours: openingHours,
          ),
        );
      }

      return ApiResponse.success(results);
    } catch (e) {
      return ApiResponse.error(fallbackError);
    }
  }

  String _buildAddress(
    Map<String, dynamic> item, {
    required String fallback,
  }) {
    final address = _readString(item['address']);
    if (address != null && address.isNotEmpty) return address;

    final province = _readString(item['pname']);
    final city = _readString(item['cityname']);
    final district = _readString(item['adname']);
    final parts = <String>[
      if (province != null && province.isNotEmpty) province,
      if (city != null && city.isNotEmpty) city,
      if (district != null && district.isNotEmpty) district,
    ];
    return parts.isEmpty ? fallback : parts.join('');
  }

  double _parseRating(dynamic bizExt) {
    if (bizExt is Map) {
      final value = bizExt['rating'];
      final parsed = double.tryParse(value?.toString() ?? '');
      if (parsed != null) return parsed;
    }
    return 0.0;
  }

  String? _parseBusinessTime(Map<String, dynamic> item) {
    final value = _readString(item['business_time'] ?? item['businessTime']);
    if (value != null && value.trim().isNotEmpty) {
      return value.trim();
    }
    return null;
  }

  String? _readString(dynamic value) {
    if (value == null) return null;
    if (value is String) return value;
    if (value is List) {
      final parts = value
          .map((item) => item?.toString())
          .where((item) => item != null && item!.trim().isNotEmpty)
          .map((item) => item!.trim())
          .toList();
      if (parts.isNotEmpty) {
        return parts.join(' · ');
      }
      return null;
    }
    return value.toString();
  }

  String? _formatDistance(dynamic distanceValue) {
    if (distanceValue == null) return null;
    final meters = double.tryParse(distanceValue.toString());
    if (meters == null) return null;
    return _formatDistanceFromMeters(meters);
  }

  String _formatDistanceFromMeters(double meters) {
    if (meters >= 1000) {
      final km = meters / 1000;
      return '${km.toStringAsFixed(1)}km';
    }
    return '${meters.round()}m';
  }

  double _distanceMeters(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    const radius = 6371000.0;
    final dLat = _degToRad(lat2 - lat1);
    final dLon = _degToRad(lon2 - lon1);
    final radLat1 = _degToRad(lat1);
    final radLat2 = _degToRad(lat2);
    final a = (sin(dLat / 2) * sin(dLat / 2)) +
        (cos(radLat1) * cos(radLat2) * sin(dLon / 2) * sin(dLon / 2));
    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return radius * c;
  }

  double _degToRad(double deg) => deg * (pi / 180.0);
}
