import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';
import 'api_response.dart';

class LocationService {
  static final LocationService _instance = LocationService._internal();
  factory LocationService() => _instance;
  LocationService._internal();
  static const String _favoritesKey = 'favorite_locations';

  /// 获取附近的洗手间位置列表
  /// 
  /// 参数:
  /// - [latitude] 纬度
  /// - [longitude] 经度
  /// - [radius] 搜索半径（公里），默认 5.0
  /// 
  /// 返回: 包含位置列表的 ApiResponse
  Future<ApiResponse<List<Location>>> getNearbyLocations({
    required double latitude,
    required double longitude,
    double radius = 5.0,
  }) async {
    await Future.delayed(const Duration(milliseconds: 500));

    final mockLocations = [
      Location(
        id: '1',
        name: '人民广场公共洗手间',
        address: '黄浦区南京西路128号',
        latitude: 31.2304,
        longitude: 121.4737,
        rating: 4.5,
        reviewCount: 128,
        imageUrl: 'https://via.placeholder.com/400x250',
        facilities: ['有纸巾', '无障碍', '免费'],
        tags: ['无障碍', '150m'],
        status: '开放中',
        distance: '150m',
        isFavorite: false,
        isRecommended: true,
        openingHours: '24小时',
        description: '位于人民广场地铁站附近，设施齐全，环境整洁。',
      ),
      Location(
        id: '2',
        name: 'K11 购物中心洗手间',
        address: '淮海中路300号地下二层',
        latitude: 31.2240,
        longitude: 121.4690,
        rating: 4.9,
        reviewCount: 256,
        imageUrl: 'https://via.placeholder.com/400x250',
        facilities: ['有纸巾', '有热水', '母婴室'],
        tags: ['母婴室', '450m'],
        distance: '450m',
        isFavorite: false,
        isRecommended: false,
        openingHours: '10:00-22:00',
        description: '商场内部洗手间，设施高档，有母婴室。',
      ),
      Location(
        id: '3',
        name: '静安寺地铁站洗手间',
        address: '静安区南京西路1686号',
        latitude: 31.2270,
        longitude: 121.4450,
        rating: 4.2,
        reviewCount: 89,
        imageUrl: 'https://via.placeholder.com/400x250',
        facilities: ['免费', '24小时'],
        tags: ['24小时', '800m'],
        distance: '800m',
        isFavorite: false,
        isRecommended: true,
        openingHours: '24小时',
        description: '地铁站内公共洗手间，免费使用。',
      ),
    ];

    return ApiResponse.success(
      mockLocations,
      message: '获取附近位置成功',
    );
  }

  /// 根据 ID 获取位置详情
  /// 
  /// 参数:
  /// - [id] 位置 ID
  /// 
  /// 返回: 包含位置详情的 ApiResponse
  Future<ApiResponse<Location>> getLocationById(String id) async {
    await Future.delayed(const Duration(milliseconds: 300));

    final mockLocation = Location(
      id: id,
      name: '人民广场公共洗手间',
      address: '黄浦区南京西路128号',
      latitude: 31.2304,
      longitude: 121.4737,
      rating: 4.5,
      reviewCount: 128,
      imageUrl: 'https://via.placeholder.com/400x250',
      facilities: ['有纸巾', '无障碍', '免费'],
      tags: ['无障碍', '150m'],
      status: '开放中',
      distance: '150m',
      isFavorite: false,
      isRecommended: true,
      openingHours: '24小时',
      description: '位于人民广场地铁站附近，设施齐全，环境整洁。',
    );

    return ApiResponse.success(
      mockLocation,
      message: '获取位置详情成功',
    );
  }

  /// 搜索洗手间位置
  /// 
  /// 参数:
  /// - [keyword] 搜索关键词
  /// - [facilities] 设施筛选条件（可选）
  /// - [minRating] 最低评分筛选（可选）
  /// 
  /// 返回: 包含搜索结果列表的 ApiResponse
  Future<ApiResponse<List<Location>>> searchLocations({
    required String keyword,
    List<String>? facilities,
    double? minRating,
  }) async {
    await Future.delayed(const Duration(milliseconds: 600));

    final mockResults = [
      Location(
        id: '1',
        name: '人民广场公共洗手间',
        address: '黄浦区南京西路128号',
        latitude: 31.2304,
        longitude: 121.4737,
        rating: 4.5,
        reviewCount: 128,
        imageUrl: 'https://via.placeholder.com/400x250',
        facilities: ['有纸巾', '无障碍', '免费'],
        tags: ['无障碍', '150m'],
        status: '开放中',
        distance: '150m',
        isFavorite: false,
        isRecommended: true,
        openingHours: '24小时',
      ),
    ];

    return ApiResponse.success(
      mockResults,
      message: '搜索成功',
    );
  }

  /// 创建新的洗手间位置（贡献新地点）
  /// 
  /// 参数:
  /// - [name] 位置名称
  /// - [address] 地址
  /// - [latitude] 纬度
  /// - [longitude] 经度
  /// - [facilities] 设施列表
  /// - [rating] 评分（1-5）
  /// - [photoPaths] 照片路径列表（可选）
  /// - [description] 描述信息（可选）
  /// 
  /// 返回: 包含新创建位置的 ApiResponse
  Future<ApiResponse<Location>> createLocation({
    required String name,
    required String address,
    required double latitude,
    required double longitude,
    required List<String> facilities,
    required int rating,
    List<String>? photoPaths,
    String? description,
  }) async {
    await Future.delayed(const Duration(milliseconds: 800));

    final newLocation = Location(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: name,
      address: address,
      latitude: latitude,
      longitude: longitude,
      rating: rating.toDouble(),
      reviewCount: 0,
      facilities: facilities,
      tags: [],
      status: '审核中',
      isFavorite: false,
      isRecommended: false,
      description: description,
    );

    return ApiResponse.success(
      newLocation,
      message: '提交成功，等待审核',
    );
  }

  /// 切换位置的收藏状态
  /// 
  /// 参数:
  /// - [locationId] 位置 ID
  /// 
  /// 返回: 包含操作结果的 ApiResponse（true 表示成功）
  Future<ApiResponse<bool>> toggleFavorite(String locationId) async {
    await Future.delayed(const Duration(milliseconds: 300));
    final favorites = await _loadFavorites();
    final exists = favorites.indexWhere((item) => item.id == locationId);
    if (exists >= 0) {
      favorites.removeAt(exists);
      await _saveFavorites(favorites);
      return ApiResponse.success(true, message: '已取消收藏');
    }
    return ApiResponse.error('未找到该收藏');
  }

  /// 获取用户收藏的位置列表
  /// 
  /// 返回: 包含收藏位置列表的 ApiResponse
  Future<ApiResponse<List<Location>>> getFavorites() async {
    await Future.delayed(const Duration(milliseconds: 400));
    final favorites = await _loadFavorites();
    return ApiResponse.success(
      favorites,
      message: '获取收藏列表成功',
    );
  }

  Future<ApiResponse<bool>> addFavorite(Location location) async {
    await Future.delayed(const Duration(milliseconds: 200));
    final favorites = await _loadFavorites();
    if (favorites.any((item) => item.id == location.id)) {
      return ApiResponse.success(true, message: '已在收藏中');
    }
    favorites.add(location.copyWith(isFavorite: true));
    await _saveFavorites(favorites);
    return ApiResponse.success(true, message: '已加入收藏');
  }

  Future<ApiResponse<bool>> removeFavorite(String locationId) async {
    await Future.delayed(const Duration(milliseconds: 200));
    final favorites = await _loadFavorites();
    favorites.removeWhere((item) => item.id == locationId);
    await _saveFavorites(favorites);
    return ApiResponse.success(true, message: '已取消收藏');
  }

  Future<List<Location>> _loadFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    final rawList = prefs.getStringList(_favoritesKey) ?? [];
    final favorites = <Location>[];
    for (final item in rawList) {
      try {
        final map = jsonDecode(item) as Map<String, dynamic>;
        favorites.add(Location.fromJson(map));
      } catch (_) {}
    }
    return favorites;
  }

  Future<void> _saveFavorites(List<Location> favorites) async {
    final prefs = await SharedPreferences.getInstance();
    final rawList =
        favorites.map((item) => jsonEncode(item.toJson())).toList();
    await prefs.setStringList(_favoritesKey, rawList);
  }
}
