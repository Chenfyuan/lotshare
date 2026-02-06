import 'package:flutter/material.dart';
import 'about_page.dart';
import '../main.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../widgets/glass_widgets.dart';
import '../utils/map_launcher.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  static const String _lastCacheClearAtKey = 'settings_last_cache_clear_at';
  static const String _notificationsKey = 'settings_notifications_enabled';

  SharedPreferences? _prefs;
  DateTime? _lastCacheClearAt;
  bool _compactMode = false;
  bool _notificationsEnabled = true;
  bool _highContrast = false;
  bool _voiceGuide = false;
  bool _accessibilityFirst = true;
  String? _preferredMapId;

  @override
  void initState() {
    super.initState();
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    final preferredMapId = await MapLauncher.getPreferredMapId();
    if (!mounted) return;
    setState(() {
      _prefs = prefs;
      _preferredMapId = preferredMapId;
      _notificationsEnabled =
          prefs.getBool(_notificationsKey) ?? _notificationsEnabled;
      final lastClear = prefs.getInt(_lastCacheClearAtKey);
      _lastCacheClearAt = lastClear == null
          ? _lastCacheClearAt
          : DateTime.fromMillisecondsSinceEpoch(lastClear);
    });
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final themeController = AppThemeScope.of(context);
    final useGlass = themeController.useGlassEffect;

    return Scaffold(
      appBar: useGlass
          ? const GlassAppBar(
              title: Text('设置'),
              centerTitle: true,
            )
          : AppBar(
              title: const Text('设置'),
              centerTitle: true,
            ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 8),
                children: [
                  _SectionHeader(title: '通用'),
                  _SettingsTile(
                    icon: Icons.translate,
                    title: '语言设置',
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '简体中文',
                          style: TextStyle(color: colorScheme.onSurfaceVariant),
                        ),
                        const SizedBox(width: 6),
                        Icon(
                          Icons.chevron_right,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ],
                    ),
                    onTap: () {
                      _showToast(context, '语言设置暂未开放');
                    },
                  ),
                  _SettingsTile(
                    icon: Icons.delete_outline,
                    title: '清除缓存',
                    subtitle: _lastCacheClearAt == null
                        ? '上次清理：暂无记录'
                        : '上次清理：${_formatDateTime(_lastCacheClearAt!)}',
                    trailing: Text(
                      '124 MB',
                      style: TextStyle(color: colorScheme.onSurfaceVariant),
                    ),
                    onTap: () {
                      setState(() {
                        _lastCacheClearAt = DateTime.now();
                      });
                      _prefs?.setInt(
                        _lastCacheClearAtKey,
                        _lastCacheClearAt!.millisecondsSinceEpoch,
                      );
                      _showToast(context, '缓存已清理');
                    },
                  ),
                  _SettingsTile(
                    icon: Icons.map_outlined,
                    title: '默认地图',
                    subtitle: '用于导航时优先打开的地图',
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _preferredMapId == null
                              ? '未设置'
                              : MapLauncher.displayNameForId(
                                  _preferredMapId!,
                                ),
                          style: TextStyle(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Icon(
                          Icons.chevron_right,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ],
                    ),
                    onTap: () async {
                      await MapLauncher.selectPreferredMap(
                        context,
                        useGlass: useGlass,
                      );
                      final preferred =
                          await MapLauncher.getPreferredMapId();
                      if (!mounted) return;
                      setState(() {
                        _preferredMapId = preferred;
                      });
                    },
                  ),
                  const SizedBox(height: 8),
                  _SectionHeader(title: '个性化'),
                  _SettingsTile(
                    icon: Icons.brightness_6_outlined,
                    title: '主题模式',
                    subtitle: '系统 / 浅色 / 深色',
                    trailing: _buildThemeModeChip(themeController.themeMode),
                    onTap: () {},
                  ),
                  _SettingsPanel(
                    child: SegmentedButton<ThemeMode>(
                      segments: const [
                        ButtonSegment(
                          value: ThemeMode.system,
                          label: Text('系统'),
                          icon: Icon(Icons.settings_suggest_outlined),
                        ),
                        ButtonSegment(
                          value: ThemeMode.light,
                          label: Text('浅色'),
                          icon: Icon(Icons.light_mode_outlined),
                        ),
                        ButtonSegment(
                          value: ThemeMode.dark,
                          label: Text('深色'),
                          icon: Icon(Icons.dark_mode_outlined),
                        ),
                      ],
                      selected: {themeController.themeMode},
                      onSelectionChanged: (selection) {
                        themeController.setThemeMode(selection.first);
                      },
                      showSelectedIcon: false,
                    ),
                  ),
                  _SettingsTile(
                    icon: Icons.palette_outlined,
                    title: '动态取色',
                    subtitle: '根据壁纸颜色自动调整应用主题（需系统支持）',
                    trailing: Switch(
                      value: themeController.useDynamicColor,
                      onChanged: (value) {
                        themeController.setUseDynamicColor(value);
                      },
                    ),
                    onTap: () {
                      themeController.setUseDynamicColor(
                        !themeController.useDynamicColor,
                      );
                    },
                  ),
                  _SettingsTile(
                    icon: Icons.blur_on_outlined,
                    title: '磨砂玻璃',
                    subtitle: '顶部/底部栏显示玻璃效果',
                    trailing: Switch(
                      value: themeController.useGlassEffect,
                      onChanged: (value) {
                        themeController.setUseGlassEffect(value);
                      },
                    ),
                    onTap: () {
                      themeController.setUseGlassEffect(
                        !themeController.useGlassEffect,
                      );
                    },
                  ),
                  _SettingsTile(
                    icon: Icons.text_fields,
                    title: '字体大小',
                    subtitle: themeController.textScale == 1.0
                        ? '标准'
                        : '当前 ${themeController.textScale.toStringAsFixed(1)}x',
                    trailing: Text(
                      themeController.textScale.toStringAsFixed(1),
                      style: TextStyle(color: colorScheme.onSurfaceVariant),
                    ),
                    onTap: () {},
                  ),
                  _SettingsPanel(
                    child: Slider(
                      value: themeController.textScale,
                      min: 0.8,
                      max: 1.3,
                      divisions: 5,
                      label: themeController.textScale.toStringAsFixed(1),
                      onChanged: (value) {
                        themeController.setTextScale(value);
                      },
                    ),
                  ),
                  const SizedBox(height: 8),
                  _SectionHeader(title: '通知'),
                  _SettingsTile(
                    icon: Icons.notifications_outlined,
                    title: '推送通知',
                    subtitle: '重要提醒、附近新增卫生间',
                    trailing: Switch(
                      value: _notificationsEnabled,
                      onChanged: (value) {
                        setState(() {
                          _notificationsEnabled = value;
                        });
                        _prefs?.setBool(_notificationsKey, value);
                      },
                    ),
                    onTap: () {
                      setState(() {
                        _notificationsEnabled = !_notificationsEnabled;
                      });
                      _prefs?.setBool(_notificationsKey, _notificationsEnabled);
                    },
                  ),
                  const SizedBox(height: 8),
                  _SectionHeader(title: '隐私与权限'),
                  _SettingsTile(
                    icon: Icons.location_on_outlined,
                    title: '位置权限',
                    subtitle: '使用中 · 仅在使用应用时',
                    trailing: Icon(
                      Icons.chevron_right,
                      color: colorScheme.onSurfaceVariant,
                    ),
                    onTap: () {
                      _showToast(context, '位置权限设置暂未开放');
                    },
                  ),
                  _SettingsTile(
                    icon: Icons.policy_outlined,
                    title: '隐私政策',
                    trailing: Icon(
                      Icons.chevron_right,
                      color: colorScheme.onSurfaceVariant,
                    ),
                    onTap: () {
                      _showToast(context, '隐私政策页面待接入');
                    },
                  ),
                  const SizedBox(height: 8),
                  _SectionHeader(title: '账号与安全'),
                  _SettingsTile(
                    icon: Icons.logout,
                    title: '退出登录',
                    subtitle: '退出当前账号',
                    trailing: Icon(
                      Icons.chevron_right,
                      color: colorScheme.onSurfaceVariant,
                    ),
                    titleColor: colorScheme.error,
                    onTap: () {
                      _showToast(context, '已退出登录');
                    },
                  ),
                  const SizedBox(height: 8),
                  _SectionHeader(title: '关于'),
                  _SettingsTile(
                    icon: Icons.info_outline,
                    title: '关于',
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'v2.4.0',
                          style: TextStyle(color: colorScheme.onSurfaceVariant),
                        ),
                        const SizedBox(width: 6),
                        Icon(
                          Icons.chevron_right,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ],
                    ),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (context) => const AboutPage()),
                      );
                    },
                  ),
                ],
              ),
            ),
            // _FooterBadge(),
          ],
        ),
      ),
    );
  }

  void _showToast(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  String _formatDateTime(DateTime time) {
    final two = (int value) => value.toString().padLeft(2, '0');
    return '${time.year}-${two(time.month)}-${two(time.day)} '
        '${two(time.hour)}:${two(time.minute)}';
  }

  Widget _buildThemeModeChip(ThemeMode mode) {
    String label;
    switch (mode) {
      case ThemeMode.light:
        label = '浅色';
        break;
      case ThemeMode.dark:
        label = '深色';
        break;
      case ThemeMode.system:
        label = '系统';
        break;
    }
    return Text(
      label,
      style: TextStyle(
        fontSize: 12,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: colorScheme.primary,
          letterSpacing: 0.6,
        ),
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.titleColor,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final Color? titleColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: colorScheme.surfaceVariant,
        borderRadius: BorderRadius.circular(16),
      ),
      child: ListTile(
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: colorScheme.primaryContainer,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: colorScheme.onPrimaryContainer),
        ),
        title: Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: titleColor ?? colorScheme.onSurface,
          ),
        ),
        subtitle: subtitle == null
            ? null
            : Text(
                subtitle!,
                style: TextStyle(
                  fontSize: 12,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
        trailing: trailing,
        onTap: onTap,
      ),
    );
  }
}

class _SettingsPanel extends StatelessWidget {
  const _SettingsPanel({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 6),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colorScheme.surfaceVariant,
        borderRadius: BorderRadius.circular(16),
      ),
      child: child,
    );
  }
}

class _FooterBadge extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: colorScheme.primaryContainer,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.group_outlined,
              color: colorScheme.onPrimaryContainer,
              size: 28,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '为美好的世界献上祝福！',
            style: TextStyle(
              fontSize: 12,
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
