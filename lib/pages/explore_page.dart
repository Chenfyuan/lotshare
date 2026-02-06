import 'dart:async';
import 'dart:math';
import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:amap_map/amap_map.dart';
import 'package:x_amap_base/x_amap_base.dart';
import 'package:fl_amap/fl_amap.dart' as fl;
import 'package:permission_handler/permission_handler.dart';
import '../main.dart';
import 'review_page.dart';
import '../models/models.dart';
import '../services/services.dart';
import '../widgets/skeleton.dart';
import '../widgets/glass_widgets.dart';
import '../widgets/app_toast.dart';
import '../utils/map_launcher.dart';

class ExplorePage extends StatefulWidget {
  const ExplorePage({super.key});

  @override
  State<ExplorePage> createState() => _ExplorePageState();
}

class _ExplorePageState extends State<ExplorePage> {
  // 视觉参数（搜索栏圆角、底部面板初始高度）
  static const double _searchBarRadius = 28;
  static const double _sheetInitialSize = 0.28;

  // 当前筛选条件
  String _selectedFilter = '免费';

  // 地图与定位相关
  AMapController? _mapController;
  final fl.FlAMapLocation _locationPlugin = fl.FlAMapLocation();
  bool _locationInitialized = false;
  static const List<_SearchPreset> _searchPresets = [
    _SearchPreset('附近厕所', '公共厕所|洗手间'),
    _SearchPreset('母婴室', '母婴室|育婴室|母婴护理室'),
    _SearchPreset('无障碍', '无障碍|残障|无障碍厕所'),
    _SearchPreset('24小时', '24小时|全天'),
    _SearchPreset('有纸巾', '有纸巾|纸巾'),
    _SearchPreset('有热水', '热水|温水'),
    _SearchPreset('免费', '免费'),
  ];
  _SearchPreset? _activePreset;

  // 数据服务与状态
  final LocationService _locationService = LocationService();
  final AmapSearchService _searchService = AmapSearchService();
  List<Location> _locations = [];
  bool _isLoading = true;
  String? _errorMessage;
  Location? _selectedLocation;
  Set<String> _favoriteIds = {};

  // 用户定位状态
  LatLng? _userLocation;
  bool _isLocating = false;
  LatLng? _lastKnownLocation;
  DateTime? _lastLocationAt;
  String? _currentLocationLabel;
  Offset? _lastTapPosition;
  bool _isSearching = false;
  String? _searchError;
  String _searchQuery = '';
  List<Location> _searchResults = [];
  static const _SearchPreset _defaultPreset =
      _SearchPreset('附近厕所', '公共厕所|洗手间');
  Timer? _cameraMoveDebounce;
  bool _ignoreNextCameraMoveEnd = false;
  DateTime? _suppressAutoSearchUntil;
  int _searchToken = 0;
  LatLng? _lastSearchCenter;
  Timer? _initialLocateRetry;

  // 底部面板当前展开比例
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
    _activePreset = _defaultPreset;
    // 初始化：加载列表数据 + 尝试定位
    _loadLocations();
    _loadFavoriteIds();
    _bootstrapLocation();
  }

  @override
  void dispose() {
    // 释放资源
    _locationPlugin.dispose();
    _sheetExtent.dispose();
    _cameraMoveDebounce?.cancel();
    _initialLocateRetry?.cancel();
    super.dispose();
  }

  Future<void> _loadLocations() async {
    // 拉取附近洗手间数据（当前使用默认坐标）
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    // final response = await _locationService.getNearbyLocations(
    //   latitude: defaultLatitude,
    //   longitude: defaultLongitude,
    //   radius: 5.0,
    // );

    // if (!mounted) return;
    // setState(() {
    //   _isLoading = false;
    //   if (response.success) {
    //     _locations = response.data ?? [];
    //     _selectedLocation = _locations.isNotEmpty ? _locations.first : null;
    //   } else {
    //     _errorMessage = response.message ?? '加载失败';
    //   }
    // });
  }

  Future<void> _loadFavoriteIds() async {
    final response = await _locationService.getFavorites();
    if (!mounted) return;
    if (response.success) {
      setState(() {
        _favoriteIds = (response.data ?? []).map((e) => e.id).toSet();
      });
    }
  }

  Future<void> _bootstrapLocation() async {
    // 启动时尝试获取定位并移动相机
    final target = await _requestCurrentLocation(showErrors: true);
    await _runPresetSearch(
      _defaultPreset,
      center: target ?? LatLng(defaultLatitude, defaultLongitude),
    );
    if (target == null) {
      _scheduleInitialLocateRetry();
    }
  }

  void _scheduleInitialLocateRetry() {
    if (_initialLocateRetry != null) return;
    _initialLocateRetry = Timer(const Duration(seconds: 2), () async {
      _initialLocateRetry = null;
      final target = await _requestCurrentLocation(showErrors: false);
      if (target == null || !mounted) return;
      await _runPresetSearch(_activePreset ?? _defaultPreset, center: target);
    });
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final baseLocations = _searchQuery.isNotEmpty ? _searchResults : _locations;
    final filteredLocations =
        _searchQuery.isNotEmpty ? baseLocations : _applyFilter(baseLocations);
    return Scaffold(
      backgroundColor: colorScheme.surface,
      // 页面结构：地图 + 顶部搜索 + 标签 + 定位按钮 + 底部面板
      body: LayoutBuilder(
        builder: (context, constraints) {
          final bodyHeight = constraints.maxHeight;
          return Stack(
            children: [
              _buildMapView(),
              _buildTopBar(),
              _buildMyLocationButton(bodyHeight),
              _buildBottomSheet(filteredLocations),
              _buildAmapAttribution(bodyHeight),
            ],
          );
        },
      ),
    );
  }

  Widget _buildMapView() {
    // 地图主体 + 标记渲染
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final screenHeight = MediaQuery.of(context).size.height;
    final logoBottomMargin =
        (screenHeight * _sheetInitialSize + 12).clamp(80.0, 260.0).round();
    final baseLocations = _searchQuery.isNotEmpty ? _searchResults : _locations;
    final filteredLocations =
        _searchQuery.isNotEmpty ? baseLocations : _applyFilter(baseLocations);
    // 根据列表生成 Marker
    final markers = <Marker>{
      ...filteredLocations.map((location) {
        final isSelected = _selectedLocation?.id == location.id;
        return Marker(
          position: LatLng(location.latitude, location.longitude),
          alpha: isSelected ? 1.0 : 0.85,
          zIndex: isSelected ? 3 : 1,
          icon: BitmapDescriptor.defaultMarker,
          onTap: (String _) => _handleMarkerTap(location),
        );
      }),
    };

    return AMapWidget(
      onMapCreated: (controller) {
        _mapController = controller;
        if (_lastKnownLocation != null) {
          _moveCameraTo(
            _lastKnownLocation!,
            animate: false,
            suppressAutoSearch: true,
          );
        }
      },
      onCameraMoveEnd: _handleCameraMoveEnd,
      logoPosition: LogoPosition.BOTTOM_LEFT,
      logoLeftMargin: 12,
      logoBottomMargin: logoBottomMargin,
      mapType: isDark ? MapType.night : MapType.normal,
      initialCameraPosition: const CameraPosition(
        target: LatLng(defaultLatitude, defaultLongitude),
        zoom: defaultZoom,
      ),
      markers: markers,
    );
  }

  Widget _buildTopBar() {
    // 顶部工具条（预设 + 过滤 + 状态）
    final colorScheme = Theme.of(context).colorScheme;
    return Positioned(
      top: MediaQuery.of(context).padding.top + 8,

      right: 20,
      child: Material(
        color: Colors.transparent,
        child: Row(
          children: [
            _buildPresetMenu(),
          ],
        ),
      ),
    );
  }

  Future<void> _runPresetSearch(
    _SearchPreset preset, {
    LatLng? center,
    bool autoFit = true,
  }) async {
    final fallbackCenter =
        center ?? _userLocation ?? LatLng(defaultLatitude, defaultLongitude);
    final token = ++_searchToken;
    setState(() {
      _activePreset = preset;
      _searchQuery = preset.keywords;
      _searchError = null;
      _isSearching = true;
    });
    _suppressAutoSearchUntil =
        DateTime.now().add(const Duration(milliseconds: 900));

    var response = await _searchService.searchPlaces(
      keywords: preset.keywords,
      latitude: fallbackCenter.latitude,
      longitude: fallbackCenter.longitude,
    );
    if (response.success &&
        (response.data == null || response.data!.isEmpty) &&
        preset.keywords.contains('|')) {
      final fallback = preset.keywords.split('|').first.trim();
      if (fallback.isNotEmpty) {
        response = await _searchService.searchPlaces(
          keywords: fallback,
          latitude: fallbackCenter.latitude,
          longitude: fallbackCenter.longitude,
        );
      }
    }
    if (!mounted || token != _searchToken) return;
    setState(() {
      _isSearching = false;
      if (response.success) {
        _searchResults = _sortLocationsByDistance(
          response.data ?? [],
          fallbackCenter,
        );
        _selectedLocation =
            _searchResults.isNotEmpty ? _searchResults.first : null;
        if (autoFit) {
          _fitSearchResults();
        }
      } else {
        _searchError = response.message ?? '搜索失败';
        _searchResults = [];
      }
    });
  }

  Future<void> _searchNearbyToilets(
    LatLng center, {
    bool autoFit = true,
  }) async {
    await _runPresetSearch(
      _activePreset ?? _defaultPreset,
      center: center,
      autoFit: autoFit,
    );
  }

  void _fitSearchResults() {
    if (_searchResults.isEmpty || _mapController == null) return;
    if (_searchResults.length == 1) {
      final item = _searchResults.first;
      _suppressAutoSearchUntil =
          DateTime.now().add(const Duration(milliseconds: 900));
      _moveCameraTo(
        LatLng(item.latitude, item.longitude),
        zoom: 16,
        suppressAutoSearch: true,
      );
      return;
    }
    double minLat = _searchResults.first.latitude;
    double maxLat = _searchResults.first.latitude;
    double minLng = _searchResults.first.longitude;
    double maxLng = _searchResults.first.longitude;
    for (final item in _searchResults.skip(1)) {
      minLat = minLat < item.latitude ? minLat : item.latitude;
      maxLat = maxLat > item.latitude ? maxLat : item.latitude;
      minLng = minLng < item.longitude ? minLng : item.longitude;
      maxLng = maxLng > item.longitude ? maxLng : item.longitude;
    }
    final bounds = LatLngBounds(
      southwest: LatLng(minLat, minLng),
      northeast: LatLng(maxLat, maxLng),
    );
    final update = CameraUpdate.newLatLngBounds(bounds, 80);
    _ignoreNextCameraMoveEnd = true;
    _suppressAutoSearchUntil =
        DateTime.now().add(const Duration(milliseconds: 900));
    _mapController?.moveCamera(update, animated: true);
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

  Widget _buildPresetChip(_SearchPreset preset) {
    final colorScheme = Theme.of(context).colorScheme;
    final isSelected = _activePreset?.label == preset.label;
    return ChoiceChip(
      label: Text(preset.label),
      selected: isSelected,
      onSelected: (_) => _runPresetSearch(preset),
      showCheckmark: false,
      selectedColor: colorScheme.primaryContainer,
      backgroundColor: colorScheme.surface,
      labelStyle: TextStyle(
        color: isSelected
            ? colorScheme.onPrimaryContainer
            : colorScheme.onSurfaceVariant,
        fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
      ),
      side: BorderSide(
        color: isSelected ? colorScheme.primary : colorScheme.outline,
      ),
    );
  }

  Widget _buildPresetMenu() {
    final colorScheme = Theme.of(context).colorScheme;
    final selectedLabel = _activePreset?.label ?? '类型';
    final shortLabel = selectedLabel.length > 4
        ? '${selectedLabel.substring(0, 4)}…'
        : selectedLabel;
    final useGlass = AppThemeScope.of(context).useGlassEffect;
    final menuRadius = BorderRadius.circular(18);
    return Align(
      alignment: Alignment.centerLeft,
      child: MenuAnchor(
        style: MenuStyle(
          backgroundColor: WidgetStateProperty.all(
            useGlass ? Colors.transparent : colorScheme.surface,
          ),
          surfaceTintColor:
              WidgetStateProperty.all(Colors.transparent),
          elevation: WidgetStateProperty.all(useGlass ? 0 : 3),
          shape: WidgetStateProperty.all(
            RoundedRectangleBorder(borderRadius: menuRadius),
          ),
          padding: WidgetStateProperty.all(
            const EdgeInsets.symmetric(vertical: 6),
          ),
        ),
        builder: (context, controller, child) {
          return FilledButton.tonalIcon(
            onPressed: () {
              controller.isOpen ? controller.close() : controller.open();
            },
            icon: const Icon(Icons.tune),
            label: Text(shortLabel),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: menuRadius,
              ),
            ),
          );
        },
        menuChildren: [
          _MenuRevealGroup(
            child: useGlass
                ? GlassSurface(
                    blur: 28,
                    opacity: 0.72,
                    borderRadius: menuRadius,
                    border: Border.all(
                      color: colorScheme.outlineVariant.withOpacity(0.6),
                    ),
                    child: _buildPresetMenuItems(colorScheme),
                  )
                : _buildPresetMenuItems(colorScheme),
          ),
        ],
      ),
    );
  }

  Widget _buildPresetMenuItems(ColorScheme colorScheme) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: _searchPresets.asMap().entries.map((entry) {
        final index = entry.key;
        final preset = entry.value;
        final isSelected = preset.label == _activePreset?.label;
        return _MenuReveal(
          delay: Duration(milliseconds: 24 * index),
          child: MenuItemButton(
            leadingIcon: Icon(
              isSelected ? Icons.check_circle : Icons.circle_outlined,
              color: isSelected
                  ? colorScheme.primary
                  : colorScheme.onSurfaceVariant,
            ),
            onPressed: () => _runPresetSearch(preset),
            child: Text(preset.label),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildMyLocationButton(double bodyHeight) {
    // 定位按钮：随上滑面板移动，保持固定间距
    final colorScheme = Theme.of(context).colorScheme;
    return ValueListenableBuilder<double>(
      valueListenable: _sheetExtent,
      builder: (context, extent, _) {
        final bottom =
            (bodyHeight * extent + 10).clamp(12.0, bodyHeight - 120.0);
        return Positioned(
          bottom: bottom,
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
      },
    );
  }

  Widget _buildBottomSheet(List<Location> filteredLocations) {
    // 底部上滑面板：详情 + 操作 + 推荐列表
    final colorScheme = Theme.of(context).colorScheme;
    final selected = _selectedLocation;
    final isSearchMode = _searchQuery.isNotEmpty;
    final isLoading = isSearchMode ? _isSearching : _isLoading;
    final errorMessage = isSearchMode ? _searchError : _errorMessage;
    final emptyText = isSearchMode ? '暂无搜索结果' : '暂无可用洗手间';
    final useGlass = AppThemeScope.of(context).useGlassEffect;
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
            // 面板样式（磨砂 / 普通）
            final sheetDecoration = BoxDecoration(
              color: useGlass
                  ? colorScheme.surface.withOpacity(0.6)
                  : colorScheme.surface,
              border: Border(
                top: BorderSide(
                  color: colorScheme.outlineVariant.withOpacity(0.45),
                ),
              ),
            );

            final content = DecoratedBox(
              decoration: sheetDecoration,
              child: ListView(
                controller: scrollController,
                padding: const EdgeInsets.only(bottom: 24),
                children: [
                  const SizedBox(height: 10),
                  Center(
                    child: Container(
                      width: 44,
                      height: 10,
                      decoration: BoxDecoration(
                        color: colorScheme.onSurfaceVariant.withOpacity(0.4),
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
                        Expanded(
                          child: Text(
                            isSearchMode ? _nearestTitleText() : '附近洗手间',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: colorScheme.onSurfaceVariant,
                              letterSpacing: 0.2,
                            ),
                            softWrap: true,
                          ),
                        ),
                      ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildSheetDivider(context),
                    if (isLoading)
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
                    else if (errorMessage != null)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Column(
                          children: [
                            Text(errorMessage!,
                                style: TextStyle(color: colorScheme.error)),
                            const SizedBox(height: 12),
                            FilledButton(
                              onPressed: isSearchMode
                                  ? () => _runPresetSearch(
                                        _activePreset ?? _defaultPreset,
                                        center: _userLocation,
                                      )
                                  : _loadLocations,
                              child: const Text('重试'),
                            ),
                          ],
                        ),
                      )
                    else if (selected == null)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 32),
                        child: Center(child: Text(emptyText)),
                      )
                  else
                    _buildSheetCard(
                      context,
                      useGlass,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildLocationThumbnail(selected, 80),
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
                                              Icon(
                                                selected.rating > 0
                                                    ? Icons.star
                                                    : Icons.star_border,
                                                size: 18,
                                                color: colorScheme.tertiary,
                                              ),
                                              const SizedBox(width: 4),
                                              Text(
                                                selected.rating > 0
                                                    ? selected.rating
                                                        .toStringAsFixed(1)
                                                    : '暂无评分',
                                                style: const TextStyle(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          Text(
                                            selected.openingHours ??
                                                '营业时间未知',
                                            style: TextStyle(
                                              fontSize: 14,
                                              color:
                                                  colorScheme.onSurfaceVariant,
                                            ),
                                          ),
                                          if ((selected.distance ?? '')
                                              .isNotEmpty)
                                            Padding(
                                              padding: const EdgeInsets.only(
                                                  left: 8),
                                              child: Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 10,
                                                  vertical: 4,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: colorScheme
                                                      .primaryContainer,
                                                  borderRadius:
                                                      BorderRadius.circular(20),
                                                ),
                                                child: Text(
                                                  selected.distance!,
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w600,
                                                    color: colorScheme
                                                        .onPrimaryContainer,
                                                  ),
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      if (selected.status != null)
                                        Row(
                                          children: [
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 8,
                                                vertical: 4,
                                              ),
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
                          _buildSheetDivider(
                            context,
                            horizontal: 16,
                            vertical: 0,
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 120,
                                  child: ElevatedButton.icon(
                                    onPressed: selected == null
                                        ? null
                                        : () => _openSystemNavigation(selected),
                                    icon:
                                        const Icon(Icons.navigation, size: 18),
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
                                  child: Builder(
                                    builder: (context) {
                                      final isFavorite = selected != null &&
                                          _favoriteIds.contains(selected.id);
                                      return OutlinedButton.icon(
                                        onPressed: () {
                                          if (selected == null) return;
                                          _toggleFavorite(selected);
                                        },
                                        icon: Icon(
                                          isFavorite
                                              ? Icons.favorite
                                              : Icons.bookmark_border,
                                          color: isFavorite
                                              ? colorScheme.error
                                              : colorScheme.onSurface,
                                          size: 18,
                                        ),
                                        style: OutlinedButton.styleFrom(
                                          padding: const EdgeInsets.symmetric(
                                              vertical: 16),
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(12),
                                          ),
                                          side: BorderSide(
                                            color: isFavorite
                                                ? colorScheme.error
                                                    .withOpacity(0.6)
                                                : colorScheme.outline,
                                          ),
                                        ),
                                        label: Text(
                                          isFavorite ? '取消收藏' : '收藏',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: isFavorite
                                                ? colorScheme.error
                                                : colorScheme.onSurface,
                                          ),
                                        ),
                                      );
                                    },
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
                        ],
                      ),
                    ),
                  const SizedBox(height: 24),
                  _buildSheetCard(
                    context,
                    useGlass,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                          child: Text(
                            isSearchMode ? '附近推荐' : '附近推荐',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: colorScheme.onSurface,
                            ),
                          ),
                        ),
                        _buildSheetDivider(
                          context,
                          horizontal: 16,
                          vertical: 0,
                        ),
                        ...filteredLocations.asMap().entries.map((entry) {
                          final location = entry.value;
                          final isLast =
                              entry.key == filteredLocations.length - 1;
                          return Column(
                            children: [
                              InkWell(
                                onTapDown: (details) {
                                  _lastTapPosition = details.globalPosition;
                                },
                                splashColor:
                                    colorScheme.primary.withOpacity(0.12),
                                highlightColor:
                                    colorScheme.primary.withOpacity(0.08),
                                onTap: () {
                                  setState(() {
                                    _selectedLocation = location;
                                  });
                                  _moveToLocation(location);
                                },
                                onLongPress: () {
                                  _showListItemQuickActions(location);
                                },
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 10,
                                  ),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      _buildLocationAvatar(location),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              location.name,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              location.address,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                color: colorScheme
                                                    .onSurfaceVariant,
                                              ),
                                            ),
                                            const SizedBox(height: 6),
                                            Row(
                                              children: [
                                                Icon(
                                                  Icons.schedule,
                                                  size: 14,
                                                  color: colorScheme
                                                      .onSurfaceVariant,
                                                ),
                                                const SizedBox(width: 4),
                                                Expanded(
                                                  child: Text(
                                                    location.openingHours ??
                                                        '营业时间未知',
                                                    style: TextStyle(
                                                      fontSize: 12,
                                                      color: colorScheme
                                                          .onSurfaceVariant,
                                                    ),
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                Icon(
                                                  location.rating > 0
                                                      ? Icons.star
                                                      : Icons.star_border,
                                                  size: 14,
                                                  color: colorScheme.tertiary,
                                                ),
                                                const SizedBox(width: 2),
                                                Text(
                                                  location.rating > 0
                                                      ? location.rating
                                                          .toStringAsFixed(1)
                                                      : '暂无评分',
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    color: colorScheme
                                                        .onSurfaceVariant,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          if ((location.distance ?? '')
                                              .isNotEmpty)
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 10,
                                                vertical: 4,
                                              ),
                                              decoration: BoxDecoration(
                                                color: colorScheme
                                                    .primaryContainer,
                                                borderRadius:
                                                    BorderRadius.circular(20),
                                              ),
                                              child: Text(
                                                location.distance!,
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w600,
                                                  color: colorScheme
                                                      .onPrimaryContainer,
                                                ),
                                              ),
                                            ),
                                          const SizedBox(height: 6),
                                          IconButton(
                                            icon:
                                                const Icon(Icons.navigation),
                                            color: colorScheme.primary,
                                            padding: EdgeInsets.zero,
                                            constraints:
                                                const BoxConstraints(
                                              minWidth: 32,
                                              minHeight: 32,
                                            ),
                                            onPressed: () =>
                                                _openSystemNavigation(
                                                    location),
                                            tooltip: '一键导航',
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              if (!isLast)
                                _buildSheetDivider(
                                  context,
                                  vertical: 0,
                                  horizontal: 72,
                                ),
                            ],
                          );
                        }),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            );

            final sheetChild = useGlass
                ? BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
                    child: content,
                  )
                : content;

            return ClipRRect(
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(_searchBarRadius),
              ),
              child: sheetChild,
            );
          },
        ),
      ),
    );
  }

  Widget _buildAmapAttribution(double bodyHeight) {
    // 高德地图版权标注（避免被面板遮挡）
    final colorScheme = Theme.of(context).colorScheme;
    return ValueListenableBuilder<double>(
      valueListenable: _sheetExtent,
      builder: (context, extent, _) {
        final bottom =
            (bodyHeight * extent + 10).clamp(12.0, bodyHeight - 60.0);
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
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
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

  Widget _buildSheetDivider(
    BuildContext context, {
    double horizontal = 20,
    double vertical = 12,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: horizontal,
        vertical: vertical,
      ),
      child: Divider(
        height: 1,
        thickness: 1,
        color: colorScheme.outlineVariant.withOpacity(0.55),
      ),
    );
  }

  Widget _buildSheetCard(
    BuildContext context,
    bool useGlass, {
    required Widget child,
    EdgeInsetsGeometry padding = const EdgeInsets.symmetric(horizontal: 16),
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final cardColor = useGlass
        ? colorScheme.surface.withOpacity(0.6)
        : colorScheme.surfaceContainerHighest;
    return Padding(
      padding: padding,
      child: Card(
        elevation: 0,
        color: cardColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: colorScheme.outlineVariant.withOpacity(0.6),
          ),
        ),
        child: child,
      ),
    );
  }

  Widget _buildLocationThumbnail(Location location, double size) {
    final colorScheme = Theme.of(context).colorScheme;
    final imageUrl = location.imageUrl;
    if (imageUrl != null && imageUrl.isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.network(
          imageUrl,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) {
            return _buildFallbackThumbnail(colorScheme, size);
          },
          loadingBuilder: (context, child, loadingProgress) {
            if (loadingProgress == null) return child;
            return _buildFallbackThumbnail(colorScheme, size);
          },
        ),
      );
    }
    return _buildFallbackThumbnail(colorScheme, size);
  }

  Widget _buildLocationAvatar(Location location) {
    final colorScheme = Theme.of(context).colorScheme;
    final imageUrl = location.imageUrl;
    if (imageUrl != null && imageUrl.isNotEmpty) {
      return CircleAvatar(
        backgroundImage: NetworkImage(imageUrl),
        backgroundColor: colorScheme.surfaceContainerHighest,
      );
    }
    return CircleAvatar(
      backgroundColor: colorScheme.primaryContainer,
      child: Icon(Icons.wc, color: colorScheme.onPrimaryContainer),
    );
  }

  String _nearestTitleText() {
    if (_currentLocationLabel != null &&
        _currentLocationLabel!.trim().isNotEmpty) {
      return '距离${_shortenLocationLabel(_currentLocationLabel!)}最近的洗手间';
    }
    if (_userLocation != null) {
      return '距离当前位置最近的洗手间';
    }
    return '距离当前位置最近的洗手间（使用默认位置）';
  }

  Widget _buildFallbackThumbnail(ColorScheme colorScheme, double size) {
    return Container(
      width: size,
      height: size,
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
          size: size * 0.5,
          color: colorScheme.onPrimaryContainer.withOpacity(0.8),
        ),
      ),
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
    // 点击列表时移动相机到指定地点
    _moveCameraTo(
      LatLng(location.latitude, location.longitude),
      zoom: 16,
      suppressAutoSearch: true,
    );
  }

  void _handleMarkerTap(Location location) {
    setState(() {
      _selectedLocation = location;
    });
    _moveToLocation(location);
    _showMarkerActionSheet(location);
  }

  Future<void> _showMarkerActionSheet(Location location) async {
    if (!mounted) return;
    final useGlass = AppThemeScope.of(context).useGlassEffect;
    await showModalBottomSheet(
      context: context,
      showDragHandle: !useGlass,
      backgroundColor: useGlass ? Colors.transparent : null,
      useSafeArea: true,
      builder: (context) {
        final colorScheme = Theme.of(context).colorScheme;
        final content = Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (useGlass) ...[
                const SizedBox(height: 10),
                Center(
                  child: Container(
                    width: 44,
                    height: 6,
                    decoration: BoxDecoration(
                      color: colorScheme.onSurfaceVariant.withOpacity(0.4),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              Text(
                location.name,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 6),
              Text(
                location.address,
                style: TextStyle(color: colorScheme.onSurfaceVariant),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  if ((location.distance ?? '').isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        location.distance!,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: colorScheme.onPrimaryContainer,
                        ),
                      ),
                    ),
                  const Spacer(),
                  FilledButton.icon(
                    onPressed: () async {
                      Navigator.of(context).pop();
                      await _openSystemNavigation(location);
                    },
                    icon: const Icon(Icons.navigation),
                    label: const Text('开始导航'),
                  ),
                ],
              ),
            ],
          ),
        );
        if (!useGlass) return content;
        return GlassSurface(
          blur: 28,
          opacity: 0.72,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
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

  Future<void> _showListItemQuickActions(Location location) async {
    if (!mounted) return;
    final overlay =
        Overlay.of(context).context.findRenderObject() as RenderBox;
    final size = overlay.size;
    final origin = _lastTapPosition ??
        Offset(size.width / 2, size.height / 2);
    const barWidth = 220.0;
    const barHeight = 44.0;
    const margin = 12.0;
    double left = origin.dx - barWidth / 2;
    left = left.clamp(margin, size.width - barWidth - margin);
    double top = origin.dy - barHeight - 12;
    if (top < margin) {
      top = origin.dy + 12;
    }

    final useGlass = AppThemeScope.of(context).useGlassEffect;
    await showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'actions',
      barrierColor: Colors.transparent,
      transitionDuration: const Duration(milliseconds: 160),
      pageBuilder: (context, animation, secondaryAnimation) {
        final colorScheme = Theme.of(context).colorScheme;
        return GestureDetector(
          onTap: () => Navigator.of(context).pop(),
          behavior: HitTestBehavior.opaque,
          child: Stack(
            children: [
              Positioned(
                left: left,
                top: top,
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.9, end: 1.0),
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.elasticOut,
                  builder: (context, scale, child) {
                    final safeOpacity = scale.clamp(0.0, 1.0);
                    return Transform.scale(
                      scale: scale,
                      child: Opacity(
                        opacity: safeOpacity,
                        child: child,
                      ),
                    );
                  },
                  child: _buildQuickActionBar(
                    context,
                    location,
                    colorScheme,
                    useGlass,
                    barWidth,
                    barHeight,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildQuickActionBar(
    BuildContext context,
    Location location,
    ColorScheme colorScheme,
    bool useGlass,
    double barWidth,
    double barHeight,
  ) {
    final isFavorite = _favoriteIds.contains(location.id);
    final base = Material(
      color: useGlass ? Colors.transparent : colorScheme.surface,
      elevation: useGlass ? 0 : 6,
      shadowColor: colorScheme.shadow.withOpacity(0.2),
      borderRadius: BorderRadius.circular(18),
      child: SizedBox(
        width: barWidth,
        height: barHeight,
        child: Row(
          children: [
            Expanded(
              child: TextButton.icon(
                onPressed: () {
                  Navigator.of(context).pop();
                  _toggleFavorite(location);
                },
                icon: Icon(
                  isFavorite ? Icons.favorite : Icons.bookmark_border,
                  size: 18,
                  color: isFavorite ? colorScheme.error : null,
                ),
                label: Text(isFavorite ? '取消收藏' : '收藏'),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  shape: const RoundedRectangleBorder(
                    borderRadius: BorderRadius.horizontal(
                      left: Radius.circular(18),
                    ),
                  ),
                ),
              ),
            ),
            Container(
              width: 1,
              color: colorScheme.outlineVariant.withOpacity(0.6),
            ),
            Expanded(
              child: TextButton.icon(
                onPressed: () {
                  Navigator.of(context).pop();
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => ReviewPage(
                        placeName: location.name,
                        locationId: location.id,
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.rate_review_outlined, size: 18),
                label: const Text('评价'),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  shape: const RoundedRectangleBorder(
                    borderRadius: BorderRadius.horizontal(
                      right: Radius.circular(18),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );

    if (!useGlass) return base;
    return GlassSurface(
      blur: 28,
      opacity: 0.72,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(
        color: colorScheme.outlineVariant.withOpacity(0.6),
      ),
      child: base,
    );
  }

  Future<void> _moveToUserLocation() async {
    // 定位按钮：优先用缓存位置
    if (_userLocation != null) {
      _moveCameraTo(_userLocation!, zoom: 16, suppressAutoSearch: true);
      await _searchNearbyToilets(_userLocation!, autoFit: false);
      return;
    }
    final target = await _requestCurrentLocation(showErrors: true);
    if (target != null) {
      await _searchNearbyToilets(target, autoFit: false);
    }
  }

  void _showToast(String message) {
    if (!mounted) return;
    showAppToast(context, message);
  }

  Future<void> _openSystemNavigation(Location location) async {
    await MapLauncher.openNavigation(
      context,
      lat: location.latitude,
      lng: location.longitude,
      label: location.name,
      useGlass: AppThemeScope.of(context).useGlassEffect,
    );
  }

  Future<void> _toggleFavorite(Location location) async {
    final isFavorite = _favoriteIds.contains(location.id);
    final response = isFavorite
        ? await _locationService.removeFavorite(location.id)
        : await _locationService.addFavorite(location);
    if (!mounted) return;
    if (response.success) {
      setState(() {
        if (isFavorite) {
          _favoriteIds.remove(location.id);
        } else {
          _favoriteIds.add(location.id);
        }
      });
    }
    _showToast(response.message ?? (isFavorite ? '已取消收藏' : '已加入收藏'));
  }

  Future<LatLng?> _requestCurrentLocation({required bool showErrors}) async {
    // 发起定位请求并更新地图
    if (_isLocating) return _userLocation;
    setState(() {
      _isLocating = true;
    });

    try {
      if (_userLocation != null && _isLocationFresh()) {
        _moveCameraTo(_userLocation!, zoom: 16);
        return _userLocation;
      }

      final target = await _fetchAmapLocation(showErrors: showErrors);
      if (target == null) return null;

      setState(() {
        _userLocation = target;
        _lastKnownLocation = target;
        _lastLocationAt = DateTime.now();
      });
      _moveCameraTo(target, zoom: 16, suppressAutoSearch: true);
      return target;
    } catch (_) {
      if (showErrors) _showToast('定位失败，请稍后重试');
      return null;
    } finally {
      if (mounted) {
        setState(() {
          _isLocating = false;
        });
      }
    }
  }

  Future<bool> _ensureLocationPermission({required bool showErrors}) async {
    // 权限检查与申请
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
    // 定位插件初始化（仅执行一次）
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
    // 获取高德定位并解析数据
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
    final String? address = data['address'] as String?;
    final String? description = data['description'] as String?;
    final String? poiName = data['poiName'] as String?;
    final String? aoiName = data['aoiName'] as String?;
    final String? street = data['street'] as String?;
    final String? streetNum = data['streetNum'] as String?;
    final String? district = data['district'] as String?;
    final String? city = data['city'] as String?;
    final String? province = data['province'] as String?;
    final double? lat = (latValue is num) ? latValue.toDouble() : null;
    final double? lng = (lngValue is num) ? lngValue.toDouble() : null;
    if (lat == null || lng == null) {
      if (showErrors) _showToast('定位失败，请稍后重试');
      return null;
    }
    if (mounted) {
      setState(() {
        _currentLocationLabel = _buildAddressText(
          address: address,
          description: description,
          poiName: poiName,
          aoiName: aoiName,
          street: street,
          streetNum: streetNum,
          district: district,
          city: city,
          province: province,
          latitude: lat,
          longitude: lng,
        );
      });
    }
    return LatLng(lat, lng);
  }

  bool _isLocationFresh() {
    // 定位缓存是否仍可用
    final last = _lastLocationAt;
    if (last == null) return false;
    return DateTime.now().difference(last) < const Duration(seconds: 5);
  }

  List<Location> _sortLocationsByDistance(
    List<Location> locations,
    LatLng center,
  ) {
    final sorted = [...locations];
    sorted.sort((a, b) {
      final da = _distanceMeters(
        center.latitude,
        center.longitude,
        a.latitude,
        a.longitude,
      );
      final db = _distanceMeters(
        center.latitude,
        center.longitude,
        b.latitude,
        b.longitude,
      );
      return da.compareTo(db);
    });
    return sorted;
  }

  double _distanceMeters(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    const radius = 6371000.0;
    final dLat = _degToRad(lat2 - lat1);
    final dLon = _degToRad(lon2 - lon1);
    final radLat1 = _degToRad(lat1);
    final radLat2 = _degToRad(lat2);
    final a = (sin(dLat / 2) * sin(dLat / 2)) +
        (cos(radLat1) * cos(radLat2) * sin(dLon / 2) * sin(dLon / 2));
    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return radius * c;
  }

  double _degToRad(double deg) => deg * (pi / 180.0);

  String _buildAddressText({
    String? address,
    String? description,
    String? poiName,
    String? aoiName,
    String? street,
    String? streetNum,
    String? district,
    String? city,
    String? province,
    required double latitude,
    required double longitude,
  }) {
    if (address != null && address.isNotEmpty) {
      return address;
    }
    if (description != null && description.isNotEmpty) {
      return description;
    }
    final poi = (poiName?.isNotEmpty ?? false)
        ? poiName
        : (aoiName?.isNotEmpty ?? false ? aoiName : null);
    final streetText = (street?.isNotEmpty ?? false)
        ? '$street${streetNum ?? ''}'
        : null;
    final areaText = [province, city, district]
        .where((item) => item != null && item!.isNotEmpty)
        .map((item) => item!)
        .join('');
    final fallback = [
      if (poi != null) poi,
      if (streetText != null) streetText,
      if (areaText.isNotEmpty) areaText,
    ];
    if (fallback.isNotEmpty) {
      return fallback.join(' · ');
    }
    return '纬度 ${latitude.toStringAsFixed(5)} · 经度 ${longitude.toStringAsFixed(5)}';
  }

  String _shortenLocationLabel(String label) {
    final trimmed = label.trim();
    return trimmed;
    // if (trimmed.length <= 8) return trimmed;
    // return '${trimmed.substring(0, 8)}…';
  }

  void _moveCameraTo(
    LatLng target, {
    double? zoom,
    bool animate = true,
    bool suppressAutoSearch = false,
  }) {
    // 统一封装地图相机移动
    if (suppressAutoSearch) {
      _ignoreNextCameraMoveEnd = true;
    }
    final update = zoom == null
        ? CameraUpdate.newLatLng(target)
        : CameraUpdate.newLatLngZoom(target, zoom);
    _mapController?.moveCamera(update, animated: animate);
  }

  void _handleCameraMoveEnd(CameraPosition position) {
    if (_ignoreNextCameraMoveEnd) {
      _ignoreNextCameraMoveEnd = false;
      return;
    }
    if (_isSearching) return;
    if (_suppressAutoSearchUntil != null &&
        DateTime.now().isBefore(_suppressAutoSearchUntil!)) {
      return;
    }
    final target = position.target;
    if (_lastSearchCenter != null) {
      final distance = _distanceMeters(
        _lastSearchCenter!.latitude,
        _lastSearchCenter!.longitude,
        target.latitude,
        target.longitude,
      );
      if (distance < 120) {
        return;
      }
    }
    _cameraMoveDebounce?.cancel();
    _cameraMoveDebounce = Timer(const Duration(milliseconds: 500), () {
      _lastSearchCenter = target;
      _searchNearbyToilets(target);
    });
  }
}

class _SearchPreset {
  const _SearchPreset(this.label, this.keywords);

  final String label;
  final String keywords;
}


class _MenuReveal extends StatefulWidget {
  const _MenuReveal({
    required this.child,
    this.delay = Duration.zero,
  });

  final Widget child;
  final Duration delay;

  @override
  State<_MenuReveal> createState() => _MenuRevealState();
}

class _MenuRevealState extends State<_MenuReveal> {
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    Future.delayed(widget.delay, () {
      if (!mounted) return;
      setState(() {
        _visible = true;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      opacity: _visible ? 1 : 0,
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      child: AnimatedScale(
        scale: _visible ? 1 : 0.96,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}

class _MenuRevealGroup extends StatefulWidget {
  const _MenuRevealGroup({required this.child});

  final Widget child;

  @override
  State<_MenuRevealGroup> createState() => _MenuRevealGroupState();
}

class _MenuRevealGroupState extends State<_MenuRevealGroup> {
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (!mounted) return;
      setState(() {
        _visible = true;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      opacity: _visible ? 1 : 0,
      duration: const Duration(milliseconds: 160),
      curve: Curves.easeOutCubic,
      child: AnimatedSlide(
        offset: _visible ? Offset.zero : const Offset(0, -0.04),
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}
