import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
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
import 'l10n/app_localizations.dart';
import 'utils/modal_insets.dart';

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
              if (useDynamicColor &&
                  lightDynamic != null &&
                  darkDynamic != null) {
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
                locale: _themeController.locale,
                supportedLocales: AppLocalizations.supportedLocales,
                localizationsDelegates: const [
                  AppLocalizations.delegate,
                  GlobalMaterialLocalizations.delegate,
                  GlobalWidgetsLocalizations.delegate,
                  GlobalCupertinoLocalizations.delegate,
                ],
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
    _themeMode =
        ThemeMode.values[modeIndex.clamp(0, ThemeMode.values.length - 1)];
    _useDynamicColor = _prefs.getBool(_useDynamicColorKey) ?? true;
    _textScale = _prefs.getDouble(_textScaleKey) ?? 1.0;
    _useGlassEffect = _prefs.getBool(_useGlassEffectKey) ?? false;
    _localeCode = _prefs.getString(_localeKey) ?? 'system';
    _locale = _decodeLocale(_localeCode);
  }

  static const String _themeModeKey = 'settings_theme_mode';
  static const String _useDynamicColorKey = 'settings_use_dynamic_color';
  static const String _textScaleKey = 'settings_text_scale';
  static const String _useGlassEffectKey = 'settings_use_glass_effect';
  static const String _localeKey = 'settings_locale';

  final SharedPreferences _prefs;
  ThemeMode _themeMode = ThemeMode.system;
  bool _useDynamicColor = true;
  double _textScale = 1.0;
  bool _useGlassEffect = false;
  String _localeCode = 'system';
  Locale? _locale;

  ThemeMode get themeMode => _themeMode;
  bool get useDynamicColor => _useDynamicColor;
  double get textScale => _textScale;
  bool get useGlassEffect => _useGlassEffect;
  Locale? get locale => _locale;
  String get localeCode => _localeCode;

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

  void setUseGlassEffect(bool value) {
    if (_useGlassEffect == value) return;
    _useGlassEffect = value;
    _prefs.setBool(_useGlassEffectKey, value);
    notifyListeners();
  }

  void setLocaleCode(String code) {
    if (_localeCode == code) return;
    _localeCode = code;
    _locale = _decodeLocale(code);
    _prefs.setString(_localeKey, code);
    notifyListeners();
  }

  Locale? _decodeLocale(String code) {
    switch (code) {
      case 'en':
        return const Locale('en');
      case 'zh_TW':
        return const Locale('zh', 'TW');
      case 'zh':
        return const Locale('zh');
      case 'system':
      default:
        return null;
    }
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
  static const Duration _navAnimDuration = Duration(milliseconds: 220);
  final GlobalKey<FavoritesPageState> _favoritesKey =
      GlobalKey<FavoritesPageState>();

  final List<Widget?> _pages = List<Widget?>.filled(5, null);

  Widget _createPage(int index) {
    switch (index) {
      case 0:
        return const ExplorePage();
      case 1:
        return const ListPage();
      case 2:
        return const SizedBox.shrink();
      case 3:
        return FavoritesPage(key: _favoritesKey);
      case 4:
        return const ProfilePage();
      default:
        return const SizedBox.shrink();
    }
  }

  void _onItemTapped(int index) {
    if (index == 2) {
      _showPublishModal();
    } else {
      setState(() {
        _currentIndex = index;
        _pages[index] ??= _createPage(index);
      });
      if (index == 3) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _favoritesKey.currentState?.refresh();
        });
      }
    }
  }

  Future<void> _showPublishModal() async {
    final selectedType = await showPublishTypePicker(context);
    if (!mounted || selectedType == null) return;

    Widget page;
    switch (selectedType) {
      case PublishToiletType.publicToilet:
        page = const PublishPage();
        break;
      case PublishToiletType.subwayToilet:
        page = const SubwayPublishPlaceholderPage();
        break;
    }

    if (!mounted) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (context) => page,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final themeController = AppThemeScope.of(context);
    final useGlass = themeController.useGlassEffect;
    final bottomInset = MediaQuery.of(context).padding.bottom;
    final glassBodyPadding = useGlass ? (74.0 + 10.0 + bottomInset) : 0.0;
    _pages[0] ??= _createPage(0);
    return Scaffold(
      extendBody: useGlass,
      body: ValueListenableBuilder<int>(
        valueListenable: ModalInsetsController.activeCount,
        builder: (context, count, child) {
          if (count == 0) return child!;
          final mq = MediaQuery.of(context);
          return MediaQuery(
            data: mq.copyWith(viewInsets: EdgeInsets.zero),
            child: child!,
          );
        },
        child: AnimatedPadding(
          duration: _navAnimDuration,
          curve: Curves.easeOutCubic,
          padding: EdgeInsets.only(bottom: glassBodyPadding),
          child: Stack(
            children: List.generate(_pages.length, (index) {
              final page = _pages[index];
              if (page == null && index != _currentIndex) {
                return const SizedBox.shrink();
              }
              final child = page ?? _createPage(index);
              _pages[index] = child;
              return Offstage(
                offstage: _currentIndex != index,
                child: child,
              );
            }),
          ),
        ),
      ),
      bottomNavigationBar: _buildBottomNavBar(colorScheme, useGlass),
    );
  }

  Widget _buildBottomNavBar(ColorScheme colorScheme, bool useGlass) {
    final bar = NavigationBarTheme(
      data: NavigationBarThemeData(
        height: 74,
        indicatorColor: colorScheme.secondaryContainer,
        indicatorShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        labelTextStyle: MaterialStateProperty.resolveWith((states) {
          final isSelected = states.contains(MaterialState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
            color: isSelected
                ? colorScheme.onSecondaryContainer
                : colorScheme.onSurfaceVariant,
          );
        }),
      ),
      child: NavigationBar(
        selectedIndex: _currentIndex,
        backgroundColor: Colors.transparent,
        onDestinationSelected: _onItemTapped,
        destinations: [
          _buildDestination(
            Icons.explore_outlined,
            Icons.explore,
            context.l10n.tr('nav_explore'),
            0,
          ),
          _buildDestination(
            Icons.list_outlined,
            Icons.list,
            context.l10n.tr('nav_list'),
            1,
          ),
          _buildDestination(
            Icons.add_circle_outline,
            Icons.add_circle,
            context.l10n.tr('nav_publish'),
            2,
          ),
          _buildDestination(
            Icons.favorite_outline,
            Icons.favorite,
            context.l10n.tr('nav_favorites'),
            3,
          ),
          _buildDestination(
            Icons.person_outline,
            Icons.person,
            context.l10n.tr('nav_profile'),
            4,
          ),
        ],
      ),
    );

    if (!useGlass) {
      return bar;
    }

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
            child: Container(
              decoration: BoxDecoration(
                color: colorScheme.surface.withOpacity(0.75),
                border: Border.all(
                  color: colorScheme.outlineVariant.withOpacity(0.5),
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: bar,
            ),
          ),
        ),
      ),
    );
  }

  NavigationDestination _buildDestination(
    IconData icon,
    IconData selectedIcon,
    String label,
    int index,
  ) {
    final isSelected = _currentIndex == index;

    return NavigationDestination(
      icon: AnimatedScale(
        scale: isSelected ? 1.06 : 1.0,
        duration: _navAnimDuration,
        curve: Curves.easeOutCubic,
        child: _buildNavIcon(
          icon,
          isSelected: isSelected,
          isPublish: index == 2,
        ),
      ),
      selectedIcon: AnimatedScale(
        scale: index == 2 ? 1.24 : 1.14,
        duration: _navAnimDuration,
        curve: Curves.easeOutBack,
        child: _buildNavIcon(
          selectedIcon,
          isSelected: true,
          isPublish: index == 2,
        ),
      ),
      label: label,
    );
  }

  Widget _buildNavIcon(
    IconData icon, {
    required bool isSelected,
    required bool isPublish,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final iconSize = isPublish ? 28.0 : 26.0;
    if (!isPublish) {
      return AnimatedOpacity(
        opacity: isSelected ? 1 : 0.7,
        duration: _navAnimDuration,
        child: Icon(
          icon,
          size: iconSize,
          color: isSelected
              ? colorScheme.onSecondaryContainer
              : colorScheme.onSurfaceVariant,
        ),
      );
    }

    return AnimatedContainer(
      duration: _navAnimDuration,
      curve: Curves.easeOutCubic,
      padding: EdgeInsets.all(isSelected ? 8 : 6),
      decoration: BoxDecoration(
        color:
            isSelected ? colorScheme.primary : colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          if (isSelected)
            BoxShadow(
              color: colorScheme.primary.withOpacity(0.28),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
        ],
      ),
      child: Icon(
        icon,
        size: iconSize,
        color: isSelected
            ? colorScheme.onPrimary
            : colorScheme.onSecondaryContainer,
      ),
    );
  }
}
