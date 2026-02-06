import 'package:flutter/material.dart';
import 'about_page.dart';
import '../main.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../widgets/glass_widgets.dart';
import '../utils/map_launcher.dart';
import '../l10n/app_localizations.dart';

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
    final l10n = context.l10n;
    final themeController = AppThemeScope.of(context);
    final useGlass = themeController.useGlassEffect;

    return Scaffold(
      appBar: useGlass
          ? GlassAppBar(
              title: Text(l10n.tr('title_settings')),
              centerTitle: true,
            )
          : AppBar(
              title: Text(l10n.tr('title_settings')),
              centerTitle: true,
            ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 8),
                children: [
                  _SectionHeader(title: l10n.tr('label_general')),
                  _SettingsTile(
                    icon: Icons.translate,
                    title: l10n.tr('label_language'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _languageLabel(themeController, l10n),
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
                      _showLanguageSheet(themeController, l10n, useGlass);
                    },
                  ),
                  _SettingsTile(
                    icon: Icons.delete_outline,
                    title: l10n.tr('label_clear_cache'),
                    subtitle: _lastCacheClearAt == null
                        ? l10n.tr('label_last_clear_none')
                        : '${l10n.tr('label_last_clear_prefix')}${_formatDateTime(_lastCacheClearAt!)}',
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
                      _showToast(context, l10n.tr('label_cache_cleared'));
                    },
                  ),
                  _SettingsTile(
                    icon: Icons.map_outlined,
                    title: l10n.tr('label_default_map'),
                    subtitle: l10n.tr('label_default_map_desc'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _preferredMapId == null
                              ? l10n.tr('label_not_set')
                              : MapLauncher.displayNameForId(
                                  context,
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
                  _SectionHeader(title: l10n.tr('label_personalization')),
                  _SettingsTile(
                    icon: Icons.brightness_6_outlined,
                    title: l10n.tr('label_theme_mode'),
                    subtitle: l10n.tr('label_theme_mode_desc'),
                    trailing: _buildThemeModeChip(themeController.themeMode),
                    onTap: () {},
                  ),
                  _SettingsPanel(
                    child: SegmentedButton<ThemeMode>(
                      segments: [
                        ButtonSegment(
                          value: ThemeMode.system,
                          label: Text(l10n.tr('label_theme_system')),
                          icon: const Icon(Icons.settings_suggest_outlined),
                        ),
                        ButtonSegment(
                          value: ThemeMode.light,
                          label: Text(l10n.tr('label_theme_light')),
                          icon: const Icon(Icons.light_mode_outlined),
                        ),
                        ButtonSegment(
                          value: ThemeMode.dark,
                          label: Text(l10n.tr('label_theme_dark')),
                          icon: const Icon(Icons.dark_mode_outlined),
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
                    title: l10n.tr('label_dynamic_color'),
                    subtitle: l10n.tr('label_dynamic_color_desc'),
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
                    title: l10n.tr('label_glass_effect'),
                    subtitle: l10n.tr('label_glass_desc'),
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
                    title: l10n.tr('label_text_size'),
                    subtitle: themeController.textScale == 1.0
                        ? l10n.tr('label_text_size_standard')
                        : '${l10n.tr('label_text_size_current')} ${themeController.textScale.toStringAsFixed(1)}x',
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
                //  const SizedBox(height: 8),
                 // _SectionHeader(title: l10n.tr('label_notifications')),
                 //  _SettingsTile(
                 //    icon: Icons.notifications_outlined,
                 //    title: l10n.tr('label_push_notifications'),
                 //    subtitle: l10n.tr('label_push_desc'),
                 //    trailing: Switch(
                 //      value: _notificationsEnabled,
                 //      onChanged: (value) {
                 //        setState(() {
                 //          _notificationsEnabled = value;
                 //        });
                 //        _prefs?.setBool(_notificationsKey, value);
                 //      },
                 //    ),
                 //    onTap: () {
                 //      setState(() {
                 //        _notificationsEnabled = !_notificationsEnabled;
                 //      });
                 //      _prefs?.setBool(_notificationsKey, _notificationsEnabled);
                 //    },
                 //  ),
                 // const SizedBox(height: 8),
                 // _SectionHeader(title: l10n.tr('label_privacy_permissions')),
                 //  _SettingsTile(
                 //    icon: Icons.location_on_outlined,
                 //    title: l10n.tr('label_location_permission'),
                 //    subtitle: l10n.tr('label_location_permission_desc'),
                 //    trailing: Icon(
                 //      Icons.chevron_right,
                 //      color: colorScheme.onSurfaceVariant,
                 //    ),
                 //    onTap: () {
                 //      _showToast(
                 //        context,
                 //        l10n.tr('label_location_permission_unavailable'),
                 //      );
                 //    },
                 //  ),
                 //  _SettingsTile(
                 //    icon: Icons.policy_outlined,
                 //    title: l10n.tr('label_privacy_policy'),
                 //    trailing: Icon(
                 //      Icons.chevron_right,
                 //      color: colorScheme.onSurfaceVariant,
                 //    ),
                 //    onTap: () {
                 //      _showToast(
                 //        context,
                 //        l10n.tr('label_privacy_policy_pending'),
                 //      );
                 //    },
                 //  ),
                  const SizedBox(height: 8),
                  _SectionHeader(title: l10n.tr('label_account_security')),
                  _SettingsTile(
                    icon: Icons.logout,
                    title: l10n.tr('label_logout'),
                    subtitle: l10n.tr('label_logout_desc'),
                    trailing: Icon(
                      Icons.chevron_right,
                      color: colorScheme.onSurfaceVariant,
                    ),
                    titleColor: colorScheme.error,
                    onTap: () {
                      _showToast(context, l10n.tr('label_logged_out'));
                    },
                  ),
                  const SizedBox(height: 8),
                  _SectionHeader(title: l10n.tr('label_about')),
                  _SettingsTile(
                    icon: Icons.info_outline,
                    title: l10n.tr('label_about'),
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

  String _languageLabel(AppThemeController controller, AppLocalizations l10n) {
    switch (controller.localeCode) {
      case 'en':
        return l10n.tr('label_language_en');
      case 'zh_TW':
        return l10n.tr('label_language_zh_hant');
      case 'zh':
        return l10n.tr('label_language_zh_hans');
      case 'system':
      default:
        return l10n.tr('label_language_system');
    }
  }

  void _showLanguageSheet(
    AppThemeController controller,
    AppLocalizations l10n,
    bool useGlass,
  ) {
    showModalBottomSheet(
      context: context,
      useSafeArea: true,
      backgroundColor: useGlass ? Colors.transparent : null,
      builder: (context) {
        final colorScheme = Theme.of(context).colorScheme;
        final options = <Map<String, String>>[
          {'code': 'system', 'label': l10n.tr('label_language_system')},
          {'code': 'en', 'label': l10n.tr('label_language_en')},
          {'code': 'zh', 'label': l10n.tr('label_language_zh_hans')},
          {'code': 'zh_TW', 'label': l10n.tr('label_language_zh_hant')},
        ];
        final content = Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (useGlass)
                Container(
                  width: 44,
                  height: 6,
                  decoration: BoxDecoration(
                    color: colorScheme.onSurfaceVariant.withOpacity(0.4),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              if (useGlass) const SizedBox(height: 12),
              ...options.map((option) {
                final code = option['code']!;
                final label = option['label']!;
                final isSelected = controller.localeCode == code;
                return ListTile(
                  leading: Icon(
                    isSelected ? Icons.check_circle : Icons.circle_outlined,
                    color: isSelected
                        ? colorScheme.primary
                        : colorScheme.onSurfaceVariant,
                  ),
                  title: Text(label),
                  onTap: () {
                    controller.setLocaleCode(code);
                    Navigator.pop(context);
                  },
                );
              }),
            ],
          ),
        );
        if (!useGlass) return content;
        return GlassSurface(
          blur: 24,
          opacity: 0.78,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: colorScheme.outlineVariant.withOpacity(0.6),
          ),
          child: content,
        );
      },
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
        label = context.l10n.tr('label_theme_light');
        break;
      case ThemeMode.dark:
        label = context.l10n.tr('label_theme_dark');
        break;
      case ThemeMode.system:
        label = context.l10n.tr('label_theme_system');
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
            context.l10n.tr('label_about_footer'),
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
