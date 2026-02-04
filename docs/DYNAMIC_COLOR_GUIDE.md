# Material Design 3 动态取色指南

## 🎨 什么是动态取色？

Material Design 3 的动态取色（Dynamic Color）是一项革命性的功能，可以让应用自动适配用户的系统主题和壁纸颜色，提供个性化的视觉体验。

---

## ✅ 已实现的功能

### 1. **动态颜色提取**
- 自动从系统壁纸提取主色调
- 生成协调的配色方案
- 支持浅色和深色模式

### 2. **降级方案**
- 如果系统不支持动态颜色（Android 12 以下）
- 使用默认绿色主题 `#4A9D6F`
- 确保所有设备都有良好的视觉体验

### 3. **主题模式**
- 自动跟随系统主题（浅色/深色）
- 无缝切换，无需重启应用

---

## 🔧 技术实现

### 使用的包
```yaml
dependencies:
  dynamic_color: ^1.7.0
```

### 核心代码
```dart
DynamicColorBuilder(
  builder: (ColorScheme? lightDynamic, ColorScheme? darkDynamic) {
    if (lightDynamic != null && darkDynamic != null) {
      // 使用系统动态颜色
      lightColorScheme = lightDynamic.harmonized();
      darkColorScheme = darkDynamic.harmonized();
    } else {
      // 使用默认绿色主题
      lightColorScheme = ColorScheme.fromSeed(
        seedColor: Color(0xFF4A9D6F),
      );
    }
    
    return MaterialApp(
      theme: ThemeData(
        colorScheme: lightColorScheme,
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        colorScheme: darkColorScheme,
        useMaterial3: true,
      ),
      themeMode: ThemeMode.system,
    );
  },
)
```

---

## 📱 支持的平台

### Android
- ✅ **Android 12+ (API 31+)**: 完整支持动态取色
- ✅ **Android 8.1 - 11**: 使用默认绿色主题
- ✅ 自动适配，无需额外配置

### iOS
- ⚠️ iOS 不支持系统级动态取色
- ✅ 使用默认绿色主题
- ✅ 支持浅色/深色模式切换

---

## 🎯 工作原理

### Android 12+ 动态取色流程

1. **壁纸分析**
   - 系统分析用户壁纸
   - 提取主要颜色
   - 生成调色板

2. **颜色生成**
   - Primary（主色）
   - Secondary（辅助色）
   - Tertiary（第三色）
   - Error（错误色）
   - Surface（表面色）
   - Background（背景色）

3. **应用适配**
   - 应用自动使用系统颜色
   - 保持品牌识别度
   - 提供个性化体验

### 颜色协调（Harmonization）

```dart
lightColorScheme = lightDynamic.harmonized();
```

`harmonized()` 方法确保：
- 动态颜色与应用品牌色协调
- 保持视觉一致性
- 避免颜色冲突

---

## 🧪 测试动态取色

### Android 测试步骤

1. **更换壁纸**
   ```
   设置 → 壁纸和样式 → 选择不同颜色的壁纸
   ```

2. **观察应用变化**
   - 重新打开应用
   - 主色调会自动适配壁纸颜色
   - 所有 UI 元素都会相应调整

3. **切换主题**
   ```
   设置 → 显示 → 深色主题
   ```
   - 应用自动切换到深色模式
   - 颜色保持协调

### iOS 测试步骤

1. **切换系统主题**
   ```
   设置 → 显示与亮度 → 外观
   ```
   - 选择浅色或深色
   - 应用自动跟随

2. **验证默认主题**
   - 应该显示绿色主题 `#4A9D6F`
   - 浅色和深色模式都正常工作

---

## 🎨 颜色使用示例

### 在代码中使用动态颜色

```dart
// 主色
Theme.of(context).colorScheme.primary

// 主色容器
Theme.of(context).colorScheme.primaryContainer

// 表面色
Theme.of(context).colorScheme.surface

// 背景色
Theme.of(context).colorScheme.background

// 错误色
Theme.of(context).colorScheme.error

// 文字颜色（在主色上）
Theme.of(context).colorScheme.onPrimary

// 文字颜色（在表面上）
Theme.of(context).colorScheme.onSurface
```

### 示例：按钮

```dart
ElevatedButton(
  style: ElevatedButton.styleFrom(
    backgroundColor: Theme.of(context).colorScheme.primary,
    foregroundColor: Theme.of(context).colorScheme.onPrimary,
  ),
  onPressed: () {},
  child: Text('按钮'),
)
```

### 示例：卡片

```dart
Card(
  color: Theme.of(context).colorScheme.surfaceVariant,
  child: Padding(
    padding: EdgeInsets.all(16),
    child: Text(
      '内容',
      style: TextStyle(
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    ),
  ),
)
```

---

## 📊 Material 3 颜色角色

### 主要颜色
- **Primary**: 应用的主色调
- **OnPrimary**: 主色上的文字/图标颜色
- **PrimaryContainer**: 主色的容器色
- **OnPrimaryContainer**: 主色容器上的文字颜色

### 辅助颜色
- **Secondary**: 辅助色
- **OnSecondary**: 辅助色上的文字颜色
- **SecondaryContainer**: 辅助色容器
- **OnSecondaryContainer**: 辅助色容器上的文字颜色

### 第三色
- **Tertiary**: 第三色（强调色）
- **OnTertiary**: 第三色上的文字颜色
- **TertiaryContainer**: 第三色容器
- **OnTertiaryContainer**: 第三色容器上的文字颜色

### 表面色
- **Surface**: 表面色（卡片、对话框等）
- **OnSurface**: 表面上的文字颜色
- **SurfaceVariant**: 表面变体色
- **OnSurfaceVariant**: 表面变体上的文字颜色

### 其他
- **Background**: 背景色
- **OnBackground**: 背景上的文字颜色
- **Error**: 错误色
- **OnError**: 错误色上的文字颜色
- **Outline**: 边框色
- **Shadow**: 阴影色

---

## 🔄 迁移现有代码

### 替换硬编码颜色

**之前**:
```dart
Container(
  color: Colors.cyan,
  child: Text(
    'Hello',
    style: TextStyle(color: Colors.white),
  ),
)
```

**之后**:
```dart
Container(
  color: Theme.of(context).colorScheme.primary,
  child: Text(
    'Hello',
    style: TextStyle(
      color: Theme.of(context).colorScheme.onPrimary,
    ),
  ),
)
```

### 替换固定颜色

**之前**:
```dart
AppBar(
  backgroundColor: Colors.cyan,
)
```

**之后**:
```dart
AppBar(
  backgroundColor: Theme.of(context).colorScheme.surface,
)
```

---

## 💡 最佳实践

### 1. 使用主题颜色
- ✅ 始终使用 `Theme.of(context).colorScheme`
- ❌ 避免硬编码颜色值
- ✅ 让系统自动适配

### 2. 保持对比度
- ✅ 使用 `onPrimary`、`onSurface` 等确保可读性
- ✅ Material 3 自动确保 WCAG 对比度标准

### 3. 测试多种场景
- ✅ 测试不同壁纸颜色
- ✅ 测试浅色和深色模式
- ✅ 测试不支持动态颜色的设备

### 4. 提供降级方案
- ✅ 设置合适的默认主题色
- ✅ 确保在所有设备上都有良好体验

---

## 🐛 常见问题

### Q1: 为什么颜色没有变化？
**A**: 
- 确保设备是 Android 12+
- 检查是否安装了 `dynamic_color` 包
- 尝试更换壁纸后重启应用

### Q2: iOS 支持动态取色吗？
**A**: 
- iOS 不支持系统级动态取色
- 但支持浅色/深色模式切换
- 使用默认绿色主题

### Q3: 如何自定义默认颜色？
**A**: 
修改 `main.dart` 中的 `seedColor`:
```dart
ColorScheme.fromSeed(
  seedColor: Color(0xFFYourColor),
)
```

### Q4: 动态颜色会影响性能吗？
**A**: 
- 不会，颜色提取由系统完成
- 应用只是读取系统颜色
- 性能影响可以忽略不计

---

## 📚 参考资源

- [Material Design 3 - Dynamic Color](https://m3.material.io/styles/color/dynamic-color/overview)
- [dynamic_color package](https://pub.dev/packages/dynamic_color)
- [Flutter Material 3](https://docs.flutter.dev/ui/design/material)
- [Android 12 Material You](https://material.io/blog/announcing-material-you)

---

## ✅ 检查清单

- [x] 添加 `dynamic_color` 依赖
- [x] 更新 `main.dart` 使用 `DynamicColorBuilder`
- [x] 设置默认主题色（绿色 #4A9D6F）
- [x] 支持浅色和深色模式
- [x] 使用 `harmonized()` 协调颜色
- [ ] 在 Android 12+ 设备上测试
- [ ] 测试不同壁纸颜色
- [ ] 测试浅色/深色模式切换
- [ ] 在 iOS 上测试降级方案

---

## 🎉 效果

启用动态取色后：
- ✅ 应用自动适配用户壁纸颜色
- ✅ 提供个性化的视觉体验
- ✅ 符合 Material Design 3 规范
- ✅ 在所有设备上都有良好体验
- ✅ 无需用户手动配置
