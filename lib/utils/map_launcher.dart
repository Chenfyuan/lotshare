import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../widgets/glass_widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../widgets/app_toast.dart';
import '../l10n/app_localizations.dart';

class MapAppOption {
  const MapAppOption({
    required this.id,
    required this.name,
    required this.uri,

  });

  final String id;
  final String name;
  final Uri uri;

}

class MapLauncher {
  const MapLauncher._();

  static const String _prefKey = 'preferred_map_app';
  static const double _defaultLat = 31.230416;
  static const double _defaultLng = 121.473701;

  static Future<void> openNavigation(
    BuildContext context, {
    required double lat,
    required double lng,
    required String label,
    bool useGlass = false,
    bool forcePick = false,
  }) async {
    if (kIsWeb) {
      final webUrl = Uri.parse(
        'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng',
      );
      if (await canLaunchUrl(webUrl)) {
        await launchUrl(webUrl, mode: LaunchMode.externalApplication);
      } else {
        _showToast(context, context.l10n.tr('label_map_open_failed'));
      }
      return;
    }

    final candidates = _buildCandidates(
      context: context,
      lat: lat,
      lng: lng,
      label: label,
    );

    final available = <MapAppOption>[];
    for (final item in candidates) {
      if (await canLaunchUrl(item.uri)) {
        available.add(item);
      }
    }

    if (!context.mounted) return;

    if (available.isEmpty) {
      _showToast(context, context.l10n.tr('label_map_not_found'));
      return;
    }

    if (!forcePick) {
      final preferred = await _getPreferredMapApp();
      if (preferred != null) {
        final matched =
            available.where((item) => item.id == preferred).toList();
        if (matched.isNotEmpty) {
          await launchUrl(
            matched.first.uri,
            mode: LaunchMode.externalApplication,
          );
          return;
        } else {
          await _clearPreferredMapApp();
        }
      }
    }

    if (available.length == 1) {
      await _setPreferredMapApp(available.first.id);
      await launchUrl(
        available.first.uri,
        mode: LaunchMode.externalApplication,
      );
      return;
    }

    await _showMapAppPicker(
      context,
      available,
      useGlass: useGlass,
      launchOnSelect: true,
    );
  }

  static Future<void> selectPreferredMap(
    BuildContext context, {
    bool useGlass = false,
  }) async {
    if (kIsWeb) {
      _showToast(context, context.l10n.tr('label_map_web_no_default'));
      return;
    }
    final candidates = _buildCandidates(
      context: context,
      lat: _defaultLat,
      lng: _defaultLng,
      label: context.l10n.tr('label_destination'),
    );
    final available = <MapAppOption>[];
    for (final item in candidates) {
      if (await canLaunchUrl(item.uri)) {
        available.add(item);
      }
    }
    if (!context.mounted) return;
    if (available.isEmpty) {
      _showToast(context, context.l10n.tr('label_map_not_found'));
      return;
    }
    await _showMapAppPicker(
      context,
      available,
      useGlass: useGlass,
      launchOnSelect: false,
    );
  }

  static Future<void> _showMapAppPicker(
    BuildContext context,
    List<MapAppOption> options, {
    required bool useGlass,
    required bool launchOnSelect,
  }
  ) async {
    if (!context.mounted) return;
    await showModalBottomSheet(
      context: context,
      showDragHandle: !useGlass,
      backgroundColor: useGlass ? Colors.transparent : null,
      builder: (context) {
        final colorScheme = Theme.of(context).colorScheme;
        final content = SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final maxHeight = constraints.maxHeight * 0.7;
              return ConstrainedBox(
                constraints: BoxConstraints(maxHeight: maxHeight),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (useGlass) ...[
                      const SizedBox(height: 10),
                      Center(
                        child: Container(
                          width: 44,
                          height: 6,
                          decoration: BoxDecoration(
                            color:
                                colorScheme.onSurfaceVariant.withOpacity(0.4),
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                    const SizedBox(height: 6),
                    Text(
                      context.l10n.tr('label_map_picker_title'),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 12),
                    Flexible(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Column(
                          children: options.map((item) {
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Card(
                                elevation: 0,
                                color: colorScheme.surfaceContainerHighest,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  side: BorderSide(
                                    color: colorScheme.outlineVariant
                                        .withOpacity(0.6),
                                  ),
                                ),
                                child: ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor:
                                        colorScheme.secondaryContainer,
                                    child: Icon(
                                      Icons.map_outlined,
                                      color:
                                          colorScheme.onSecondaryContainer,
                                    ),
                                  ),
                                  title: Text(
                                    item.name,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color: colorScheme.onSurface,
                                    ),
                                  ),
                                  subtitle: Text(
                                    context.l10n.tr(
                                      'label_map_picker_subtitle',
                                    ),
                                    style: TextStyle(
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                  trailing: Icon(
                                    Icons.arrow_forward_ios,
                                    size: 16,
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                  onTap: () async {
                                    Navigator.pop(context);
                                    await _setPreferredMapApp(item.id);
                                    if (launchOnSelect) {
                                      await launchUrl(
                                        item.uri,
                                        mode: LaunchMode.externalApplication,
                                      );
                                    } else {
                                      final message = context.l10n
                                          .tr('label_map_set_to')
                                          .replaceFirst('{map}', item.name);
                                      _showToast(context, message);
                                    }
                                  },
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                  ],
                ),
              );
            },
          ),
        );
        if (!useGlass) return content;
        return GlassSurface(
          blur: 28,
          opacity: 0.72,
          borderRadius:
              const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border(
            top: BorderSide(
              color: colorScheme.outlineVariant.withOpacity(0.6),
            ),
          ),
          child: content,
        );
      },
    );
  }

  static void _showToast(BuildContext context, String message) {
    if (!context.mounted) return;
    showAppToast(context, message);
  }

  static Future<String?> _getPreferredMapApp() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_prefKey);
  }

  static Future<String?> getPreferredMapId() async {
    return _getPreferredMapApp();
  }

  static String displayNameForId(BuildContext context, String id) {
    final l10n = context.l10n;
    switch (id) {
      case 'amap':
        return l10n.tr('label_map_amap');
      case 'baidu':
        return l10n.tr('label_map_baidu');
      case 'tencent':
        return l10n.tr('label_map_tencent');
      case 'google':
        return l10n.tr('label_map_google');
      case 'apple':
        return l10n.tr('label_map_apple');
      case 'system':
        return l10n.tr('label_map_system');
      default:
        return l10n.tr('label_map_unset');
    }
  }

  static Future<void> _setPreferredMapApp(String id) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefKey, id);
  }

  static Future<void> _clearPreferredMapApp() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefKey);
  }

  static List<MapAppOption> _buildCandidates({
    required BuildContext context,
    required double lat,
    required double lng,
    required String label,
  }) {
    final encodedLabel = Uri.encodeComponent(label);
    final isAndroid = defaultTargetPlatform == TargetPlatform.android;
    final isIOS = defaultTargetPlatform == TargetPlatform.iOS;
    return <MapAppOption>[
      if (isAndroid)
        MapAppOption(
          id: 'amap',
          name: displayNameForId(context, 'amap'),
          uri: Uri.parse(
            'amapuri://route/plan/?dlat=$lat&dlon=$lng&dname=$encodedLabel&dev=0&t=2',
          ),
        ),
      if (isIOS)
        MapAppOption(
          id: 'amap',
          name: displayNameForId(context, 'amap'),
          uri: Uri.parse(
            'iosamap://path?sourceApplication=lotshare&dlat=$lat&dlon=$lng&dname=$encodedLabel&dev=0&t=2',
          ),
        ),
      MapAppOption(
        id: 'baidu',
        name: displayNameForId(context, 'baidu'),
        uri: Uri(
          scheme: 'baidumap',
          host: 'map',
          path: '/direction',
          queryParameters: {
            'destination': 'latlng:$lat,$lng|name:$encodedLabel',
            'mode': 'walking',
            'coord_type': 'gcj02',
            'src': 'lotshare',
          },
        ),
      ),
      MapAppOption(
        id: 'tencent',
        name: displayNameForId(context, 'tencent'),
        uri: Uri(
          scheme: 'qqmap',
          host: 'map',
          path: '/routeplan',
          queryParameters: {
            'type': 'walk',
            'tocoord': '$lat,$lng',
            'to': encodedLabel,
            'referer': 'lotshare',
          },
        ),
      ),
      if (isAndroid)
        MapAppOption(
          id: 'google',
          name: displayNameForId(context, 'google'),
          uri: Uri.parse('google.navigation:q=$lat,$lng&mode=w'),
        ),
      if (isIOS)
        MapAppOption(
          id: 'google',
          name: displayNameForId(context, 'google'),
          uri: Uri.parse(
            'comgooglemaps://?daddr=$lat,$lng&directionsmode=walking',
          ),
        ),
      if (isIOS)
        MapAppOption(
          id: 'apple',
          name: displayNameForId(context, 'apple'),
          uri: Uri.parse('http://maps.apple.com/?daddr=$lat,$lng&dirflg=w'),
        ),
      if (isAndroid)
        MapAppOption(
          id: 'system',
          name: displayNameForId(context, 'system'),
          uri: Uri.parse('geo:$lat,$lng?q=$lat,$lng($encodedLabel)'),
        ),
    ];
  }
}
