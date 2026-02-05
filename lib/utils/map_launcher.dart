import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class MapAppOption {
  const MapAppOption({
    required this.name,
    required this.uri,

  });

  final String name;
  final Uri uri;

}

class MapLauncher {
  const MapLauncher._();

  static Future<void> openNavigation(
    BuildContext context, {
    required double lat,
    required double lng,
    required String label,
  }) async {
    final encodedLabel = Uri.encodeComponent(label);

    if (kIsWeb) {
      final webUrl = Uri.parse(
        'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng',
      );
      if (await canLaunchUrl(webUrl)) {
        await launchUrl(webUrl, mode: LaunchMode.externalApplication);
      } else {
        _showToast(context, '无法打开系统地图');
      }
      return;
    }

    final isAndroid = defaultTargetPlatform == TargetPlatform.android;
    final isIOS = defaultTargetPlatform == TargetPlatform.iOS;

    final candidates = <MapAppOption>[
      if (isAndroid)
        MapAppOption(
          name: '高德地图',
          uri: Uri.parse(
            'amapuri://route/plan/?dlat=$lat&dlon=$lng&dname=$encodedLabel&dev=0&t=0',
          ),

        ),
      if (isIOS)
        MapAppOption(
          name: '高德地图',
          uri: Uri.parse(
            'iosamap://path?sourceApplication=lotshare&dlat=$lat&dlon=$lng&dname=$encodedLabel&dev=0&t=0',
          ),

        ),
      MapAppOption(
        name: '百度地图',
        uri: Uri(
          scheme: 'baidumap',
          host: 'map',
          path: '/direction',
          queryParameters: {
            'destination': 'latlng:$lat,$lng|name:$encodedLabel',
            'mode': 'driving',
            'coord_type': 'gcj02',
            'src': 'lotshare',
          },
        ),

      ),
      MapAppOption(
        name: '腾讯地图',
        uri: Uri(
          scheme: 'qqmap',
          host: 'map',
          path: '/routeplan',
          queryParameters: {
            'type': 'drive',
            'tocoord': '$lat,$lng',
            'to': encodedLabel,
            'referer': 'lotshare',
          },
        ),

      ),
      if (isAndroid)
        MapAppOption(
          name: 'Google Maps',
          uri: Uri.parse('google.navigation:q=$lat,$lng'),

        ),
      if (isIOS)
        MapAppOption(
          name: 'Google Maps',
          uri: Uri.parse(
            'comgooglemaps://?daddr=$lat,$lng&directionsmode=driving',
          ),

        ),
      MapAppOption(
        name: 'Apple 地图',
        uri: Uri.parse('http://maps.apple.com/?daddr=$lat,$lng&dirflg=d'),

      ),
      MapAppOption(
        name: '系统地图',
        uri: Uri.parse('geo:$lat,$lng?q=$lat,$lng($encodedLabel)'),

      ),
      MapAppOption(
        name: '浏览器地图',
        uri: Uri.parse(
          'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng',
        ),

      ),
    ];

    final available = <MapAppOption>[];
    for (final item in candidates) {
      if (await canLaunchUrl(item.uri)) {
        available.add(item);
      }
    }

    if (!context.mounted) return;

    if (available.isEmpty) {
      _showToast(context, '未检测到可用的地图应用');
      return;
    }

    if (available.length == 1) {
      await launchUrl(
        available.first.uri,
        mode: LaunchMode.externalApplication,
      );
      return;
    }

    await _showMapAppPicker(context, available);
  }

  static Future<void> _showMapAppPicker(
    BuildContext context,
    List<MapAppOption> options,
  ) async {
    if (!context.mounted) return;
    await showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (context) {
        final colorScheme = Theme.of(context).colorScheme;
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 6),
              Text(
                '选择地图应用',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              Padding(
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
                            color: colorScheme.outlineVariant.withOpacity(0.6),
                          ),
                        ),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: colorScheme.secondaryContainer,
                            child: Icon(
                              Icons.map_outlined,
                              color: colorScheme.onSecondaryContainer,
                            )
                          ),
                          title: Text(
                            item.name,
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: colorScheme.onSurface,
                            ),
                          ),
                          subtitle: Text(
                            '打开并开始导航',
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
                            await launchUrl(
                              item.uri,
                              mode: LaunchMode.externalApplication,
                            );
                          },
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 6),
            ],
          ),
        );
      },
    );
  }

  static void _showToast(BuildContext context, String message) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }
}
