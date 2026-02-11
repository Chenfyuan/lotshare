# LotShare（落坨翔子）

LotShare 是一个基于 Flutter 的跨平台移动端应用，聚焦附近公厕/洗手间查询、评价与收藏，并集成高德地图与定位。项目同时包含一个 Spring Boot 3+JPA 的后端服务，用于提供地铁线路、评论、必拉榜、用户等数据接口。

## 技术栈
- App: Flutter + Material Design 3
- 地图/定位: 高德 `amap_map` + `fl_amap`
- 网络: Dio
- 后端: Spring Boot 3 + Spring Data JPA + MariaDB

## 目录结构
```
lotshare/
├── lib/                 # Flutter 业务代码
├── assets/              # 图片等资源
├── android/ ios/        # 原生平台配置
├── backend/             # Spring Boot 后端服务
└── README.md
```

## 快速启动（Flutter）
1. 安装依赖
```bash
flutter pub get
```

2. 设置后端地址（可选）
```bash
flutter run --dart-define METRO_API_BASE=http://10.0.2.2:8081
```

3. 启动应用
```bash
flutter run
```

说明：
- Android 模拟器访问本机后端用 `http://10.0.2.2:8081`
- 真机需改为本机局域网 IP，例如 `http://192.168.1.100:8081`

后端地址配置位置：
`/Users/linwj44/windsurfProject/lotshare/lib/config/backend_config.dart`

## 快速启动（后端）
### 1) 准备 MariaDB
```sql
CREATE DATABASE metro DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
```

默认账号密码：
```
username: root
password: 123456
```

配置文件：
`/Users/linwj44/windsurfProject/lotshare/backend/src/main/resources/application.yml`

### 2) 启动服务
```bash
cd backend
./mvnw spring-boot:run
```

默认端口：`8081`

### 3) 导入/初始化数据
项目已提供示例 SQL：
```
backend/src/main/resources/sql/guangzhou_lines.sql
backend/src/main/resources/sql/featured_toilets_seed.sql
backend/src/main/resources/sql/featured_toilets_reviews_seed.sql
```

如需批量导入地铁数据，可使用接口：
```
POST /api/v1/import/metro
```

## 高德配置
高德 Key 配置文件：
`/Users/linwj44/windsurfProject/lotshare/lib/config/amap_config.dart`

需要替换：
- `androidKey`
- `iosKey`
- `webServiceKey`

## 主要接口（后端）
### 地铁数据
- `GET /api/v1/cities`
- `GET /api/v1/lines?cityCode=`
- `GET /api/v1/stations?cityCode=&lineCode=`

### 评论
- `GET /api/v1/locations/{locationId}/reviews?sort=latest|hot`
- `POST /api/v1/locations/{locationId}/reviews`
- `POST /api/v1/reviews/{reviewId}/like`
- `POST /api/v1/reviews/{reviewId}/report`

### 用户
- `GET /api/v1/users/me`
- `PATCH /api/v1/users/me`
- `GET /api/v1/users/{id}/stats`
- `GET /api/v1/users/{id}/achievements`

### 必拉榜
- `GET /api/v1/featured-toilets?province=&city=&keyword=&page=&size=`
- `GET /api/v1/featured-toilets/{id}`

## 常见问题
### App 调用后端时报 Connection refused
确认：
- 后端是否已启动
- `METRO_API_BASE` 是否指向正确 IP
- 真机与电脑在同一局域网

### iOS 模拟器无法运行高德 SDK
高德部分 SDK 不支持 iOS 模拟器，建议使用真机调试。

## 参考
- Flutter: [https://docs.flutter.dev](https://docs.flutter.dev)
- Spring Boot: [https://spring.io/projects/spring-boot](https://spring.io/projects/spring-boot)

## License
本项目采用自定义“源码可见、非商用、禁止修改/再发布”的许可证。详见 `LICENSE` 文件。
