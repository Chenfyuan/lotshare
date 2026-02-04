import '../models/models.dart';
import 'api_response.dart';

class UserService {
  static final UserService _instance = UserService._internal();
  factory UserService() => _instance;
  UserService._internal();

  /// 获取当前登录用户的信息
  /// 
  /// 返回: 包含用户信息的 ApiResponse
  Future<ApiResponse<User>> getCurrentUser() async {
    await Future.delayed(const Duration(milliseconds: 300));

    final mockUser = User(
      id: '1',
      name: '张三',
      avatarUrl: null,
      level: 'LV.5 探索者',
      points: 1250,
      stats: UserStats(
        contributions: 23,
        favorites: 45,
        reviews: 18,
      ),
      achievements: [
        Achievement(
          id: 'a1',
          title: '首次贡献',
          description: '完成第一次地点贡献',
          iconUrl: 'https://via.placeholder.com/100',
          earnedAt: DateTime.now().subtract(const Duration(days: 30)),
        ),
        Achievement(
          id: 'a2',
          title: '热心助人',
          description: '累计贡献10个地点',
          iconUrl: 'https://via.placeholder.com/100',
          earnedAt: DateTime.now().subtract(const Duration(days: 15)),
        ),
      ],
    );

    return ApiResponse.success(
      mockUser,
      message: '获取用户信息成功',
    );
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
    await Future.delayed(const Duration(milliseconds: 500));

    final updatedUser = User(
      id: '1',
      name: name ?? '张三',
      avatarUrl: avatarUrl,
      level: 'LV.5 探索者',
      points: 1250,
      stats: UserStats(
        contributions: 23,
        favorites: 45,
        reviews: 18,
      ),
      achievements: [],
    );

    return ApiResponse.success(
      updatedUser,
      message: '更新个人信息成功',
    );
  }

  /// 获取用户统计数据
  /// 
  /// 参数:
  /// - [userId] 用户 ID
  /// 
  /// 返回: 包含用户统计数据的 ApiResponse（贡献数、收藏数、评论数）
  Future<ApiResponse<UserStats>> getUserStats(String userId) async {
    await Future.delayed(const Duration(milliseconds: 300));

    final mockStats = UserStats(
      contributions: 23,
      favorites: 45,
      reviews: 18,
    );

    return ApiResponse.success(
      mockStats,
      message: '获取用户统计成功',
    );
  }

  /// 获取用户的成就列表
  /// 
  /// 参数:
  /// - [userId] 用户 ID
  /// 
  /// 返回: 包含成就列表的 ApiResponse
  Future<ApiResponse<List<Achievement>>> getAchievements(String userId) async {
    await Future.delayed(const Duration(milliseconds: 400));

    final mockAchievements = [
      Achievement(
        id: 'a1',
        title: '首次贡献',
        description: '完成第一次地点贡献',
        iconUrl: 'https://via.placeholder.com/100',
        earnedAt: DateTime.now().subtract(const Duration(days: 30)),
      ),
      Achievement(
        id: 'a2',
        title: '热心助人',
        description: '累计贡献10个地点',
        iconUrl: 'https://via.placeholder.com/100',
        earnedAt: DateTime.now().subtract(const Duration(days: 15)),
      ),
      Achievement(
        id: 'a3',
        title: '评论达人',
        description: '累计发表20条评论',
        iconUrl: 'https://via.placeholder.com/100',
        earnedAt: DateTime.now().subtract(const Duration(days: 7)),
      ),
    ];

    return ApiResponse.success(
      mockAchievements,
      message: '获取成就列表成功',
    );
  }

  /// 增加用户积分
  /// 
  /// 参数:
  /// - [points] 要增加的积分数
  /// 
  /// 返回: 包含新的总积分的 ApiResponse
  Future<ApiResponse<int>> addPoints(int points) async {
    await Future.delayed(const Duration(milliseconds: 200));

    final newPoints = 1250 + points;

    return ApiResponse.success(
      newPoints,
      message: '积分增加成功',
    );
  }
}
