# 图标资源生成指南

## 📱 基于您的设计生成图标

您提供的图标设计包含：
- **上方**: 白色圆形
- **下方**: 白色矩形卡片
- **中间**: 绿色洗手间建筑图标
- **背景**: 绿色 (#3D8B5F)

---

## 🎨 需要生成的图标尺寸

### Android
已配置自适应图标（矢量格式），无需额外生成。

### iOS
需要生成以下尺寸的 PNG 图标：

| 用途 | 尺寸 (px) | 文件名 |
|------|----------|--------|
| App Store | 1024x1024 | AppIcon-1024.png |
| iPhone @3x | 180x180 | AppIcon-60@3x.png |
| iPhone @2x | 120x120 | AppIcon-60@2x.png |
| iPad Pro | 167x167 | AppIcon-83.5@2x.png |
| iPad | 152x152 | AppIcon-76@2x.png |
| iPad | 76x76 | AppIcon-76.png |
| Settings @3x | 87x87 | AppIcon-29@3x.png |
| Settings @2x | 58x58 | AppIcon-29@2x.png |
| Spotlight @3x | 120x120 | AppIcon-40@3x.png |
| Spotlight @2x | 80x80 | AppIcon-40@2x.png |

---

## 🛠️ 生成方法

### 方法 1: 使用在线工具（推荐）

**AppIcon.co** (https://www.appicon.co/)
1. 上传您的 1024x1024 图标
2. 自动生成所有 iOS 和 Android 尺寸
3. 下载 ZIP 包
4. 解压后放入对应目录

**MakeAppIcon** (https://makeappicon.com/)
1. 上传高分辨率图标
2. 选择平台（iOS/Android）
3. 下载生成的资源

### 方法 2: 使用 Figma/Sketch

1. 在 Figma 中创建 1024x1024 画布
2. 绘制您的图标设计：
   ```
   - 背景: 1024x1024 圆角矩形，填充 #3D8B5F
   - 上方圆形: 直径 200px，居中偏上，填充白色
   - 下方卡片: 400x480px，居中偏下，填充白色
   - 建筑图标: 在卡片中心，绿色 #3D8B5F
   ```
3. 导出为 PNG：
   - 选择所有图层
   - Export → PNG → 各种尺寸

### 方法 3: 使用 Xcode（仅 iOS）

1. 打开 Xcode
2. 打开 `ios/Runner.xcworkspace`
3. 在左侧导航栏选择 `Assets.xcassets`
4. 点击 `AppIcon`
5. 将不同尺寸的 PNG 拖入对应位置

---

## 📐 设计规范

### 颜色
```
主背景色: #3D8B5F (绿色)
前景色: #FFFFFF (白色)
图标色: #3D8B5F (绿色)
```

### 布局（基于 1024x1024）
```
上方圆形:
- 直径: 200px
- 位置: 中心 X=512, Y=240

下方卡片:
- 尺寸: 400x480px
- 位置: 中心 X=512, Y=640
- 圆角: 32px

建筑图标:
- 尺寸: 约 160x160px
- 位置: 卡片中心
- 元素: 两根柱子 + 顶梁 + 门
```

---

## 📂 文件放置位置

### Android
已自动配置，无需手动放置位图。

### iOS
```
ios/Runner/Assets.xcassets/AppIcon.appiconset/
├── AppIcon-1024.png
├── AppIcon-60@3x.png
├── AppIcon-60@2x.png
├── AppIcon-83.5@2x.png
├── AppIcon-76@2x.png
├── AppIcon-76.png
├── AppIcon-40@3x.png
├── AppIcon-40@2x.png
├── AppIcon-29@3x.png
└── AppIcon-29@2x.png
```

同时需要更新 `Contents.json` 文件。

---

## 🎯 快速生成脚本

如果您有 1024x1024 的源图标，可以使用 ImageMagick 批量生成：

```bash
# 安装 ImageMagick
brew install imagemagick

# 生成所有 iOS 尺寸
convert source-1024.png -resize 180x180 AppIcon-60@3x.png
convert source-1024.png -resize 120x120 AppIcon-60@2x.png
convert source-1024.png -resize 167x167 AppIcon-83.5@2x.png
convert source-1024.png -resize 152x152 AppIcon-76@2x.png
convert source-1024.png -resize 76x76 AppIcon-76.png
convert source-1024.png -resize 87x87 AppIcon-29@3x.png
convert source-1024.png -resize 58x58 AppIcon-29@2x.png
convert source-1024.png -resize 120x120 AppIcon-40@3x.png
convert source-1024.png -resize 80x80 AppIcon-40@2x.png
```

---

## ✅ 检查清单

### Android
- [x] 配置 `ic_launcher.xml`
- [x] 配置 `ic_launcher_foreground.xml`
- [x] 配置 `ic_launcher_monochrome.xml`
- [x] 设置背景色 `#3D8B5F`
- [ ] 在真机上测试显示效果

### iOS
- [ ] 生成 1024x1024 App Store 图标
- [ ] 生成所有必需尺寸
- [ ] 放入 `Assets.xcassets/AppIcon.appiconset/`
- [ ] 更新 `Contents.json`
- [ ] 在 Xcode 中验证
- [ ] 在真机上测试显示效果

---

## 🔧 iOS Contents.json 配置

创建或更新 `ios/Runner/Assets.xcassets/AppIcon.appiconset/Contents.json`:

```json
{
  "images" : [
    {
      "filename" : "AppIcon-40@2x.png",
      "idiom" : "iphone",
      "scale" : "2x",
      "size" : "40x40"
    },
    {
      "filename" : "AppIcon-40@3x.png",
      "idiom" : "iphone",
      "scale" : "3x",
      "size" : "40x40"
    },
    {
      "filename" : "AppIcon-60@2x.png",
      "idiom" : "iphone",
      "scale" : "2x",
      "size" : "60x60"
    },
    {
      "filename" : "AppIcon-60@3x.png",
      "idiom" : "iphone",
      "scale" : "3x",
      "size" : "60x60"
    },
    {
      "filename" : "AppIcon-76.png",
      "idiom" : "ipad",
      "scale" : "1x",
      "size" : "76x76"
    },
    {
      "filename" : "AppIcon-76@2x.png",
      "idiom" : "ipad",
      "scale" : "2x",
      "size" : "76x76"
    },
    {
      "filename" : "AppIcon-83.5@2x.png",
      "idiom" : "ipad",
      "scale" : "2x",
      "size" : "83.5x83.5"
    },
    {
      "filename" : "AppIcon-1024.png",
      "idiom" : "ios-marketing",
      "scale" : "1x",
      "size" : "1024x1024"
    }
  ],
  "info" : {
    "author" : "xcode",
    "version" : 1
  }
}
```

---

## 💡 提示

1. **保持简洁**: 图标在小尺寸下也要清晰可辨
2. **避免细节**: 太多细节在小尺寸下会模糊
3. **测试多种背景**: 确保在不同背景下都清晰
4. **遵循平台规范**: 
   - iOS: 系统会自动添加圆角
   - Android: 使用自适应图标

---

## 🚀 下一步

1. 使用在线工具生成所有尺寸的图标
2. 将 iOS 图标放入 `Assets.xcassets`
3. 运行 `flutter clean && flutter run`
4. 在真机上测试显示效果
