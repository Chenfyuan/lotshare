# 修改应用包名指南

## 📦 当前包名
- **Android**: `com.example.lotshare`
- **iOS**: `com.example.lotshare`

## 🎯 推荐的新包名

### 选项 1: com.lotshare.app ⭐ 推荐
- 简洁、专业
- 适合独立应用

### 选项 2: io.lotshare.app
- 现代感
- 科技感强

### 选项 3: com.[你的名字].lotshare
- 例如：`com.linwj.lotshare`
- 个人或小团队项目

### 选项 4: cn.lotshare.app
- 面向中国市场

---

## 🛠️ 修改方法

### 方法 1: 使用自动化工具（推荐）

#### 步骤 1: 添加依赖
```bash
flutter pub add change_app_package_name --dev
```

#### 步骤 2: 运行修改命令
```bash
flutter pub run change_app_package_name:main com.lotshare.app
```

这个工具会自动修改：
- ✅ Android 包名
- ✅ iOS Bundle ID
- ✅ 所有配置文件
- ✅ Kotlin/Java 文件的包声明

#### 步骤 3: 验证
```bash
flutter clean
flutter pub get
flutter run
```

---

### 方法 2: 手动修改（不推荐，容易出错）

如果必须手动修改，需要修改以下文件：

#### Android (7个位置)

1. **`android/app/build.gradle`**
   ```gradle
   defaultConfig {
       applicationId "com.lotshare.app"  // 修改这里
   }
   ```

2. **`android/app/src/main/AndroidManifest.xml`**
   ```xml
   <manifest xmlns:android="http://schemas.android.com/apk/res/android"
       package="com.lotshare.app">  <!-- 修改这里 -->
   ```

3. **`android/app/src/debug/AndroidManifest.xml`**
   ```xml
   <manifest xmlns:android="http://schemas.android.com/apk/res/android"
       package="com.lotshare.app">  <!-- 修改这里 -->
   ```

4. **`android/app/src/profile/AndroidManifest.xml`**
   ```xml
   <manifest xmlns:android="http://schemas.android.com/apk/res/android"
       package="com.lotshare.app">  <!-- 修改这里 -->
   ```

5. **重命名目录结构**
   ```
   android/app/src/main/kotlin/com/example/lotshare/
   改为
   android/app/src/main/kotlin/com/lotshare/app/
   ```

6. **`android/app/src/main/kotlin/com/lotshare/app/MainActivity.kt`**
   ```kotlin
   package com.lotshare.app  // 修改这里
   
   import io.flutter.embedding.android.FlutterActivity
   
   class MainActivity: FlutterActivity() {
   }
   ```

7. **如果有其他 Kotlin/Java 文件，都需要修改包声明**

#### iOS (2个位置)

1. **在 Xcode 中修改**
   ```bash
   open ios/Runner.xcworkspace
   ```
   - 选择 Runner 项目
   - 在 General 标签页
   - Bundle Identifier 改为 `com.lotshare.app`

2. **或手动修改 `ios/Runner.xcodeproj/project.pbxproj`**
   - 搜索 `PRODUCT_BUNDLE_IDENTIFIER`
   - 将所有 `com.example.lotshare` 改为 `com.lotshare.app`

---

## ⚠️ 注意事项

### 1. 包名规则
- 只能包含小写字母、数字、下划线
- 必须至少包含两个部分（用 `.` 分隔）
- 不能以数字开头
- 推荐格式：`com.company.appname`

### 2. 修改后的影响
- ✅ 不影响现有功能
- ✅ 不影响用户数据
- ⚠️ 如果已发布，会被视为新应用
- ⚠️ 无法覆盖安装旧版本

### 3. 发布前修改
**强烈建议在第一次发布前修改包名**，因为：
- 发布后修改包名 = 新应用
- 用户需要重新下载
- 失去所有评分和下载量

### 4. 域名所有权
- 如果使用 `com.yourcompany.app`，最好拥有 `yourcompany.com` 域名
- 避免使用他人的域名
- 可以使用 `io.appname.app` 不需要域名

---

## 🧪 验证修改

### 1. 检查 Android 包名
```bash
# 查看 build.gradle
cat android/app/build.gradle | grep applicationId

# 查看 AndroidManifest.xml
cat android/app/src/main/AndroidManifest.xml | grep package
```

### 2. 检查 iOS Bundle ID
```bash
# 查看 project.pbxproj
cat ios/Runner.xcodeproj/project.pbxproj | grep PRODUCT_BUNDLE_IDENTIFIER
```

### 3. 运行测试
```bash
flutter clean
flutter pub get
flutter run
```

### 4. 检查安装的应用
- Android: 设置 → 应用 → 查看包名
- iOS: 卸载旧版本，安装新版本

---

## 🚀 推荐流程

### 使用自动化工具（最简单）

```bash
# 1. 添加工具
flutter pub add change_app_package_name --dev

# 2. 修改包名
flutter pub run change_app_package_name:main com.lotshare.app

# 3. 清理并重新构建
flutter clean
flutter pub get

# 4. 测试运行
flutter run

# 5. 如果成功，移除工具（可选）
flutter pub remove change_app_package_name
```

---

## 📝 常见问题

### Q1: 修改包名后无法运行？
```bash
# 清理所有缓存
flutter clean
cd android && ./gradlew clean && cd ..
cd ios && rm -rf Pods Podfile.lock && pod install && cd ..
flutter pub get
flutter run
```

### Q2: Android 编译错误？
- 检查所有 `AndroidManifest.xml` 文件的 package 属性
- 检查 `build.gradle` 的 applicationId
- 检查 Kotlin/Java 文件的 package 声明
- 确保目录结构与包名匹配

### Q3: iOS 编译错误？
- 在 Xcode 中打开项目
- 检查 Bundle Identifier
- 清理 Xcode: Product → Clean Build Folder
- 重新安装 Pods: `cd ios && pod install`

### Q4: 可以使用中文包名吗？
不可以。包名只能使用：
- 小写字母 (a-z)
- 数字 (0-9)
- 下划线 (_)
- 点号 (.)

---

## ✅ 检查清单

- [ ] 决定新的包名
- [ ] 使用自动化工具修改（推荐）
- [ ] 或手动修改所有文件
- [ ] 运行 `flutter clean`
- [ ] 运行 `flutter pub get`
- [ ] 测试 Android 构建
- [ ] 测试 iOS 构建
- [ ] 卸载旧版本应用
- [ ] 安装新版本应用
- [ ] 验证应用功能正常

---

## 💡 建议

1. **在开发早期修改**：避免发布后修改
2. **使用自动化工具**：减少错误
3. **充分测试**：确保所有功能正常
4. **备份代码**：修改前先提交 Git
5. **选择合适的包名**：考虑长期使用

---

## 🔗 参考资源

- [change_app_package_name 包](https://pub.dev/packages/change_app_package_name)
- [Android 应用 ID 文档](https://developer.android.com/studio/build/application-id)
- [iOS Bundle ID 文档](https://developer.apple.com/documentation/bundleresources/information_property_list/cfbundleidentifier)
