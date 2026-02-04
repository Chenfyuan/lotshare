import '../models/models.dart';
import 'api_response.dart';

class ReviewService {
  static final ReviewService _instance = ReviewService._internal();
  factory ReviewService() => _instance;
  ReviewService._internal();

  /// 获取指定位置的评论列表
  /// 
  /// 参数:
  /// - [locationId] 位置 ID
  /// 
  /// 返回: 包含评论列表的 ApiResponse
  Future<ApiResponse<List<Review>>> getLocationReviews(String locationId) async {
    await Future.delayed(const Duration(milliseconds: 400));

    final mockReviews = [
      Review(
        id: 'r1',
        locationId: locationId,
        userId: 'u1',
        userName: '李四',
        userAvatarUrl: null,
        rating: 5.0,
        comment: '非常干净整洁，设施齐全，强烈推荐！',
        photos: [
          'https://via.placeholder.com/300',
          'https://via.placeholder.com/300',
        ],
        createdAt: DateTime.now().subtract(const Duration(days: 2)),
        likeCount: 12,
        isLiked: false,
      ),
      Review(
        id: 'r2',
        locationId: locationId,
        userId: 'u2',
        userName: '王五',
        userAvatarUrl: null,
        rating: 4.0,
        comment: '位置很方便，就是人有点多。',
        photos: [],
        createdAt: DateTime.now().subtract(const Duration(days: 5)),
        likeCount: 8,
        isLiked: true,
      ),
      Review(
        id: 'r3',
        locationId: locationId,
        userId: 'u3',
        userName: '赵六',
        userAvatarUrl: null,
        rating: 4.5,
        comment: '环境不错，有母婴室，很贴心。',
        photos: ['https://via.placeholder.com/300'],
        createdAt: DateTime.now().subtract(const Duration(days: 10)),
        likeCount: 5,
        isLiked: false,
      ),
    ];

    return ApiResponse.success(
      mockReviews,
      message: '获取评论列表成功',
    );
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
    await Future.delayed(const Duration(milliseconds: 600));

    final newReview = Review(
      id: 'r${DateTime.now().millisecondsSinceEpoch}',
      locationId: locationId,
      userId: '1',
      userName: '张三',
      userAvatarUrl: null,
      rating: rating,
      comment: comment,
      photos: photos ?? [],
      createdAt: DateTime.now(),
      likeCount: 0,
      isLiked: false,
    );

    return ApiResponse.success(
      newReview,
      message: '评论发布成功',
    );
  }

  /// 切换评论的点赞状态
  /// 
  /// 参数:
  /// - [reviewId] 评论 ID
  /// 
  /// 返回: 包含操作结果的 ApiResponse（true 表示成功）
  Future<ApiResponse<bool>> toggleLike(String reviewId) async {
    await Future.delayed(const Duration(milliseconds: 200));

    return ApiResponse.success(
      true,
      message: '点赞状态已更新',
    );
  }

  /// 举报评论
  /// 
  /// 参数:
  /// - [reviewId] 评论 ID
  /// - [reason] 举报原因（可选）
  /// 
  /// 返回: 包含操作结果的 ApiResponse（true 表示成功）
  Future<ApiResponse<bool>> reportReview(String reviewId, {String? reason}) async {
    await Future.delayed(const Duration(milliseconds: 300));

    return ApiResponse.success(
      true,
      message: '举报已提交',
    );
  }

  /// 删除评论
  /// 
  /// 参数:
  /// - [reviewId] 评论 ID
  /// 
  /// 返回: 包含操作结果的 ApiResponse（true 表示删除成功）
  Future<ApiResponse<bool>> deleteReview(String reviewId) async {
    await Future.delayed(const Duration(milliseconds: 300));

    return ApiResponse.success(
      true,
      message: '评论删除成功',
    );
  }

  /// 获取指定用户的所有评论
  /// 
  /// 参数:
  /// - [userId] 用户 ID
  /// 
  /// 返回: 包含用户评论列表的 ApiResponse
  Future<ApiResponse<List<Review>>> getUserReviews(String userId) async {
    await Future.delayed(const Duration(milliseconds: 400));

    final mockReviews = [
      Review(
        id: 'r1',
        locationId: 'l1',
        userId: userId,
        userName: '张三',
        userAvatarUrl: null,
        rating: 5.0,
        comment: '非常好的地方！',
        photos: [],
        createdAt: DateTime.now().subtract(const Duration(days: 3)),
        likeCount: 15,
        isLiked: false,
      ),
      Review(
        id: 'r2',
        locationId: 'l2',
        userId: userId,
        userName: '张三',
        userAvatarUrl: null,
        rating: 4.0,
        comment: '还不错',
        photos: ['https://via.placeholder.com/300'],
        createdAt: DateTime.now().subtract(const Duration(days: 7)),
        likeCount: 8,
        isLiked: false,
      ),
    ];

    return ApiResponse.success(
      mockReviews,
      message: '获取用户评论成功',
    );
  }
}
