import 'package:dio/dio.dart';
import '../config/backend_config.dart';
import '../models/models.dart';
import 'api_response.dart';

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
      final response = await _dio.post(
        '/api/v1/locations/$locationId/reviews',
        data: {
          'userId': '1',
          'userName': '张三',
          'userAvatarUrl': null,
          'rating': rating,
          'comment': comment,
          'photos': photos ?? [],
        },
      );
      final review = Review.fromJson(response.data as Map<String, dynamic>);
      return ApiResponse.success(review, message: '评论发布成功');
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
  Future<ApiResponse<bool>> toggleLike(String reviewId, {required bool liked}) async {
    try {
      await _dio.post(
        '/api/v1/reviews/$reviewId/like',
        data: {'liked': liked},
      );
      return ApiResponse.success(true, message: '点赞状态已更新');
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
  Future<ApiResponse<bool>> reportReview(String reviewId, {String? reason}) async {
    try {
      await _dio.post(
        '/api/v1/reviews/$reviewId/report',
        data: {'reason': reason},
      );
      return ApiResponse.success(true, message: '举报已提交');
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
      await _dio.delete('/api/v1/reviews/$reviewId');
      return ApiResponse.success(true, message: '评论删除成功');
    } catch (_) {
      return ApiResponse.error('评论删除失败');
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
    } catch (_) {
      return ApiResponse.error('获取用户评论失败');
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
