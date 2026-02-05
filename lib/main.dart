import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:dynamic_color/dynamic_color.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'pages/explore_page.dart';
import 'pages/list_page.dart';
import 'pages/publish_page.dart';
import 'pages/favorites_page.dart';
import 'pages/profile_page.dart';
import 'config/amap_config.dart';
import 'package:amap_map/amap_map.dart';
import 'package:fl_amap/fl_amap.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (!kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS)) {
    await FlAMap().setAMapKey(
      iosKey: AMapConfig.apiKeys.iosKey ?? '',
      androidKey: AMapConfig.apiKeys.androidKey ?? '',
    );
  }

  final prefs = await SharedPreferences.getInstance();
  runApp(MyApp(prefs: prefs));
}

class MyApp extends StatefulWidget {
  const MyApp({super.key, required this.prefs});

  final SharedPreferences prefs;

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late final AppThemeController _themeController;
  bool _amapInitialized = false;

  @override
  void initState() {
    super.initState();
    _themeController = AppThemeController(widget.prefs);
  }

  @override
  void dispose() {
    _themeController.dispose();
    super.dispose();
  }

  static final _defaultLightColorScheme = ColorScheme.fromSeed(
    seedColor: const Color(0xFF4A9D6F),
    brightness: Brightness.light,
  );

  static final _defaultDarkColorScheme = ColorScheme.fromSeed(
    seedColor: const Color(0xFF4A9D6F),
    brightness: Brightness.dark,
  );

  @override
  Widget build(BuildContext context) {
    if (!_amapInitialized) {
      AMapInitializer.updatePrivacyAgree(AMapConfig.privacyStatement);
      AMapInitializer.init(context, apiKey: AMapConfig.apiKeys);
      _amapInitialized = true;
    }
    return AppThemeScope(
      controller: _themeController,
      child: AnimatedBuilder(
        animation: _themeController,
        builder: (context, _) {
          return DynamicColorBuilder(
            builder: (ColorScheme? lightDynamic, ColorScheme? darkDynamic) {
              ColorScheme lightColorScheme;
              ColorScheme darkColorScheme;

              final useDynamicColor = _themeController.useDynamicColor;
              if (useDynamicColor && lightDynamic != null && darkDynamic != null) {
                // 使用系统动态颜色
                lightColorScheme = lightDynamic.harmonized();
                darkColorScheme = darkDynamic.harmonized();
              } else {
                // 使用默认绿色主题
                lightColorScheme = _defaultLightColorScheme;
                darkColorScheme = _defaultDarkColorScheme;
              }

              return MaterialApp(
                title: 'LotShare',
                theme: ThemeData(
                  colorScheme: lightColorScheme,
                  useMaterial3: true,
                ),
                darkTheme: ThemeData(
                  colorScheme: darkColorScheme,
                  useMaterial3: true,
                ),
                themeMode: _themeController.themeMode,
                builder: (context, child) {
                  final mediaQuery = MediaQuery.of(context);
                  return MediaQuery(
                    data: mediaQuery.copyWith(
                      textScaleFactor: _themeController.textScale,
                    ),
                    child: child ?? const SizedBox.shrink(),
                  );
                },
                home: const MainNavigation(),
              );
            },
          );
        },
      ),
    );
  }
}

class AppThemeController extends ChangeNotifier {
  AppThemeController(this._prefs) {
    final modeIndex = _prefs.getInt(_themeModeKey) ?? 0;
    _themeMode = ThemeMode.values[modeIndex.clamp(0, ThemeMode.values.length - 1)];
    _useDynamicColor = _prefs.getBool(_useDynamicColorKey) ?? true;
    _textScale = _prefs.getDouble(_textScaleKey) ?? 1.0;
  }

  static const String _themeModeKey = 'settings_theme_mode';
  static const String _useDynamicColorKey = 'settings_use_dynamic_color';
  static const String _textScaleKey = 'settings_text_scale';

  final SharedPreferences _prefs;
  ThemeMode _themeMode = ThemeMode.system;
  bool _useDynamicColor = true;
  double _textScale = 1.0;

  ThemeMode get themeMode => _themeMode;
  bool get useDynamicColor => _useDynamicColor;
  double get textScale => _textScale;

  void setThemeMode(ThemeMode mode) {
    if (_themeMode == mode) return;
    _themeMode = mode;
    _prefs.setInt(_themeModeKey, mode.index);
    notifyListeners();
  }

  void setUseDynamicColor(bool value) {
    if (_useDynamicColor == value) return;
    _useDynamicColor = value;
    _prefs.setBool(_useDynamicColorKey, value);
    notifyListeners();
  }

  void setTextScale(double value) {
    if (_textScale == value) return;
    _textScale = value;
    _prefs.setDouble(_textScaleKey, value);
    notifyListeners();
  }
}

class AppThemeScope extends InheritedNotifier<AppThemeController> {
  const AppThemeScope({
    super.key,
    required AppThemeController controller,
    required Widget child,
  }) : super(notifier: controller, child: child);

  static AppThemeController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppThemeScope>();
    assert(scope != null, 'AppThemeScope not found in context');
    return scope!.notifier!;
  }
}

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _currentIndex = 0;

  final List<Widget> _pages = const [
    ExplorePage(),
    ListPage(),
    PublishPage(),
    FavoritesPage(),
    ProfilePage(),
  ];

  void _onItemTapped(int index) {
    if (index == 2) {
      _showPublishModal();
    } else {
      setState(() {
        _currentIndex = index;
      });
    }
  }

  void _showPublishModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const PublishPage(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _pages[_currentIndex],
      floatingActionButton: FloatingActionButton.large(
        onPressed: () => _onItemTapped(2),
        elevation: 4,
        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
        child: Icon(
          Icons.add,
          size: 32,
          color: Theme.of(context).colorScheme.onPrimaryContainer,
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: BottomAppBar(
        shape: const CircularNotchedRectangle(),
        notchMargin: 8.0,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildNavItem(Icons.explore_outlined, Icons.explore, '探索', 0),
            _buildNavItem(Icons.list_outlined, Icons.list, '列表', 1),
            const SizedBox(width: 80),
            _buildNavItem(Icons.favorite_outline, Icons.favorite, '收藏', 3),
            _buildNavItem(Icons.person_outline, Icons.person, '我的', 4),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem(
    IconData icon,
    IconData selectedIcon,
    String label,
    int index,
  ) {
    final isSelected = _currentIndex == index;
    final colorScheme = Theme.of(context).colorScheme;

    return Expanded(
      child: InkWell(
        onTap: () => _onItemTapped(index),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isSelected ? selectedIcon : icon,
              color: isSelected ? colorScheme.primary : colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: isSelected ? colorScheme.primary : colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
