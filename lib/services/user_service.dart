import 'package:dio/dio.dart';
import '../config/backend_config.dart';
import '../models/models.dart';
import 'api_response.dart';

class UserService {
  static final UserService _instance = UserService._internal();
  factory UserService() => _instance;
  UserService._internal() : _dio = _createDio();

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

  /// 获取当前登录用户的信息
  /// 
  /// 返回: 包含用户信息的 ApiResponse
  Future<ApiResponse<User>> getCurrentUser() async {
    try {
      final response = await _dio.get('/api/v1/users/me');
      final user = User.fromJson(response.data as Map<String, dynamic>);
      return ApiResponse.success(user, message: '获取用户信息成功');
    } catch (_) {
      return ApiResponse.error('获取用户信息失败');
    }
  }

  /// 更新用户个人资料
  /// 
  /// 参数:
  /// - [name] 用户名（可选）
  /// - [avatarUrl] 头像 URL（可选）
  /// 
  /// 返回: 包含更新后用户信息的 ApiResponse
  Future<ApiResponse<User>> updateProfile({
    String? name,
    String? avatarUrl,
  }) async {
    try {
      final response = await _dio.patch(
        '/api/v1/users/me',
        data: {
          'name': name,
          'avatarUrl': avatarUrl,
        },
      );
      final user = User.fromJson(response.data as Map<String, dynamic>);
      return ApiResponse.success(user, message: '更新个人信息成功');
    } catch (_) {
      return ApiResponse.error('更新个人信息失败');
    }
  }

  /// 获取用户统计数据
  /// 
  /// 参数:
  /// - [userId] 用户 ID
  /// 
  /// 返回: 包含用户统计数据的 ApiResponse（贡献数、收藏数、评论数）
  Future<ApiResponse<UserStats>> getUserStats(String userId) async {
    try {
      final response = await _dio.get('/api/v1/users/$userId/stats');
      final stats = UserStats.fromJson(response.data as Map<String, dynamic>);
      return ApiResponse.success(stats, message: '获取用户统计成功');
    } catch (_) {
      return ApiResponse.error('获取用户统计失败');
    }
  }

  /// 获取用户的成就列表
  /// 
  /// 参数:
  /// - [userId] 用户 ID
  /// 
  /// 返回: 包含成就列表的 ApiResponse
  Future<ApiResponse<List<Achievement>>> getAchievements(String userId) async {
    try {
      final response = await _dio.get('/api/v1/users/$userId/achievements');
      final list = _extractList(response.data);
      final achievements = list.map((e) => Achievement.fromJson(e)).toList();
      return ApiResponse.success(achievements, message: '获取成就列表成功');
    } catch (_) {
      return ApiResponse.error('获取成就列表失败');
    }
  }

  /// 增加用户积分
  /// 
  /// 参数:
  /// - [points] 要增加的积分数
  /// 
  /// 返回: 包含新的总积分的 ApiResponse
  Future<ApiResponse<int>> addPoints(int points) async {
    try {
      final response = await _dio.post(
        '/api/v1/users/1/points',
        data: {'delta': points},
      );
      final value = response.data as int;
      return ApiResponse.success(value, message: '积分增加成功');
    } catch (_) {
      return ApiResponse.error('积分增加失败');
    }
  }

  List<Map<String, dynamic>> _extractList(dynamic data) {
    if (data is List) {
      return List<Map<String, dynamic>>.from(data);
    }
    if (data is Map<String, dynamic> && data['content'] is List) {
      return List<Map<String, dynamic>>.from(data['content'] as List);
    }
    return <Map<String, dynamic>>[];
  }
}
