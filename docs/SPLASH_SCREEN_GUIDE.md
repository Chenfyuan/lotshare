# 启动屏幕配置指南

## 📱 设计说明

启动屏幕采用以下设计：
- **背景色**: 绿色渐变 (#4A9D6F)
- **中心图标**: 白色圆角矩形卡片，内含绿色洗手间建筑图标
- **风格**: 简洁、现代、与应用主题一致

---

## ✅ Android 启动屏幕（已配置）

### 配置文件

1. **`android/app/src/main/res/values/colors.xml`**
   - 定义启动屏幕背景色 `#4A9D6F`

2. **`android/app/src/main/res/drawable/launch_background.xml`**
   - 绿色背景层
   - 中心图标层

3. **`android/app/src/main/res/drawable/splash_icon.xml`**
   - 矢量图标（120dp x 120dp）
   - 白色圆角矩形 + 绿色建筑图标

### 工作原理

Flutter 在启动时会显示 `launch_background.xml`，这是一个原生 Android drawable，包含：
- 纯色背景
- 居中的矢量图标

### 测试

```bash
flutter run
```

启动应用时会看到绿色背景 + 中心图标的启动屏幕。

---

## 🍎 iOS 启动屏幕配置

### 方法 1: 使用 LaunchScreen.storyboard（推荐）

iOS 使用 Storyboard 来定义启动屏幕。需要在 Xcode 中配置：

1. **打开 Xcode**
   ```bash
   open ios/Runner.xcworkspace
   ```

2. **编辑 LaunchScreen.storyboard**
   - 在左侧导航栏找到 `Runner/LaunchScreen.storyboard`
   - 双击打开

3. **设置背景色**
   - 选择 View Controller
   - 在右侧 Attributes Inspector 中
   - Background Color → Custom → RGB: 74, 157, 111 (#4A9D6F)

4. **添加图标**
   - 从 Object Library 拖入 Image View
   - 设置约束：
     - Width: 120
     - Height: 120
     - Center X: 0
     - Center Y: 0
   - 设置 Image 为 `LaunchImage`

5. **准备图标资源**
   - 需要生成 `LaunchImage.png`、`LaunchImage@2x.png`、`LaunchImage@3x.png`
   - 尺寸：120x120、240x240、360x360
   - 放入 `ios/Runner/Assets.xcassets/LaunchImage.imageset/`

### 方法 2: 使用纯色背景（简单）

如果暂时不想添加图标，可以只设置背景色：

1. 打开 `LaunchScreen.storyboard`
2. 设置背景色为 `#4A9D6F`
3. 保存

---

## 🎨 生成 iOS 启动图标

### 使用 Figma/Sketch

1. **创建画布**
   - 360x360 px (@3x)
   - 240x240 px (@2x)
   - 120x120 px (@1x)

2. **绘制图标**
   ```
   - 白色圆角矩形: 360x360, 圆角 48px
   - 上方圆形: 直径 72px, 绿色 #4A9D6F
   - 下方卡片: 180x192px, 白色
   - 建筑图标: 在卡片中心, 绿色 #4A9D6F
   ```

3. **导出**
   - LaunchImage.png (120x120)
   - LaunchImage@2x.png (240x240)
   - LaunchImage@3x.png (360x360)

4. **放置文件**
   - 复制到 `ios/Runner/Assets.xcassets/LaunchImage.imageset/`
   - 替换现有文件

### 使用在线工具

1. 访问 https://www.appicon.co/
2. 上传您的图标设计
3. 下载启动图标包
4. 解压并放入对应目录

---

## 📐 设计规范

### 颜色
```
背景色: #4A9D6F (绿色)
图标背景: #FFFFFF (白色)
图标元素: #4A9D6F (绿色)
```

### 尺寸（iOS）
```
@1x: 120x120 px
@2x: 240x240 px
@3x: 360x360 px
```

### 布局
```
白色圆角矩形:
- 尺寸: 与画布相同
- 圆角: 13% (基于宽度)

上方圆形:
- 直径: 20% 画布宽度
- 位置: 中心 X, Y = 25%

下方卡片:
- 尺寸: 50% x 53% 画布
- 位置: 中心 X, Y = 57%

建筑图标:
- 尺寸: 约 27% 画布宽度
- 位置: 卡片中心
```

---

## 🔧 高级配置

### Android: 使用 flutter_native_splash 包

如果需要更复杂的启动屏幕，可以使用 `flutter_native_splash` 包：

1. **添加依赖**
   ```yaml
   dev_dependencies:
     flutter_native_splash: ^2.3.0
   ```

2. **配置 pubspec.yaml**
   ```yaml
   flutter_native_splash:
     color: "#4A9D6F"
     image: assets/splash_icon.png
     android: true
     ios: true
   ```

3. **生成启动屏幕**
   ```bash
   flutter pub get
   flutter pub run flutter_native_splash:create
   ```

### iOS: 使用 Launch Images（旧方法）

现代 iOS 应用推荐使用 Storyboard，但如果需要使用 Launch Images：

1. 在 Xcode 中创建 Launch Image Set
2. 提供所有设备尺寸的图片
3. 在 Info.plist 中配置

---

## ✅ 检查清单

### Android
- [x] 配置 `colors.xml` 背景色
- [x] 更新 `launch_background.xml`
- [x] 创建 `splash_icon.xml` 矢量图标
- [ ] 在真机上测试显示效果

### iOS
- [ ] 打开 Xcode 编辑 `LaunchScreen.storyboard`
- [ ] 设置背景色 `#4A9D6F`
- [ ] 生成 LaunchImage 图标（@1x, @2x, @3x）
- [ ] 放入 `Assets.xcassets/LaunchImage.imageset/`
- [ ] 在 Storyboard 中添加 Image View
- [ ] 在真机上测试显示效果

---

## 🧪 测试

### Android
```bash
flutter run
```

观察启动时的绿色背景和中心图标。

### iOS
```bash
flutter run -d iPhone
```

观察启动时的显示效果。如果看不到更新，尝试：
```bash
flutter clean
flutter run
```

---

## 💡 提示

1. **保持简洁**: 启动屏幕显示时间很短，避免复杂动画
2. **品牌一致性**: 使用与应用图标相同的设计元素
3. **性能优先**: 使用矢量图（Android）或优化的 PNG（iOS）
4. **测试多设备**: 在不同屏幕尺寸上测试显示效果
5. **避免文字**: 启动屏幕不应包含文字（除非是 Logo）

---

## 🚀 快速启动

### Android（已完成）
无需额外操作，直接运行即可看到新的启动屏幕。

### iOS（需要配置）
1. 打开 Xcode: `open ios/Runner.xcworkspace`
2. 编辑 `LaunchScreen.storyboard`
3. 设置背景色为绿色 `#4A9D6F`
4. 添加 Image View 并设置约束
5. 生成并放入 LaunchImage 图标
6. 运行测试

---

## 📚 参考资源

- [Flutter - Adding a splash screen](https://docs.flutter.dev/development/ui/advanced/splash-screen)
- [Android - Splash screens](https://developer.android.com/develop/ui/views/launch/splash-screen)
- [iOS - Launch Screen](https://developer.apple.com/design/human-interface-guidelines/launching)
- [flutter_native_splash package](https://pub.dev/packages/flutter_native_splash)
