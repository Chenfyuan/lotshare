import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:amap_map/amap_map.dart';
import 'package:x_amap_base/x_amap_base.dart';
import 'package:fl_amap/fl_amap.dart' as fl;
import 'package:permission_handler/permission_handler.dart';
import 'package:url_launcher/url_launcher.dart';
import 'review_page.dart';
import '../models/models.dart';
import '../services/services.dart';
import '../widgets/skeleton.dart';

class ExplorePage extends StatefulWidget {
  const ExplorePage({super.key});

  @override
  State<ExplorePage> createState() => _ExplorePageState();
}

class _ExplorePageState extends State<ExplorePage> {
  static const double _searchBarRadius = 28;
  static const double _sheetInitialSize = 0.28;
  String _selectedFilter = '免费';
  AMapController? _mapController;
  final fl.FlAMapLocation _locationPlugin = fl.FlAMapLocation();
  bool _locationInitialized = false;
  final LocationService _locationService = LocationService();
  List<Location> _locations = [];
  bool _isLoading = true;
  String? _errorMessage;
  Location? _selectedLocation;
  LatLng? _userLocation;
  bool _isLocating = false;
  LatLng? _lastKnownLocation;
  DateTime? _lastLocationAt;
  final ValueNotifier<double> _sheetExtent =
      ValueNotifier<double>(_sheetInitialSize);

  // 默认位置（上海）
  static const double defaultLatitude = 31.230416;
  static const double defaultLongitude = 121.473701;
  static const double defaultZoom = 15.0;

  bool get _isLocationPlatformSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  void initState() {
    super.initState();
    _loadLocations();
    _bootstrapLocation();
  }

  @override
  void dispose() {
    _locationPlugin.dispose();
    _sheetExtent.dispose();
    super.dispose();
  }

  Future<void> _loadLocations() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final response = await _locationService.getNearbyLocations(
      latitude: defaultLatitude,
      longitude: defaultLongitude,
      radius: 5.0,
    );

    if (!mounted) return;
    setState(() {
      _isLoading = false;
      if (response.success) {
        _locations = response.data ?? [];
        _selectedLocation = _locations.isNotEmpty ? _locations.first : null;
      } else {
        _errorMessage = response.message ?? '加载失败';
      }
    });
  }

  Future<void> _bootstrapLocation() async {
    _requestCurrentLocation(showErrors: false);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final filteredLocations = _applyFilter(_locations);
    return Scaffold(
      backgroundColor: colorScheme.surface,
      body: Stack(
        children: [
          _buildMapView(),
          _buildTopBar(),
          _buildFilterChips(),
          _buildMyLocationButton(),
          _buildBottomSheet(filteredLocations),
          _buildAmapAttribution(),
        ],
      ),
    );
  }

  Widget _buildMapView() {
    final screenHeight = MediaQuery.of(context).size.height;
    final logoBottomMargin =
        (screenHeight * _sheetInitialSize + 12).clamp(80.0, 260.0).round();
    final filteredLocations = _applyFilter(_locations);
    final markers = <Marker>{
      ...filteredLocations.map((location) {
        final isSelected = _selectedLocation?.id == location.id;
        return Marker(
          position: LatLng(location.latitude, location.longitude),
          alpha: isSelected ? 1.0 : 0.85,
          zIndex: isSelected ? 3 : 1,
          icon: BitmapDescriptor.defaultMarker,
          onTap: (String _) {
            setState(() {
              _selectedLocation = location;
            });
            _moveToLocation(location);
          },
        );
      }),
    };

    return AMapWidget(
      onMapCreated: (controller) {
        _mapController = controller;
        if (_lastKnownLocation != null) {
          _moveCameraTo(_lastKnownLocation!, animate: false);
        }
      },
      logoPosition: LogoPosition.BOTTOM_LEFT,
      logoLeftMargin: 12,
      logoBottomMargin: logoBottomMargin,
      initialCameraPosition: const CameraPosition(
        target: LatLng(defaultLatitude, defaultLongitude),
        zoom: defaultZoom,
      ),
      markers: markers,
    );
  }

  Widget _buildTopBar() {
    final colorScheme = Theme.of(context).colorScheme;
    return Positioned(
      top: MediaQuery.of(context).padding.top + 8,
      left: 16,
      right: 16,
      child: SearchAnchor(
        viewHintText: '搜索附近的洗手间',
        viewLeading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            Navigator.maybePop(context);
          },
        ),
        builder: (context, controller) {
          return SearchBar(
            controller: controller,
            hintText: '搜索附近的洗手间',
            leading: Icon(Icons.search, color: colorScheme.onSurface),
            trailing: [
              IconButton(
                icon: Icon(Icons.mic, color: colorScheme.onSurfaceVariant),
                onPressed: () {},
              ),
            ],
            backgroundColor:
                MaterialStatePropertyAll(colorScheme.surfaceContainerHighest),
            elevation: const MaterialStatePropertyAll(0),
            shape: MaterialStatePropertyAll(
              RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(_searchBarRadius),
              ),
            ),
            onTap: () {
              controller.openView();
            },
            onChanged: (_) {
              controller.openView();
            },
          );
        },
        suggestionsBuilder: (context, controller) {
          final suggestions = [
            '免费',
            '有纸巾',
            '无障碍',
            '24小时',
            '最近的洗手间',
          ];
          return suggestions.map((item) {
            return ListTile(
              leading: const Icon(Icons.history),
              title: Text(item),
              onTap: () {
                controller.closeView(item);
                setState(() {
                  _selectedFilter = item;
                });
              },
            );
          }).toList();
        },
      ),
    );
  }

  Widget _buildFilterChips() {
    return Positioned(
      top: MediaQuery.of(context).padding.top + 80,
      left: 16,
      right: 16,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _buildFilterChip('免费', _selectedFilter == '免费'),
            const SizedBox(width: 8),
            _buildFilterChip('有纸巾', _selectedFilter == '有纸巾'),
            const SizedBox(width: 8),
            _buildFilterChip('无障碍', _selectedFilter == '无障碍'),
            const SizedBox(width: 8),
            _buildFilterChip('24小时', _selectedFilter == '24小时'),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label, bool isSelected) {
    final colorScheme = Theme.of(context).colorScheme;
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        setState(() {
          _selectedFilter = label;
          final filtered = _applyFilter(_locations);
          _selectedLocation = filtered.isNotEmpty ? filtered.first : null;
        });
      },
      showCheckmark: false,
      selectedColor: colorScheme.secondaryContainer,
      backgroundColor: colorScheme.surface,
      labelStyle: TextStyle(
        color: isSelected
            ? colorScheme.onSecondaryContainer
            : colorScheme.onSurfaceVariant,
        fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
      ),
      side: BorderSide(
        color: isSelected ? colorScheme.secondary : colorScheme.outline,
      ),
    );
  }

  Widget _buildMyLocationButton() {
    final colorScheme = Theme.of(context).colorScheme;
    return Positioned(
      bottom: 380,
      right: 16,
      child: FloatingActionButton.small(
        heroTag: 'map_location',
        backgroundColor: colorScheme.surfaceContainerHighest,
        foregroundColor: colorScheme.primary,
        elevation: 1,
        onPressed: _isLocating ? null : _moveToUserLocation,
        child: _isLocating
            ? SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: colorScheme.primary,
                ),
              )
            : const Icon(Icons.my_location),
      ),
    );
  }

  Widget _buildBottomSheet(List<Location> filteredLocations) {
    final colorScheme = Theme.of(context).colorScheme;
    final selected = _selectedLocation;
    return Positioned.fill(
      child: NotificationListener<DraggableScrollableNotification>(
        onNotification: (notification) {
          final nextExtent = notification.extent;
          if (_sheetExtent.value != nextExtent) {
            _sheetExtent.value = nextExtent;
          }
          return false;
        },
        child: DraggableScrollableSheet(
        initialChildSize: _sheetInitialSize,
        minChildSize: 0.18,
        maxChildSize: 0.7,
        builder: (context, scrollController) {
          return ClipRRect(
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(_searchBarRadius),
              ),
              child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: colorScheme.surface.withOpacity(0.6),
                      border: Border(
                        top: BorderSide(
                            color:
                                colorScheme.outlineVariant.withOpacity(0.45)),
                      ),
                    ),
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.only(bottom: 24),
                  children: [
                        const SizedBox(height: 10),
                        Center(
                          child: Container(
                            width: 44,
                            height: 5,
                            decoration: BoxDecoration(
                              color:
                                  colorScheme.onSurfaceVariant.withOpacity(0.4),
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: Row(
                            children: [
                              Icon(
                                Icons.place_outlined,
                                size: 16,
                                color: colorScheme.primary,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                '附近洗手间',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: colorScheme.onSurfaceVariant,
                                  letterSpacing: 0.2,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (_isLoading)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: const [
                                SkeletonLine(width: 160, height: 16),
                                SizedBox(height: 8),
                                SkeletonLine(width: 120),
                                SizedBox(height: 16),
                                SkeletonLine(width: 200),
                                SizedBox(height: 12),
                                Row(
                                  children: [
                                    Expanded(
                                        child: SkeletonBox(
                                            height: 44, borderRadius: 12)),
                                    SizedBox(width: 12),
                                    Expanded(
                                        child: SkeletonBox(
                                            height: 44, borderRadius: 12)),
                                  ],
                                ),
                              ],
                            ),
                          )
                        else if (_errorMessage != null)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: Column(
                              children: [
                                Text(_errorMessage!,
                                    style: TextStyle(color: colorScheme.error)),
                                const SizedBox(height: 12),
                                FilledButton(
                                  onPressed: _loadLocations,
                                  child: const Text('重试'),
                                ),
                              ],
                            ),
                          )
                        else if (selected == null)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 32),
                            child: Center(child: Text('暂无可用洗手间')),
                          )
                        else
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 80,
                                  height: 80,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(12),
                                    gradient: LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [
                                        colorScheme.primaryContainer,
                                        colorScheme.primary,
                                      ],
                                    ),
                                  ),
                                  child: Center(
                                    child: Icon(
                                      Icons.wc,
                                      size: 40,
                                      color: colorScheme.onPrimaryContainer
                                          .withOpacity(0.8),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Expanded(
                                            child: Text(
                                              selected.name,
                                              style: const TextStyle(
                                                fontSize: 18,
                                                fontWeight: FontWeight.bold,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Row(
                                            children: [
                                              Icon(Icons.star,
                                                  size: 18,
                                                  color: colorScheme.tertiary),
                                              const SizedBox(width: 4),
                                              Text(
                                                selected.rating
                                                    .toStringAsFixed(1),
                                                style: const TextStyle(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${selected.openingHours ?? '公共'} · ${selected.distance ?? ''}',
                                        style: TextStyle(
                                          fontSize: 14,
                                          color: colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      if (selected.status != null)
                                        Row(
                                          children: [
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 8,
                                                      vertical: 4),
                                              decoration: BoxDecoration(
                                                color: colorScheme
                                                    .secondaryContainer,
                                                borderRadius:
                                                    BorderRadius.circular(4),
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Icon(
                                                    Icons.circle,
                                                    size: 8,
                                                    color: colorScheme
                                                        .onSecondaryContainer,
                                                  ),
                                                  const SizedBox(width: 4),
                                                  Text(
                                                    selected.status!,
                                                    style: TextStyle(
                                                      fontSize: 12,
                                                      color: colorScheme
                                                          .onSecondaryContainer,
                                                      fontWeight:
                                                          FontWeight.w500,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        const SizedBox(height: 20),
                        if (selected != null)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: Row(
                              children: [
                                Expanded(
                                  flex: 2,
                                  child: ElevatedButton.icon(
                                    onPressed: selected == null
                                        ? null
                                        : () => _openSystemNavigation(selected),
                                    icon:
                                        const Icon(Icons.navigation, size: 20),
                                    label: const Text('开始导航'),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: colorScheme.primary,
                                      foregroundColor: colorScheme.onPrimary,
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 16),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      elevation: 0,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: () {},
                                    icon: Icon(
                                      Icons.bookmark_border,
                                      color: colorScheme.onSurface,
                                      size: 18,
                                    ),
                                    style: OutlinedButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 16),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      side: BorderSide(
                                          color: colorScheme.outline),
                                    ),
                                    label: Text(
                                      '收藏',
                                      style: TextStyle(
                                          color: colorScheme.onSurface),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: FilledButton.tonalIcon(
                                    onPressed: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) => ReviewPage(
                                            placeName: selected.name,
                                            locationId: selected.id,
                                          ),
                                        ),
                                      );
                                    },
                                    icon: const Icon(
                                      Icons.rate_review_outlined,
                                      size: 18,
                                    ),
                                    style: FilledButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 16),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    label: const Text('评价'),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        const SizedBox(height: 24),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: Text(
                            '附近推荐',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: colorScheme.onSurface,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        ...filteredLocations.map((location) {
                          return ListTile(
                            leading: CircleAvatar(
                              backgroundColor: colorScheme.primaryContainer,
                              child: Icon(Icons.wc,
                                  color: colorScheme.onPrimaryContainer),
                            ),
                            title: Text(location.name),
                            subtitle: Text(location.address),
                            trailing: Text(
                              location.distance ?? '',
                              style: TextStyle(
                                  color: colorScheme.onSurfaceVariant),
                            ),
                            onTap: () {
                              setState(() {
                                _selectedLocation = location;
                              });
                              _moveToLocation(location);
                            },
                          );
                        }),
                        const SizedBox(height: 24),
                      ],
                    ),
                  )));
        },
      ),
    ),
    );
  }

  Widget _buildAmapAttribution() {
    final colorScheme = Theme.of(context).colorScheme;
    final screenHeight = MediaQuery.of(context).size.height;
    return ValueListenableBuilder<double>(
      valueListenable: _sheetExtent,
      builder: (context, extent, _) {
        final bottom =
            (screenHeight * extent + 8).clamp(12.0, screenHeight - 60.0);
        return Positioned(
          left: 12,
          bottom: bottom,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: colorScheme.surface.withOpacity(0.82),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: colorScheme.outlineVariant.withOpacity(0.6),
                ),
              ),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Text(
                  '高德地图',
                  style: TextStyle(
                    fontSize: 11,
                    color: colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.2,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  List<Location> _applyFilter(List<Location> locations) {
    switch (_selectedFilter) {
      case '免费':
        return locations
            .where((item) => item.facilities.contains('免费'))
            .toList();
      case '有纸巾':
        return locations
            .where((item) => item.facilities.contains('有纸巾'))
            .toList();
      case '无障碍':
        return locations
            .where((item) => item.facilities.contains('无障碍'))
            .toList();
      case '24小时':
        return locations
            .where((item) => (item.openingHours ?? '').contains('24'))
            .toList();
      default:
        return locations;
    }
  }

  void _moveToLocation(Location location) {
    _moveCameraTo(
      LatLng(location.latitude, location.longitude),
      zoom: 16,
    );
  }

  Future<void> _moveToUserLocation() async {
    if (_userLocation != null) {
      _moveCameraTo(_userLocation!, zoom: 16);
      return;
    }
    await _requestCurrentLocation(showErrors: true);
  }

  void _showToast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _openSystemNavigation(Location location) async {
    final lat = location.latitude;
    final lng = location.longitude;
    final label = Uri.encodeComponent(location.name);

    final uriCandidates = <Uri>[
      Uri.parse('geo:$lat,$lng?q=$lat,$lng($label)'),
      Uri.parse('http://maps.apple.com/?daddr=$lat,$lng&dirflg=d'),
      Uri.parse(
        'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng',
      ),
    ];

    for (final uri in uriCandidates) {
      if (await canLaunchUrl(uri)) {
        final launched = await launchUrl(
          uri,
          mode: LaunchMode.externalApplication,
        );
        if (launched) return;
      }
    }

    _showToast('无法打开系统地图');
  }

  Future<void> _requestCurrentLocation({required bool showErrors}) async {
    if (_isLocating) return;
    setState(() {
      _isLocating = true;
    });

    try {
      if (_userLocation != null && _isLocationFresh()) {
        _moveCameraTo(_userLocation!, zoom: 16);
        return;
      }

      final target = await _fetchAmapLocation(showErrors: showErrors);
      if (target == null) return;

      setState(() {
        _userLocation = target;
        _lastKnownLocation = target;
        _lastLocationAt = DateTime.now();
      });
      _moveCameraTo(target, zoom: 16);
    } catch (_) {
      if (showErrors) _showToast('定位失败，请稍后重试');
    } finally {
      if (mounted) {
        setState(() {
          _isLocating = false;
        });
      }
    }
  }

  Future<bool> _ensureLocationPermission({required bool showErrors}) async {
    final serviceStatus = await Permission.location.serviceStatus;
    if (!serviceStatus.isEnabled) {
      if (showErrors) _showToast('定位服务未开启');
      return false;
    }

    var status = await Permission.location.status;
    if (status.isDenied || status.isRestricted) {
      status = await Permission.location.request();
    }
    if (status.isPermanentlyDenied) {
      if (showErrors) _showToast('定位权限被永久拒绝，请在系统设置中开启');
      return false;
    }
    if (!status.isGranted) {
      if (showErrors) _showToast('定位权限被拒绝');
      return false;
    }
    return true;
  }

  Future<bool> _ensureLocationReady({required bool showErrors}) async {
    if (!_isLocationPlatformSupported) {
      if (showErrors) _showToast('当前平台不支持定位');
      return false;
    }
    final allowed = await _ensureLocationPermission(showErrors: showErrors);
    if (!allowed) return false;
    if (_locationInitialized) return true;
    final ok = await _locationPlugin.initialize();
    if (!ok && showErrors) {
      _showToast('定位初始化失败');
    }
    _locationInitialized = ok;
    return ok;
  }

  Future<LatLng?> _fetchAmapLocation({required bool showErrors}) async {
    final ready = await _ensureLocationReady(showErrors: showErrors);
    if (!ready) return null;

    final loc = await _locationPlugin.getLocation();
    if (loc == null) {
      if (showErrors) _showToast('定位失败，请稍后重试');
      return null;
    }
    final data = loc.toMapForPlatform();
    final dynamic errorCode =
        data['errorCode'] ?? data['error_code'] ?? data['code'];
    final dynamic errorInfo =
        data['errorInfo'] ?? data['error_info'] ?? data['info'];
    if (errorCode is int && errorCode != 0) {
      if (showErrors) {
        final info = errorInfo is String ? errorInfo : null;
        _showToast(
          info != null && info.isNotEmpty ? info : '定位失败，请稍后重试',
        );
      }
      return null;
    }

    final dynamic latValue = data['latitude'] ?? data['lat'];
    final dynamic lngValue = data['longitude'] ?? data['lng'] ?? data['lon'];
    final double? lat = (latValue is num) ? latValue.toDouble() : null;
    final double? lng = (lngValue is num) ? lngValue.toDouble() : null;
    if (lat == null || lng == null) {
      if (showErrors) _showToast('定位失败，请稍后重试');
      return null;
    }
    return LatLng(lat, lng);
  }

  bool _isLocationFresh() {
    final last = _lastLocationAt;
    if (last == null) return false;
    return DateTime.now().difference(last) < const Duration(seconds: 5);
  }

  void _moveCameraTo(LatLng target, {double? zoom, bool animate = true}) {
    final update = zoom == null
        ? CameraUpdate.newLatLng(target)
        : CameraUpdate.newLatLngZoom(target, zoom);
    _mapController?.moveCamera(update, animated: animate);
  }

}
