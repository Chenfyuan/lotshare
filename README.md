# LotShare

A new Flutter project for cross-platform mobile application (Android & iOS).

## Getting Started

### Prerequisites
- Flutter SDK (3.0.0 or higher)
- Android Studio / Xcode
- Dart SDK

### Installation

1. Install dependencies:
```bash
flutter pub get
```

2. Run the app:
```bash
# Run on Android
flutter run

# Run on iOS
flutter run

# Run on specific device
flutter run -d <device_id>
```

3. Build the app:
```bash
# Build Android APK
flutter build apk

# Build Android App Bundle
flutter build appbundle

# Build iOS
flutter build ios
```

### Project Structure
```
lotshare/
├── android/          # Android平台特定代码
├── ios/             # iOS平台特定代码
├── lib/             # Dart源代码
│   ├── main.dart    # 应用入口
│   ├── screens/     # 页面文件
│   ├── widgets/     # 自定义组件
│   ├── models/      # 数据模型
│   ├── services/    # 服务层
│   └── utils/       # 工具类
├── test/            # 测试文件
├── assets/          # 资源文件
│   ├── images/      # 图片资源
│   └── fonts/       # 字体文件
└── pubspec.yaml     # 项目配置
```

## Resources

- [Flutter Documentation](https://docs.flutter.dev/)
- [Dart Documentation](https://dart.dev/guides)
