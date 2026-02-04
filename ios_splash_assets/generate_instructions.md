# iOS 启动屏幕图标生成指南

## 🎨 需要生成的图标

基于您提供的设计，需要生成以下尺寸的 PNG 图标：

| 文件名 | 尺寸 | 用途 |
|--------|------|------|
| LaunchImage.png | 120x120 | @1x |
| LaunchImage@2x.png | 240x240 | @2x |
| LaunchImage@3x.png | 360x360 | @3x |

---

## 📐 设计规范（基于 360x360 @3x）

### 整体布局
```
画布: 360x360 px
背景: 透明（或白色）
圆角: 48px
```

### 元素详细尺寸

#### 1. 白色圆角矩形背景
```
尺寸: 360x360 px
圆角: 48px
填充: #FFFFFF
```

#### 2. 上方绿色圆形
```
直径: 72px
位置: 中心 X=180, Y=90
填充: #4A9D6F
```

#### 3. 下方白色卡片
```
尺寸: 180x192 px
位置: 中心 X=180, Y=204
填充: #FFFFFF
圆角: 0 (矩形)
```

#### 4. 建筑图标（在卡片内）
```
位置: 卡片中心 (X=180, Y=204)
颜色: #4A9D6F

左柱子:
- 尺寸: 12x96 px
- 位置: X=156, Y=156

右柱子:
- 尺寸: 12x96 px
- 位置: X=192, Y=156

顶梁:
- 尺寸: 48x12 px
- 位置: X=156, Y=156

门:
- 尺寸: 36x60 px
- 位置: X=162, Y=180

门把手:
- 直径: 4.8px
- 位置: X=189, Y=204
- 填充: #FFFFFF
```

---

## 🛠️ 生成方法

### 方法 1: 使用 Figma（推荐）

1. **创建项目**
   - 新建 Figma 文件
   - 创建 3 个画板：360x360, 240x240, 120x120

2. **绘制 @3x 版本（360x360）**
   
   a. 白色圆角矩形
   ```
   - Rectangle: 360x360
   - Fill: #FFFFFF
   - Corner Radius: 48
   ```
   
   b. 上方圆形
   ```
   - Ellipse: 72x72
   - Fill: #4A9D6F
   - Position: X=144, Y=54 (相对于矩形)
   ```
   
   c. 下方卡片
   ```
   - Rectangle: 180x192
   - Fill: #FFFFFF
   - Position: X=90, Y=168
   ```
   
   d. 建筑图标
   ```
   - 使用 Pen Tool 或 Rectangle 绘制
   - 左柱: 12x96, Fill: #4A9D6F
   - 右柱: 12x96, Fill: #4A9D6F
   - 顶梁: 48x12, Fill: #4A9D6F
   - 门: 36x60, Fill: #4A9D6F
   - 门把手: 圆形 4.8x4.8, Fill: #FFFFFF
   ```

3. **导出**
   - 选择所有图层
   - Export → PNG
   - 导出 @3x (360x360)
   - 导出 @2x (240x240)
   - 导出 @1x (120x120)

4. **重命名文件**
   ```
   360x360 → LaunchImage@3x.png
   240x240 → LaunchImage@2x.png
   120x120 → LaunchImage.png
   ```

### 方法 2: 使用 Sketch

步骤与 Figma 类似：
1. 创建 Artboard: 360x360
2. 绘制所有元素
3. Export → PNG → @1x, @2x, @3x

### 方法 3: 使用 Adobe Illustrator

1. 创建文档: 360x360 px
2. 绘制矢量图形
3. Export for Screens
4. 选择 iOS 格式，自动生成 @1x, @2x, @3x

---

## 📂 文件放置

生成的文件需要放入：
```
ios/Runner/Assets.xcassets/LaunchImage.imageset/
├── LaunchImage.png (120x120)
├── LaunchImage@2x.png (240x240)
├── LaunchImage@3x.png (360x360)
└── Contents.json (已存在，无需修改)
```

---

## 🎯 快速模板（Figma）

### 复制粘贴以下 Figma 配置

**Frame 1: @3x (360x360)**
```
1. Rectangle
   - W: 360, H: 360
   - Fill: #FFFFFF
   - Corner: 48

2. Ellipse (上方圆形)
   - W: 72, H: 72
   - X: 144, Y: 54
   - Fill: #4A9D6F

3. Rectangle (下方卡片)
   - W: 180, H: 192
   - X: 90, Y: 168
   - Fill: #FFFFFF

4. Group (建筑图标)
   - Rectangle (左柱): W:12, H:96, X:156, Y:156, Fill:#4A9D6F
   - Rectangle (右柱): W:12, H:96, X:192, Y:156, Fill:#4A9D6F
   - Rectangle (顶梁): W:48, H:12, X:156, Y:156, Fill:#4A9D6F
   - Rectangle (门): W:36, H:60, X:162, Y:180, Fill:#4A9D6F
   - Ellipse (门把手): W:4.8, H:4.8, X:186.6, Y:201.6, Fill:#FFFFFF
```

---

## ✅ 验证清单

生成图标后，检查：
- [ ] 文件尺寸正确（120x120, 240x240, 360x360）
- [ ] 文件命名正确
- [ ] 白色背景清晰
- [ ] 绿色圆形居中偏上
- [ ] 建筑图标清晰可辨
- [ ] 门把手为白色
- [ ] 在不同尺寸下都清晰

---

## 🚀 完成后

1. 将 3 个 PNG 文件复制到：
   ```
   ios/Runner/Assets.xcassets/LaunchImage.imageset/
   ```

2. 打开 Xcode：
   ```bash
   open ios/Runner.xcworkspace
   ```

3. 编辑 `LaunchScreen.storyboard`：
   - 设置背景色为 `#4A9D6F`
   - 添加 Image View
   - 设置 Image 为 `LaunchImage`
   - 设置约束（居中，120x120）

4. 运行测试：
   ```bash
   flutter clean
   flutter run -d iPhone
   ```

---

## 💡 提示

1. **保持比例**: 确保在不同尺寸下元素比例一致
2. **使用矢量**: 在设计工具中使用矢量图形，导出时才转为位图
3. **测试多设备**: 在不同 iPhone 型号上测试显示效果
4. **避免文字**: 启动图标不应包含文字
5. **简洁明了**: 图标应该一眼就能识别

---

## 📞 需要帮助？

如果您不熟悉设计工具，可以：
1. 使用在线工具（如 Canva）
2. 请设计师帮忙
3. 使用 AI 图像生成工具
4. 参考现有的启动图标模板
