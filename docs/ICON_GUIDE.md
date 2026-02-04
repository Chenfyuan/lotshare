# Lotshare 应用图标设计指南

## 📱 图标设计

### 设计理念
- **主题**: 洗手间共享应用
- **核心元素**: 圆形 + 洗手间门图标
- **配色**: 绿色主题 (#3D8B5F)
- **风格**: 简洁、现代、Material Design 3

---

## 🎨 Android 自适应图标

### 文件结构
```
android/app/src/main/res/
├── mipmap-anydpi-v26/
│   ├── ic_launcher.xml              # 自适应图标配置
│   └── ic_launcher_round.xml        # 圆形自适应图标配置
├── drawable/
│   ├── ic_launcher_foreground.xml   # 前景层（矢量图）
│   └── ic_launcher_monochrome.xml   # 单色版本（Android 13+）
└── values/
    └── colors.xml                   # 背景色定义
```

### 自适应图标规范

#### 1. **尺寸规范**
- **总画布**: 108dp x 108dp
- **安全区域**: 中心 72dp x 72dp（图标主体必须在此区域内）
- **可见区域**: 
  - 圆形遮罩: 直径 66dp
  - 圆角矩形: 100dp x 100dp，圆角 50dp
  - 方形: 66dp x 66dp

#### 2. **图层结构**
```xml
<adaptive-icon>
    <background>     <!-- 背景层：纯色 #3D8B5F -->
    <foreground>     <!-- 前景层：白色圆圈 + 洗手间图标 -->
    <monochrome>     <!-- 单色层：用于主题图标（Android 13+）-->
</adaptive-icon>
```

#### 3. **Material You 动态取色**

**支持的特性**:
- ✅ **Themed Icons** (Android 13+): 自动适配系统主题色
- ✅ **Dynamic Color**: 根据壁纸提取颜色
- ✅ **Monochrome Icon**: 提供单色版本用于主题化

**实现方式**:
```xml
<!-- monochrome 图层会被系统自动着色 -->
<monochrome android:drawable="@drawable/ic_launcher_monochrome"/>
```

系统会根据以下场景自动调整：
- 浅色主题：深色图标
- 深色主题：浅色图标
- 壁纸取色：匹配壁纸主色调

---

## 🍎 iOS 应用图标

### 尺寸要求

| 设备 | 尺寸 (px) | 用途 |
|------|----------|------|
| iPhone | 180x180 | App Store, 主屏幕 (60pt @3x) |
| iPhone | 120x120 | 主屏幕 (60pt @2x) |
| iPad Pro | 167x167 | 主屏幕 (83.5pt @2x) |
| iPad | 152x152 | 主屏幕 (76pt @2x) |
| App Store | 1024x1024 | App Store 展示 |

### 设计规范
- **形状**: 系统自动添加圆角，无需手动处理
- **背景**: 必须填充整个画布
- **透明度**: 不支持透明背景
- **阴影**: 系统自动添加，无需设计

---

## 🎯 设计要点

### 1. **颜色方案**
```
主色：#3D8B5F (绿色)
辅助色：#FFFFFF (白色)
强调色：#2C6B47 (深绿色)
```

### 2. **图标元素**
- **外圈**: 白色圆形，代表位置标记
- **内部**: 洗手间门图标，简洁的矩形门框
- **细节**: 门把手、装饰线条

### 3. **可识别性**
- ✅ 在小尺寸下清晰可辨
- ✅ 与其他应用图标区分明显
- ✅ 符合应用主题（洗手间共享）

---

## 📐 生成不同尺寸

### Android
使用 Android Studio 的 Image Asset Studio：
1. 右键 `res` 文件夹
2. New → Image Asset
3. 选择 Adaptive and Legacy
4. 导入前景和背景图层
5. 自动生成所有尺寸

### iOS
使用 Xcode 的 Asset Catalog：
1. 打开 `Assets.xcassets`
2. 选择 `AppIcon`
3. 拖入不同尺寸的图标
4. Xcode 会自动处理圆角

---

## 🔄 Material You 动态取色工作原理

### Android 12+ (Material You)

#### 1. **壁纸取色**
系统从用户壁纸中提取主色调，生成调色板：
- Primary (主色)
- Secondary (辅助色)
- Tertiary (第三色)
- Neutral (中性色)

#### 2. **主题图标 (Themed Icons)**
启用条件：
- Android 13+
- 提供 `monochrome` 图层
- 用户在设置中启用"主题图标"

效果：
```
浅色模式：monochrome 图层 → 深色着色
深色模式：monochrome 图层 → 浅色着色
动态取色：monochrome 图层 → 壁纸主色着色
```

#### 3. **实现检查清单**
- ✅ 提供 `adaptive-icon` XML
- ✅ 提供 `monochrome` 图层
- ✅ 在 `AndroidManifest.xml` 中声明图标
- ✅ 测试不同主题和壁纸

---

## 🧪 测试

### Android 测试
```bash
# 安装应用
flutter build apk
flutter install

# 测试不同场景
1. 浅色主题 + 主题图标关闭
2. 深色主题 + 主题图标关闭
3. 浅色主题 + 主题图标开启
4. 深色主题 + 主题图标开启
5. 更换不同颜色的壁纸
```

### iOS 测试
```bash
# 在不同设备上测试
flutter run -d <device_id>

# 检查项
1. 主屏幕显示
2. App Switcher 显示
3. 设置中的图标
4. Spotlight 搜索
```

---

## 📝 注意事项

### Android
1. **安全区域**: 图标主体必须在中心 72dp x 72dp 内
2. **背景色**: 使用纯色背景，避免渐变
3. **前景图**: 使用矢量图（XML），支持缩放
4. **单色版本**: 必须提供用于主题图标

### iOS
1. **无透明**: iOS 图标不支持透明背景
2. **无圆角**: 系统自动添加圆角，不要手动处理
3. **高分辨率**: 提供 @2x 和 @3x 版本
4. **App Store**: 必须提供 1024x1024 版本

---

## 🎨 设计工具推荐

- **Figma**: 矢量设计，支持导出多种格式
- **Adobe Illustrator**: 专业矢量设计
- **Sketch**: macOS 专用设计工具
- **Android Asset Studio**: 在线生成 Android 图标
- **App Icon Generator**: 批量生成 iOS 图标尺寸

---

## 📚 参考资源

- [Material Design 3 - Adaptive Icons](https://m3.material.io/styles/icons/overview)
- [Android Developer - Adaptive Icons](https://developer.android.com/develop/ui/views/launch/icon_design_adaptive)
- [Apple Human Interface Guidelines - App Icons](https://developer.apple.com/design/human-interface-guidelines/app-icons)
- [Material You - Dynamic Color](https://m3.material.io/styles/color/dynamic-color/overview)

---

## ✅ 完成检查清单

### Android
- [x] 创建 `ic_launcher.xml`
- [x] 创建 `ic_launcher_foreground.xml`
- [x] 创建 `ic_launcher_monochrome.xml`
- [x] 定义 `ic_launcher_background` 颜色
- [ ] 生成不同密度的位图（如需要）
- [ ] 在真机上测试主题图标

### iOS
- [ ] 准备 1024x1024 App Store 图标
- [ ] 准备 180x180 (@3x) 图标
- [ ] 准备 120x120 (@2x) 图标
- [ ] 在 Xcode 中配置 Asset Catalog
- [ ] 在不同设备上测试显示效果

---

## 🔧 后续优化

1. **动画图标**: Android 12+ 支持动画自适应图标
2. **快捷方式图标**: 为应用快捷方式设计独立图标
3. **通知图标**: 设计状态栏通知图标
4. **Widget 图标**: 为桌面小部件设计图标
