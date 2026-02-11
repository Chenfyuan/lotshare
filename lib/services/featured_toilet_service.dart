import 'package:dio/dio.dart';
import '../config/backend_config.dart';
import '../models/featured_toilet.dart';

class FeaturedToiletService {
  FeaturedToiletService({Dio? dio}) : _dio = dio ?? _createDio();

  static Dio _createDio() {
    return Dio(
      BaseOptions(
        baseUrl: BackendConfig.baseUrl,
        connectTimeout: const Duration(seconds: 8),
        receiveTimeout: const Duration(seconds: 8),
        sendTimeout: const Duration(seconds: 8),
        headers: {'Accept': 'application/json'},
      ),
    );
  }

  final Dio _dio;

  Future<FeaturedToiletPage> fetchFeatured({
    String? province,
    String? city,
    String? keyword,
    String? sort,
    int page = 0,
    int size = 20,
  }) async {
    final response = await _dio.get(
      '/api/v1/featured-toilets',
      queryParameters: {
        if (province != null && province.isNotEmpty) 'province': province,
        if (city != null && city.isNotEmpty) 'city': city,
        if (keyword != null && keyword.isNotEmpty) 'keyword': keyword,
        if (sort != null && sort.isNotEmpty) 'sort': sort,
        'page': page,
        'size': size,
      },
    );
    final data = response.data;
    if (data is Map<String, dynamic>) {
      final content = data['content'] as List<dynamic>? ?? const [];
      final items = content
          .map((e) => FeaturedToilet.fromJson(e as Map<String, dynamic>))
          .toList();
      final totalPages = (data['totalPages'] as num?)?.toInt() ?? 1;
      final totalElements = (data['totalElements'] as num?)?.toInt() ?? items.length;
      return FeaturedToiletPage(
        items: items,
        page: page,
        totalPages: totalPages,
        totalElements: totalElements,
      );
    }
    if (data is List) {
      final items = data
          .map((e) => FeaturedToilet.fromJson(e as Map<String, dynamic>))
          .toList();
      return FeaturedToiletPage(
        items: items,
        page: 0,
        totalPages: 1,
        totalElements: items.length,
      );
    }
    return const FeaturedToiletPage(items: [], page: 0, totalPages: 0, totalElements: 0);
  }
}

class FeaturedToiletPage {
  final List<FeaturedToilet> items;
  final int page;
  final int totalPages;
  final int totalElements;

  const FeaturedToiletPage({
    required this.items,
    required this.page,
    required this.totalPages,
    required this.totalElements,
  });
}
