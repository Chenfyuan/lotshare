import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:fl_amap/fl_amap.dart' as fl;
import '../main.dart';
import '../models/models.dart';
import '../services/services.dart';
import '../widgets/glass_widgets.dart';
import '../widgets/skeleton.dart';
import '../widgets/app_toast.dart';
import '../utils/map_launcher.dart';
import '../l10n/app_localizations.dart';
import 'review_page.dart';

class ListPage extends StatefulWidget {
  const ListPage({super.key});

  @override
  State<ListPage> createState() => _ListPageState();
}

class _ListPageState extends State<ListPage> {
  static const double defaultLatitude = 31.230416;
  static const double defaultLongitude = 121.473701;
  static const int _pageSize = 20;
  static const Duration _fetchThrottle = Duration(milliseconds: 800);
  static const int _maxPage = 5;
  static const List<_SearchPreset> _searchPresets = [
    _SearchPreset('附近厕所', '公共厕所|洗手间'),
    _SearchPreset('母婴室', '母婴室|育婴室|母婴护理室'),
    _SearchPreset('无障碍', '无障碍|残障|无障碍厕所'),
    _SearchPreset('24小时', '24小时|全天'),
    _SearchPreset('有纸巾', '有纸巾|纸巾'),
    _SearchPreset('有热水', '热水|温水'),
    _SearchPreset('免费', '免费'),
  ];
  static const _SearchPreset _defaultPreset =
      _SearchPreset('附近厕所', '公共厕所|洗手间');

  final AmapSearchService _searchService = AmapSearchService();
  final fl.FlAMapLocation _locationPlugin = fl.FlAMapLocation();
  final ScrollController _scrollController = ScrollController();

  List<Location> _locations = [];
  bool _isLoading = true;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  String? _errorMessage;
  String? _loadMoreError;
  String? _endMessage;

  _SearchPreset _activePreset = _defaultPreset;
  String _activeKeywords = _defaultPreset.keywords;
  int _page = 1;
  DateTime? _lastFetchAt;

  bool _locationInitialized = false;
  bool _isLocating = false;
  double? _currentLatitude;
  double? _currentLongitude;
  String? _currentLocationLabel;

  bool get _isLocationPlatformSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  void initState() {
    super.initState();
    _activePreset = _defaultPreset;
    _activeKeywords = _defaultPreset.keywords;
    _scrollController.addListener(_handleScroll);
    _bootstrap();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _locationPlugin.dispose();
    super.dispose();
  }

  Future<void> _bootstrap() async {
    await _refreshLocations(showErrors: false);
  }

  void _handleScroll() {
    if (!_hasMore || _isLoading || _isLoadingMore) return;
    if (_loadMoreError != null) return;
    final position = _scrollController.position;
    if (!position.hasPixels || !position.hasViewportDimension) return;
    final threshold = position.maxScrollExtent - 200;
    if (position.pixels >= threshold) {
      _loadMore();
    }
  }

  Future<void> _loadMore() async {
    if (_isLoadingMore || !_hasMore) return;
    if (_page > _maxPage) {
      setState(() {
        _hasMore = false;
        _loadMoreError = null;
        _endMessage = context.l10n.tr('label_toilets_too_far');
      });
      return;
    }
    final now = DateTime.now();
    if (_lastFetchAt != null &&
        now.difference(_lastFetchAt!) < _fetchThrottle) {
      return;
    }
    _lastFetchAt = now;
    setState(() {
      _isLoadingMore = true;
      _loadMoreError = null;
      _endMessage = null;
    });
    await _fetchPage(page: _page, append: true);
  }

  Future<void> _refreshLocations({required bool showErrors}) async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _loadMoreError = null;
      _endMessage = null;
      _locations = [];
      _page = 1;
      _hasMore = true;
    });
    _lastFetchAt = DateTime.now();

    final coordinate = await _fetchAmapLocation(showErrors: showErrors);
    if (!mounted) return;

    if (coordinate != null) {
      setState(() {
        _currentLatitude = coordinate.latitude;
        _currentLongitude = coordinate.longitude;
        _currentLocationLabel = coordinate.label;
      });
    }

    await _fetchPage(page: 1, append: false);
  }

  Future<void> _fetchPage({required int page, required bool append}) async {
    final latitude = _currentLatitude ?? defaultLatitude;
    final longitude = _currentLongitude ?? defaultLongitude;
    var response = await _searchService.searchPlaces(
      keywords: _activeKeywords,
      latitude: latitude,
      longitude: longitude,
      page: page,
      offset: _pageSize,
      errorLabel: context.l10n.tr('label_search_failed'),
      emptyNameLabel: context.l10n.tr('label_unknown_place'),
      emptyAddressLabel: context.l10n.tr('label_unknown_address'),
    );

    if (!append &&
        response.success &&
        (response.data == null || response.data!.isEmpty) &&
        _activeKeywords.contains('|')) {
      final fallback = _activeKeywords.split('|').first.trim();
      if (fallback.isNotEmpty) {
        response = await _searchService.searchPlaces(
          keywords: fallback,
          latitude: latitude,
          longitude: longitude,
          page: page,
          offset: _pageSize,
          errorLabel: context.l10n.tr('label_search_failed'),
          emptyNameLabel: context.l10n.tr('label_unknown_place'),
          emptyAddressLabel: context.l10n.tr('label_unknown_address'),
        );
        if (response.success) {
          _activeKeywords = fallback;
        }
      }
    }

    if (!mounted) return;
    setState(() {
      _isLoading = false;
      _isLoadingMore = false;
      if (response.success) {
        _errorMessage = null;
        _loadMoreError = null;
        _endMessage = null;
        final data = response.data ?? [];
        if (append) {
          _locations = [..._locations, ...data];
        } else {
          _locations = data;
        }
        _hasMore = data.length >= _pageSize && _page <= _maxPage;
        if (_hasMore) {
          _page = page + 1;
        } else {
          _endMessage ??= context.l10n.tr('label_no_more_results');
        }
      } else {
        if (!append) {
          _errorMessage = context.l10n.tr('label_load_failed');
        } else {
          _loadMoreError = context.l10n.tr('label_loading_more_failed');
        }
        if (!append) {
          _hasMore = false;
        }
      }
    });
    if (!response.success && append) {
      //_showToast(response.message ?? '搜索失败，请稍后重试');
    }
  }

  Future<void> _runPresetSearch(_SearchPreset preset) async {
    if (_activePreset.label == preset.label) return;
    setState(() {
      _activePreset = preset;
      _activeKeywords = preset.keywords;
    });
    await _refreshLocations(showErrors: false);
  }

  Future<bool> _ensureLocationPermission({required bool showErrors}) async {
    var status = await Permission.location.status;
    if (status.isDenied || status.isRestricted) {
      status = await Permission.location.request();
    }
    if (status.isPermanentlyDenied) {
      if (showErrors) {
        _showToast(context.l10n.tr('label_location_permission_permanent'));
      }
      return false;
    }
    if (!status.isGranted) {
      if (showErrors) {
        _showToast(context.l10n.tr('label_location_permission_denied'));
      }
      return false;
    }
    return true;
  }

  Future<bool> _ensureLocationReady({required bool showErrors}) async {
    if (!_isLocationPlatformSupported) {
      if (showErrors) {
        _showToast(context.l10n.tr('label_platform_not_supported'));
      }
      return false;
    }
    final allowed = await _ensureLocationPermission(showErrors: showErrors);
    if (!allowed) return false;
    if (_locationInitialized) return true;
    final ok = await _locationPlugin.initialize();
    if (!ok && showErrors) {
      _showToast(context.l10n.tr('label_location_init_failed'));
    }
    _locationInitialized = ok;
    return ok;
  }

  Future<_LocationCoordinate?> _fetchAmapLocation({required bool showErrors}) async {
    if (_isLocating) return null;
    setState(() {
      _isLocating = true;
    });
    try {
      final ready = await _ensureLocationReady(showErrors: showErrors);
      if (!ready) return null;

      final loc = await _locationPlugin.getLocation();
      if (loc == null) {
        if (showErrors) {
          _showToast(context.l10n.tr('label_location_failed'));
        }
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
            info != null && info.isNotEmpty
                ? info
                : context.l10n.tr('label_location_failed'),
          );
        }
        return null;
      }

      final dynamic latValue = data['latitude'] ?? data['lat'];
      final dynamic lngValue = data['longitude'] ?? data['lng'] ?? data['lon'];
      final double? lat = (latValue is num) ? latValue.toDouble() : null;
      final double? lng = (lngValue is num) ? lngValue.toDouble() : null;
      if (lat == null || lng == null) {
        if (showErrors) {
          _showToast(context.l10n.tr('label_location_failed'));
        }
        return null;
      }

      final label = _buildAddressText(
        address: data['address'] as String?,
        description: data['description'] as String?,
        poiName: data['poiName'] as String?,
        aoiName: data['aoiName'] as String?,
        street: data['street'] as String?,
        streetNum: data['streetNum'] as String?,
        district: data['district'] as String?,
        city: data['city'] as String?,
        province: data['province'] as String?,
        latitude: lat,
        longitude: lng,
      );
      return _LocationCoordinate(lat, lng, label);
    } finally {
      if (mounted) {
        setState(() {
          _isLocating = false;
        });
      }
    }
  }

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
    return '${context.l10n.tr('label_latitude')} ${latitude.toStringAsFixed(5)} · '
        '${context.l10n.tr('label_longitude')} ${longitude.toStringAsFixed(5)}';
  }

  void _showToast(String message) {
    showAppToast(
      context,
      message,
      useGlass: AppThemeScope.of(context).useGlassEffect,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final useGlass = AppThemeScope.of(context).useGlassEffect;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: colorScheme.surface,
        appBar: useGlass
            ? GlassAppBar(
                title: Text(context.l10n.tr('title_list')),
                centerTitle: true,
                bottom: _buildTabBar(context),
              )
            : AppBar(
                title: Text(context.l10n.tr('title_list')),
                centerTitle: true,
                bottom: _buildTabBar(context),
              ),
        body: TabBarView(
          children: [
            _buildNearbyTab(),
            _buildRankingTab(),
          ],
        ),
      ),
    );
  }

  PreferredSizeWidget _buildTabBar(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return TabBar(
      tabs: [
        Tab(text: context.l10n.tr('label_tab_nearby')),
        Tab(text: context.l10n.tr('label_tab_ranking')),
      ],
      labelColor: colorScheme.primary,
      unselectedLabelColor: colorScheme.onSurfaceVariant,
      indicatorColor: colorScheme.primary,
      indicatorSize: TabBarIndicatorSize.label,
    );
  }

  Widget _buildNearbyTab() {
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _buildPresetMenu(),
                  const SizedBox(width: 8),
                  if (_isLocating)
                    SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: colorScheme.primary,
                      ),
                    ),
                  const Spacer(),
                  IconButton(
                    onPressed:
                        _isLocating ? null : () => _refreshLocations(showErrors: true),
                    icon: const Icon(Icons.my_location),
                    tooltip: context.l10n.tr('label_refresh_location'),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                _currentLocationLabel != null
                    ? '${context.l10n.tr('label_current_location_prefix')}${_currentLocationLabel!}'
                    : context.l10n.tr('label_default_location'),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                softWrap: true,
              ),
            ],
          ),
        ),
        Expanded(
          child: _buildLocationList(),
        ),
      ],
    );
  }

  Widget _buildRankingTab() {
    return Center(
      child: Text(context.l10n.tr('label_no_data')),
    );
  }

  Widget _buildLocationList() {
    if (_isLoading) {
      return ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: 5,
        separatorBuilder: (context, index) => const SizedBox(height: 12),
        itemBuilder: (context, index) => _buildSkeletonCard(),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(_errorMessage!),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => _refreshLocations(showErrors: true),
              child: Text(context.l10n.tr('label_retry')),
            ),
          ],
        ),
      );
    }

    if (_locations.isEmpty) {
      return Center(
        child: Text(context.l10n.tr('label_no_data')),
      );
    }

    return RefreshIndicator(
      onRefresh: () => _refreshLocations(showErrors: true),
      child: ListView.separated(
        controller: _scrollController,
        padding: const EdgeInsets.all(16),
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: _locations.length + (_shouldShowFooter ? 1 : 0),
        separatorBuilder: (context, index) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          if (index >= _locations.length) {
            if (_isLoadingMore) {
              return _buildLoadingMore();
            }
            if (_loadMoreError != null) {
              return _buildLoadMoreErrorCard();
            }
            return _buildEndCard();
          }
          return _buildLocationCard(_locations[index]);
        },
      ),
    );
  }

  Widget _buildLoadingMore() {
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Center(
        child: SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: colorScheme.primary,
          ),
        ),
      ),
    );
  }

  Widget _buildLoadMoreErrorCard() {
    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      elevation: 0,
      color: colorScheme.surfaceContainerHighest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: colorScheme.error),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                _loadMoreError ?? context.l10n.tr('label_loading_more_failed'),
                style: TextStyle(
                  color: colorScheme.onSurfaceVariant,
                  fontSize: 13,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            FilledButton.tonal(
              onPressed: _retryLoadMore,
              child: Text(context.l10n.tr('label_retry')),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _retryLoadMore() async {
    if (_isLoadingMore) return;
    setState(() {
      _loadMoreError = null;
      _hasMore = true;
      _endMessage = null;
    });
    await _loadMore();
  }

  bool get _shouldShowFooter =>
      _isLoadingMore || _loadMoreError != null || !_hasMore;

  Widget _buildEndCard() {
    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      elevation: 0,
      color: colorScheme.surfaceContainerHighest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Icon(Icons.sentiment_satisfied_alt, color: colorScheme.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                _endMessage ?? context.l10n.tr('label_no_more_results'),
                style: TextStyle(
                  color: colorScheme.onSurfaceVariant,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLocationCard(Location location) {
    final colorScheme = Theme.of(context).colorScheme;
    final distance = location.distance;
    final ratingText = location.rating <= 0
        ? context.l10n.tr('label_no_rating')
        : location.rating.toString();
    final imageUrl = location.imageUrl;
    return Card(
      color: colorScheme.surfaceContainer,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              borderRadius: const BorderRadius.horizontal(
                left: Radius.circular(16),
              ),
              onTap: () {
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
              child: Row(
                children: [
                  SizedBox(
                    width: 120,
                    height: 140,
                    child: ClipRRect(
                      borderRadius: const BorderRadius.horizontal(
                        left: Radius.circular(16),
                      ),
                      child: imageUrl != null && imageUrl.isNotEmpty
                          ? Image.network(
                              imageUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) {
                                return _buildFallbackThumbnail(colorScheme);
                              },
                              loadingBuilder: (context, child, progress) {
                                if (progress == null) return child;
                                return _buildFallbackThumbnail(colorScheme);
                              },
                            )
                          : _buildFallbackThumbnail(colorScheme),
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  location.name,
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: colorScheme.onSurface,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (distance != null)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: colorScheme.primaryContainer,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    distance,
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: colorScheme.onPrimaryContainer,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Icon(Icons.star,
                                  color: colorScheme.tertiary, size: 16),
                              const SizedBox(width: 4),
                              Text(
                                ratingText,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: colorScheme.onSurface,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '(${location.reviewCount})',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            location.address,
                            style: TextStyle(
                              fontSize: 12,
                              color: colorScheme.onSurfaceVariant,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (location.openingHours != null &&
                              location.openingHours!.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                Icon(
                                  Icons.schedule,
                                  size: 14,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    location.openingHours!,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ],
                          if (location.facilities.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 4,
                              children:
                                  location.facilities.take(3).map((facility) {
                                return Icon(
                                  _getFacilityIcon(facility),
                                  size: 16,
                                  color: colorScheme.primary,
                                );
                              }).toList(),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Container(
            width: 56,
            height: 140,
            decoration: BoxDecoration(
              color: colorScheme.surfaceVariant,
              borderRadius:
                  const BorderRadius.horizontal(right: Radius.circular(16)),
            ),
            child: InkWell(
              onTap: () {
                _openSystemNavigation(location);
              },
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.navigation,
                    color: colorScheme.primary,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    context.l10n.tr('label_navigation'),
                    style: TextStyle(
                      fontSize: 12,
                      color: colorScheme.primary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFallbackThumbnail(ColorScheme colorScheme) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            colorScheme.primaryContainer,
            colorScheme.primary.withOpacity(0.9),
          ],
        ),
      ),
      child: Center(
        child: Icon(
          Icons.wc,
          size: 50,
          color: colorScheme.onPrimaryContainer.withOpacity(0.8),
        ),
      ),
    );
  }

  Widget _buildSkeletonCard() {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Row(
        children: [
          Container(
            width: 120,
            height: 140,
            decoration: BoxDecoration(
              borderRadius: const BorderRadius.horizontal(left: Radius.circular(16)),
              color: Theme.of(context).colorScheme.surfaceVariant,
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  SkeletonLine(width: 140, height: 14),
                  SizedBox(height: 8),
                  SkeletonLine(width: 120),
                  SizedBox(height: 8),
                  SkeletonLine(width: 180),
                  SizedBox(height: 12),
                  SkeletonLine(width: 160),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  IconData _getFacilityIcon(String facility) {
    switch (facility) {
      case '母婴室':
        return Icons.child_care;
      case '无障碍':
        return Icons.accessible;
      case '有纸巾':
        return Icons.receipt;
      case '有热水':
        return Icons.water_drop;
      case '免费':
        return Icons.money_off;
      case '24小时':
        return Icons.access_time;
      default:
        return Icons.check_circle;
    }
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

  Widget _buildPresetMenu() {
    final colorScheme = Theme.of(context).colorScheme;
    final selectedLabel = _presetLabel(_activePreset, context);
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
          surfaceTintColor: WidgetStateProperty.all(Colors.transparent),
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
        final isSelected = preset.label == _activePreset.label;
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
            child: Text(_presetLabel(preset, context)),
          ),
        );
      }).toList(),
    );
  }

  String _presetLabel(_SearchPreset preset, BuildContext context) {
    final l10n = context.l10n;
    switch (preset.label) {
      case '附近厕所':
        return l10n.tr('preset_nearby');
      case '母婴室':
        return l10n.tr('preset_mother');
      case '无障碍':
        return l10n.tr('preset_accessible');
      case '24小时':
        return l10n.tr('preset_24h');
      case '有纸巾':
        return l10n.tr('preset_tissue');
      case '有热水':
        return l10n.tr('preset_hot_water');
      case '免费':
        return l10n.tr('preset_free');
      default:
        return preset.label;
    }
  }
}

class _SearchPreset {
  const _SearchPreset(this.label, this.keywords);

  final String label;
  final String keywords;
}

class _LocationCoordinate {
  const _LocationCoordinate(this.latitude, this.longitude, this.label);

  final double latitude;
  final double longitude;
  final String? label;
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
