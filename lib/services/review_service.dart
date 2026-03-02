import 'package:dio/dio.dart';
import '../config/backend_config.dart';
import '../models/models.dart';
import 'api_response.dart';
import 'user_service.dart';

class ReviewService {
  static final ReviewService _instance = ReviewService._internal();
  factory ReviewService() => _instance;
  ReviewService._internal() : _dio = _createDio();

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
  final UserService _userService = UserService();

  /// 获取指定位置的评论列表
  ///
  /// 参数:
  /// - [locationId] 位置 ID
  ///
  /// 返回: 包含评论列表的 ApiResponse
  Future<ApiResponse<List<Review>>> getLocationReviews(
    String locationId, {
    String sort = 'latest',
  }) async {
    try {
      final response = await _dio.get(
        '/api/v1/locations/$locationId/reviews',
        queryParameters: {'sort': sort},
      );
      final data = response.data;
      final list = _extractList(data);
      final reviews = list.map((e) => Review.fromJson(e)).toList();
      return ApiResponse.success(reviews, message: '获取评论列表成功');
    } catch (_) {
      return ApiResponse.error('获取评论列表失败');
    }
  }

  /// 批量获取多个地点的评论数量，用于列表卡片展示计数。
  Future<ApiResponse<Map<String, int>>> getLocationReviewCounts(
    List<String> locationIds,
  ) async {
    final normalized = locationIds
        .where((id) => id.trim().isNotEmpty)
        .map((id) => id.trim())
        .toSet()
        .toList();
    if (normalized.isEmpty) {
      return ApiResponse.success(<String, int>{}, message: '无可统计地点');
    }
    try {
      final response = await _dio.get(
        '/api/v1/reviews/counts',
        queryParameters: {'locationIds': normalized},
      );
      final data = response.data;
      final list = _extractList(data);
      final result = <String, int>{};
      for (final item in list) {
        final locationId = item['locationId'] as String?;
        final rawCount = item['count'];
        if (locationId == null || locationId.isEmpty) continue;
        result[locationId] = rawCount is num ? rawCount.toInt() : 0;
      }
      return ApiResponse.success(result, message: '获取评论数量成功');
    } on DioException catch (e) {
      return ApiResponse.error(_extractDioMessage(e, fallback: '获取评论数量失败'));
    } catch (_) {
      return ApiResponse.error('获取评论数量失败');
    }
  }

  /// 创建新的评论
  ///
  /// 参数:
  /// - [locationId] 位置 ID
  /// - [rating] 评分（1.0-5.0）
  /// - [comment] 评论内容（可选）
  /// - [photos] 照片路径列表（可选）
  ///
  /// 返回: 包含新创建评论的 ApiResponse
  Future<ApiResponse<Review>> createReview({
    required String locationId,
    required double rating,
    String? comment,
    List<String>? photos,
  }) async {
    try {
      final author = await _resolveAuthorInfo();
      final response = await _dio.post(
        '/api/v1/locations/$locationId/reviews',
        data: {
          'userId': author.userId,
          'userName': author.userName,
          'userAvatarUrl': author.userAvatarUrl,
          'rating': rating,
          'comment': comment,
          'photos': photos ?? [],
        },
      );
      final review = Review.fromJson(response.data as Map<String, dynamic>);
      return ApiResponse.success(review, message: '评论发布成功');
    } on DioException catch (e) {
      return ApiResponse.error(_extractDioMessage(e, fallback: '评论发布失败'));
    } catch (_) {
      return ApiResponse.error('评论发布失败');
    }
  }

  /// 切换评论的点赞状态
  ///
  /// 参数:
  /// - [reviewId] 评论 ID
  ///
  /// 返回: 包含操作结果的 ApiResponse（true 表示成功）
  Future<ApiResponse<bool>> toggleLike(String reviewId,
      {required bool liked}) async {
    try {
      await _dio.post(
        '/api/v1/reviews/$reviewId/like',
        data: {'liked': liked},
      );
      return ApiResponse.success(true, message: '点赞状态已更新');
    } on DioException catch (e) {
      return ApiResponse.error(_extractDioMessage(e, fallback: '点赞失败'));
    } catch (_) {
      return ApiResponse.error('点赞失败');
    }
  }

  /// 举报评论
  ///
  /// 参数:
  /// - [reviewId] 评论 ID
  /// - [reason] 举报原因（可选）
  ///
  /// 返回: 包含操作结果的 ApiResponse（true 表示成功）
  Future<ApiResponse<bool>> reportReview(String reviewId,
      {String? reason}) async {
    try {
      await _dio.post(
        '/api/v1/reviews/$reviewId/report',
        data: {'reason': reason},
      );
      return ApiResponse.success(true, message: '举报已提交');
    } on DioException catch (e) {
      return ApiResponse.error(_extractDioMessage(e, fallback: '举报失败'));
    } catch (_) {
      return ApiResponse.error('举报失败');
    }
  }

  /// 删除评论
  ///
  /// 参数:
  /// - [reviewId] 评论 ID
  ///
  /// 返回: 包含操作结果的 ApiResponse（true 表示删除成功）
  Future<ApiResponse<bool>> deleteReview(String reviewId) async {
    try {
      final author = await _resolveAuthorInfo();
      await _dio.delete(
        '/api/v1/reviews/$reviewId',
        queryParameters: {'userId': author.userId},
      );
      return ApiResponse.success(true, message: '评论删除成功');
    } on DioException catch (e) {
      return ApiResponse.error(_extractDioMessage(e, fallback: '评论删除失败'));
    } catch (_) {
      return ApiResponse.error('评论删除失败');
    }
  }

  /// 修改评论内容（仅作者可修改）
  ///
  /// 参数:
  /// - [reviewId] 评论 ID
  /// - [rating] 评分（1.0-5.0）
  /// - [comment] 评论内容（可选）
  /// - [photos] 照片路径列表（可选）
  ///
  /// 返回: 包含更新后评论的 ApiResponse
  Future<ApiResponse<Review>> updateReview({
    required String reviewId,
    required double rating,
    String? comment,
    List<String>? photos,
  }) async {
    try {
      final author = await _resolveAuthorInfo();
      final response = await _dio.patch(
        '/api/v1/reviews/$reviewId',
        data: {
          'userId': author.userId,
          'rating': rating,
          'comment': comment,
          'photos': photos ?? [],
        },
      );
      final review = Review.fromJson(response.data as Map<String, dynamic>);
      return ApiResponse.success(review, message: '评论修改成功');
    } on DioException catch (e) {
      return ApiResponse.error(_extractDioMessage(e, fallback: '评论修改失败'));
    } catch (_) {
      return ApiResponse.error('评论修改失败');
    }
  }

  /// 获取指定用户的所有评论
  ///
  /// 参数:
  /// - [userId] 用户 ID
  ///
  /// 返回: 包含用户评论列表的 ApiResponse
  Future<ApiResponse<List<Review>>> getUserReviews(String userId) async {
    try {
      final response = await _dio.get('/api/v1/users/$userId/reviews');
      final data = response.data;
      final list = _extractList(data);
      final reviews = list.map((e) => Review.fromJson(e)).toList();
      return ApiResponse.success(reviews, message: '获取用户评论成功');
    } on DioException catch (e) {
      return ApiResponse.error(_extractDioMessage(e, fallback: '获取用户评论失败'));
    } catch (_) {
      return ApiResponse.error('获取用户评论失败');
    }
  }

  Future<_ReviewAuthorInfo> _resolveAuthorInfo() async {
    final response = await _userService.getCurrentUser();
    final user = response.data;
    if (response.success && user != null) {
      return _ReviewAuthorInfo(
        userId: user.id,
        userName: user.name,
        userAvatarUrl: user.avatarUrl,
      );
    }
    return const _ReviewAuthorInfo(
      userId: '1',
      userName: '匿名用户',
      userAvatarUrl: null,
    );
  }

  String _extractDioMessage(DioException error, {required String fallback}) {
    final data = error.response?.data;
    if (data is Map<String, dynamic>) {
      final message = data['message'];
      if (message is String && message.isNotEmpty) {
        return message;
      }
      final errorText = data['error'];
      if (errorText is String && errorText.isNotEmpty) {
        return errorText;
      }
    }
    if (error.message != null && error.message!.isNotEmpty) {
      return error.message!;
    }
    return fallback;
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

class _ReviewAuthorInfo {
  const _ReviewAuthorInfo({
    required this.userId,
    required this.userName,
    required this.userAvatarUrl,
  });

  final String userId;
  final String userName;
  final String? userAvatarUrl;
}
