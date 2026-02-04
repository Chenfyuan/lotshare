# Lotshare API 集成指南

## 📋 目录

- [项目概述](#项目概述)
- [技术栈](#技术栈)
- [项目结构](#项目结构)
- [数据模型](#数据模型)
- [API Services](#api-services)
- [页面集成](#页面集成)
- [后续接入真实 API](#后续接入真实-api)

---

## 项目概述

**Lotshare** 是一个基于 Flutter 开发的洗手间共享应用，符合 Material Design 3 规范。应用包含五个主要功能模块：

1. **探索页面** - 地图查看附近洗手间
2. **列表页面** - 洗手间列表浏览
3. **发布页面** - 贡献新的洗手间位置
4. **收藏页面** - 我的收藏列表
5. **个人中心** - 用户信息和统计

---

## 技术栈

### 核心框架
- **Flutter SDK**: >=3.0.0 <4.0.0
- **Material Design 3**: 现代化 UI 设计

### 主要依赖
```yaml
dependencies:
  flutter_map: ^6.1.0          # 地图组件（OpenStreetMap）
  latlong2: ^0.9.0             # 经纬度处理
  image_picker: ^1.0.7         # 图片选择和拍照
```

### 架构模式
- **MVC 模式**: Model-View-Controller
- **Service 层**: 统一的 API 调用封装
- **单例模式**: Service 类使用单例模式

---

## 项目结构

```
lib/
├── main.dart                    # 应用入口
├── models/                      # 数据模型
│   ├── location.dart           # 位置模型
│   ├── user.dart               # 用户模型
│   ├── review.dart             # 评论模型
│   ├── publish_form.dart       # 发布表单模型
│   └── models.dart             # 统一导出
├── services/                    # API 服务层
│   ├── api_response.dart       # API 响应封装
│   ├── location_service.dart   # 位置相关 API
│   ├── user_service.dart       # 用户相关 API
│   ├── review_service.dart     # 评论相关 API
│   └── services.dart           # 统一导出
├── data/                        # 数据层
│   └── mock_data.dart          # 模拟数据
└── pages/                       # 页面
    ├── explore_page.dart       # 探索页面
    ├── list_page.dart          # 列表页面
    ├── publish_page.dart       # 发布页面
    ├── favorites_page.dart     # 收藏页面
    └── profile_page.dart       # 个人中心
```

---

## 数据模型

### 1. Location（位置模型）

```dart
class Location {
  final String id;                    // 位置 ID
  final String name;                  // 名称
  final String address;               // 地址
  final double latitude;              // 纬度
  final double longitude;             // 经度
  final double rating;                // 评分
  final int reviewCount;              // 评论数
  final String? imageUrl;             // 图片 URL
  final List<String> facilities;      // 设施列表
  final List<String> tags;            // 标签列表
  final String? status;               // 状态（开放中/关闭）
  final String? distance;             // 距离
  final bool isFavorite;              // 是否收藏
  final bool isRecommended;           // 是否推荐
  final String? openingHours;         // 营业时间
  final String? description;          // 描述
}
```

**支持的方法**:
- `fromJson()` - JSON 反序列化
- `toJson()` - JSON 序列化
- `copyWith()` - 创建副本并修改部分字段

### 2. User（用户模型）

```dart
class User {
  final String id;                    // 用户 ID
  final String name;                  // 用户名
  final String? avatarUrl;            // 头像 URL
  final String level;                 // 等级
  final int points;                   // 积分
  final UserStats stats;              // 统计数据
  final List<Achievement> achievements; // 成就列表
}

class UserStats {
  final int contributions;            // 贡献数
  final int favorites;                // 收藏数
  final int reviews;                  // 评论数
}

class Achievement {
  final String id;                    // 成就 ID
  final String title;                 // 标题
  final String description;           // 描述
  final String iconUrl;               // 图标 URL
  final DateTime earnedAt;            // 获得时间
}
```

### 3. Review（评论模型）

```dart
class Review {
  final String id;                    // 评论 ID
  final String locationId;            // 位置 ID
  final String userId;                // 用户 ID
  final String userName;              // 用户名
  final String? userAvatarUrl;        // 用户头像
  final double rating;                // 评分
  final String? comment;              // 评论内容
  final List<String> photos;          // 照片列表
  final DateTime createdAt;           // 创建时间
  final int likeCount;                // 点赞数
  final bool isLiked;                 // 是否已点赞
}
```

### 4. PublishForm（发布表单模型）

```dart
class PublishForm {
  final List<String> photoPaths;      // 照片路径列表
  final double? latitude;             // 纬度
  final double? longitude;            // 经度
  final String? address;              // 地址
  final List<String> selectedFacilities; // 选中的设施
  final int rating;                   // 评分
  final String? description;          // 描述
  
  bool get isValid;                   // 表单验证
}
```

---

## API Services

### 统一响应格式

所有 API 使用统一的响应格式：

```dart
class ApiResponse<T> {
  final bool success;      // 请求是否成功
  final T? data;          // 返回的数据
  final String? message;  // 提示信息
  final int? code;        // 状态码
}
```

### 1. LocationService（位置服务）

```dart
final locationService = LocationService();

// 获取附近位置
final response = await locationService.getNearbyLocations(
  latitude: 31.2304,
  longitude: 121.4737,
  radius: 5.0,
);

// 获取位置详情
final response = await locationService.getLocationById('loc123');

// 搜索位置
final response = await locationService.searchLocations(
  keyword: '人民广场',
  facilities: ['有纸巾', '无障碍'],
  minRating: 4.0,
);

// 创建新位置
final response = await locationService.createLocation(
  name: '新洗手间',
  address: '上海市...',
  latitude: 31.2304,
  longitude: 121.4737,
  facilities: ['有纸巾', '免费'],
  rating: 5,
  photoPaths: ['path1.jpg', 'path2.jpg'],
  description: '环境很好',
);

// 切换收藏状态
final response = await locationService.toggleFavorite('loc123');

// 获取收藏列表
final response = await locationService.getFavorites();
```

### 2. UserService（用户服务）

```dart
final userService = UserService();

// 获取当前用户信息
final response = await userService.getCurrentUser();

// 更新个人资料
final response = await userService.updateProfile(
  name: '新名字',
  avatarUrl: 'https://...',
);

// 获取用户统计
final response = await userService.getUserStats('user123');

// 获取成就列表
final response = await userService.getAchievements('user123');

// 增加积分
final response = await userService.addPoints(100);
```

### 3. ReviewService（评论服务）

```dart
final reviewService = ReviewService();

// 获取位置评论
final response = await reviewService.getLocationReviews('loc123');

// 发布评论
final response = await reviewService.createReview(
  locationId: 'loc123',
  rating: 4.5,
  comment: '环境很好！',
  photos: ['photo1.jpg', 'photo2.jpg'],
);

// 点赞/取消点赞
final response = await reviewService.toggleLike('review123');

// 删除评论
final response = await reviewService.deleteReview('review123');

// 获取用户评论
final response = await reviewService.getUserReviews('user123');
```

---

## 页面集成

### 通用模式

所有页面都遵循以下模式：

```dart
class MyPage extends StatefulWidget {
  @override
  State<MyPage> createState() => _MyPageState();
}

class _MyPageState extends State<MyPage> {
  final MyService _service = MyService();
  List<MyModel> _data = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final response = await _service.getData();

    if (mounted) {
      setState(() {
        _isLoading = false;
        if (response.success) {
          _data = response.data ?? [];
        } else {
          _errorMessage = response.message ?? '加载失败';
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null) {
      return Center(
        child: Column(
          children: [
            Text(_errorMessage!),
            ElevatedButton(
              onPressed: _loadData,
              child: Text('重试'),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView(...),
    );
  }
}
```

### 1. FavoritesPage（收藏页面）

**使用的 API**:
- `LocationService.getFavorites()`

**功能**:
- 显示收藏的洗手间列表
- 支持下拉刷新
- 显示位置名称、评分、地址、标签、状态

### 2. ListPage（列表页面）

**使用的 API**:
- `LocationService.getNearbyLocations()`

**功能**:
- 显示附近洗手间列表
- 搜索栏和筛选标签
- 支持下拉刷新
- 显示推荐标签、设施图标、距离

### 3. ProfilePage（个人中心）

**使用的 API**:
- `UserService.getCurrentUser()`

**功能**:
- 显示用户信息（名称、等级、积分）
- 显示统计数据（贡献、评论、收藏）
- 支持下拉刷新
- 账户和设置菜单

### 4. ExplorePage（探索页面）

**使用的地图**:
- `flutter_map` (OpenStreetMap)

**功能**:
- 地图显示附近洗手间
- 搜索栏和筛选标签
- 位置标记
- 底部抽屉显示详情

### 5. PublishPage（发布页面）

**使用的 API**:
- `LocationService.createLocation()`
- `image_picker` 选择照片

**功能**:
- 照片上传（最多5张）
- 位置选择
- 设施多选
- 星级评分
- 描述输入

---

## 后续接入真实 API

### 步骤 1: 添加 HTTP 依赖

```yaml
dependencies:
  http: ^1.1.0
```

### 步骤 2: 修改 Service 实现

以 `LocationService` 为例：

```dart
import 'package:http/http.dart' as http;
import 'dart:convert';

class LocationService {
  static const String baseUrl = 'https://api.yourapp.com';
  
  Future<ApiResponse<List<Location>>> getNearbyLocations({
    required double latitude,
    required double longitude,
    double radius = 5.0,
  }) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/locations/nearby').replace(queryParameters: {
          'lat': latitude.toString(),
          'lng': longitude.toString(),
          'radius': radius.toString(),
        }),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer YOUR_TOKEN',
        },
      );

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        final locations = (json['data'] as List)
            .map((e) => Location.fromJson(e))
            .toList();
        return ApiResponse.success(locations, message: json['message']);
      } else {
        return ApiResponse.error('请求失败: ${response.statusCode}');
      }
    } catch (e) {
      return ApiResponse.error('网络错误: $e');
    }
  }
}
```

### 步骤 3: 添加认证

创建 `AuthService`:

```dart
class AuthService {
  static String? _token;
  
  static String? get token => _token;
  
  static void setToken(String token) {
    _token = token;
  }
  
  static Map<String, String> get headers => {
    'Content-Type': 'application/json',
    if (_token != null) 'Authorization': 'Bearer $_token',
  };
}
```

在 Service 中使用：

```dart
headers: AuthService.headers,
```

### 步骤 4: 错误处理

```dart
try {
  final response = await http.get(...);
  
  if (response.statusCode == 200) {
    // 成功
  } else if (response.statusCode == 401) {
    return ApiResponse.error('未授权，请重新登录', code: 401);
  } else if (response.statusCode == 404) {
    return ApiResponse.error('资源不存在', code: 404);
  } else {
    return ApiResponse.error('请求失败', code: response.statusCode);
  }
} on SocketException {
  return ApiResponse.error('网络连接失败');
} on TimeoutException {
  return ApiResponse.error('请求超时');
} catch (e) {
  return ApiResponse.error('未知错误: $e');
}
```

---

## 最佳实践

### 1. 使用环境变量

```dart
class AppConfig {
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://api.yourapp.com',
  );
}
```

### 2. 添加日志

```dart
import 'package:logger/logger.dart';

final logger = Logger();

Future<ApiResponse<T>> _request<T>(...) async {
  logger.d('Request: $url');
  final response = await http.get(url);
  logger.d('Response: ${response.body}');
  return ...;
}
```

### 3. 缓存策略

```dart
class CacheService {
  static final Map<String, dynamic> _cache = {};
  
  static T? get<T>(String key) => _cache[key] as T?;
  
  static void set<T>(String key, T value) {
    _cache[key] = value;
  }
}
```

### 4. 状态管理（可选）

考虑使用状态管理方案：
- **Provider** - 简单易用
- **Riverpod** - Provider 的改进版
- **Bloc** - 适合大型项目

---

## 常见问题

### Q: 如何处理图片上传？

```dart
Future<ApiResponse<String>> uploadImage(File image) async {
  var request = http.MultipartRequest(
    'POST',
    Uri.parse('$baseUrl/upload'),
  );
  
  request.files.add(
    await http.MultipartFile.fromPath('image', image.path),
  );
  
  var response = await request.send();
  var responseData = await response.stream.bytesToString();
  
  if (response.statusCode == 200) {
    final json = jsonDecode(responseData);
    return ApiResponse.success(json['url']);
  } else {
    return ApiResponse.error('上传失败');
  }
}
```

### Q: 如何实现分页？

```dart
Future<ApiResponse<List<Location>>> getLocations({
  int page = 1,
  int pageSize = 20,
}) async {
  final response = await http.get(
    Uri.parse('$baseUrl/locations').replace(queryParameters: {
      'page': page.toString(),
      'pageSize': pageSize.toString(),
    }),
  );
  // ...
}
```

### Q: 如何处理 Token 过期？

```dart
Future<ApiResponse<T>> _requestWithRetry<T>(...) async {
  var response = await _request<T>(...);
  
  if (response.code == 401) {
    // Token 过期，刷新 Token
    await AuthService.refreshToken();
    // 重试请求
    response = await _request<T>(...);
  }
  
  return response;
}
```

---

## 总结

本文档提供了 Lotshare 应用的完整 API 集成指南，包括：

✅ 清晰的项目结构
✅ 完整的数据模型定义
✅ 统一的 API Service 封装
✅ 页面集成示例
✅ 真实 API 接入指南

所有代码都已准备好，可以直接使用模拟数据进行开发和测试，后续只需修改 Service 层即可无缝接入真实 API。
