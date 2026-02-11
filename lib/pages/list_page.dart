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
import '../services/metro_service.dart';
import '../models/metro_models.dart';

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
    _SearchPreset('地铁厕所', '地铁厕所|地铁站'),
    _SearchPreset('母婴室', '母婴室|育婴室|母婴护理室'),
  ];
  static const _SearchPreset _defaultPreset =
      _SearchPreset('附近厕所', '公共厕所|洗手间');

  String? _subwayCityCode;
  String? _subwayCityName;
  List<String> _subwayLines = [];

  final MetroService _metroService = MetroService();
  final FeaturedToiletService _featuredService = FeaturedToiletService();

  final AmapSearchService _searchService = AmapSearchService();
  final fl.FlAMapLocation _locationPlugin = fl.FlAMapLocation();
  final ScrollController _scrollController = ScrollController();
  final ScrollController _rankingScrollController = ScrollController();
  final TextEditingController _featuredProvinceController =
      TextEditingController();
  final TextEditingController _featuredCityController =
      TextEditingController();
  final TextEditingController _featuredKeywordController =
      TextEditingController();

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

  List<FeaturedToilet> _featuredToilets = [];
  bool _featuredLoading = true;
  bool _featuredLoadingMore = false;
  bool _featuredHasMore = true;
  String? _featuredError;
  int _featuredPage = 0;
  String? _featuredProvince;
  String? _featuredCity;
  String? _featuredKeyword;
  String _featuredSort = 'rank';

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
    _rankingScrollController.addListener(_handleRankingScroll);
    _bootstrap();
    _loadFeaturedToilets(showErrors: false);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _rankingScrollController.dispose();
    _featuredProvinceController.dispose();
    _featuredCityController.dispose();
    _featuredKeywordController.dispose();
    _locationPlugin.dispose();
    super.dispose();
  }

  Future<void> _bootstrap() async {
    await _refreshLocations(showErrors: false);
  }

  void _handleRankingScroll() {
    if (!_featuredHasMore || _featuredLoading || _featuredLoadingMore) return;
    final position = _rankingScrollController.position;
    if (!position.hasPixels || !position.hasViewportDimension) return;
    if (position.pixels >= position.maxScrollExtent - 200) {
      _loadMoreFeatured();
    }
  }

  Future<void> _loadFeaturedToilets({required bool showErrors}) async {
    setState(() {
      _featuredLoading = true;
      _featuredError = null;
      _featuredPage = 0;
      _featuredHasMore = true;
    });
    try {
      final result = await _featuredService.fetchFeatured(
        page: 0,
        size: _pageSize,
        province: _featuredProvince,
        city: _featuredCity,
        keyword: _featuredKeyword,
        sort: _mapFeaturedSort(_featuredSort),
      );
      if (!mounted) return;
      setState(() {
        _featuredToilets = result.items;
        _featuredHasMore = result.page + 1 < result.totalPages;
        _featuredLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _featuredLoading = false;
        _featuredError = showErrors ? context.l10n.tr('label_load_failed') : null;
      });
    }
  }

  Future<void> _loadMoreFeatured() async {
    if (_featuredLoadingMore || !_featuredHasMore) return;
    setState(() {
      _featuredLoadingMore = true;
    });
    try {
      final nextPage = _featuredPage + 1;
      final result = await _featuredService.fetchFeatured(
        page: nextPage,
        size: _pageSize,
        province: _featuredProvince,
        city: _featuredCity,
        keyword: _featuredKeyword,
        sort: _mapFeaturedSort(_featuredSort),
      );
      if (!mounted) return;
      setState(() {
        _featuredPage = nextPage;
        _featuredToilets = [..._featuredToilets, ...result.items];
        _featuredHasMore = result.page + 1 < result.totalPages;
        _featuredLoadingMore = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _featuredLoadingMore = false;
        _featuredHasMore = false;
      });
    }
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

  Future<void> _handlePresetSelection(_SearchPreset preset) async {
    if (preset.label != '地铁厕所') {
      await _runPresetSearch(preset);
      return;
    }

    final result = await _openSubwayFilterSheet();
    if (!mounted || result == null) return;

    final keywords = _buildSubwayKeywords(result.cityName, result.lines);
    setState(() {
      _subwayCityCode = result.cityCode;
      _subwayCityName = result.cityName;
      _subwayLines = List<String>.from(result.lines);
    });
    await _runPresetSearch(_SearchPreset('地铁厕所', keywords));
  }

  String _buildSubwayKeywords(String? cityName, List<String> lines) {
    final safeCity = (cityName == null || cityName.trim().isEmpty)
        ? '地铁'
        : cityName;
    final lineText = lines.isEmpty ? '' : ' ${lines.join(' ')}';
    final base = '$safeCity${lineText} 地铁厕所'.trim();
    return '$base|地铁站';
  }

  Future<_SubwayFilterResult?> _openSubwayFilterSheet() async {
    return showModalBottomSheet<_SubwayFilterResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return _SubwayFilterSheet(
          metroService: _metroService,
          initialCityCode: _subwayCityCode,
          initialCityName: _subwayCityName ?? _currentLocationLabel,
          initialLineNames: _subwayLines,
        );
      },
    );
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
                  _buildPresetRow(),
                  if (_isLocating) ...[
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: colorScheme.primary,
                      ),
                    ),
                  ],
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
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: _buildRankingHeader(),
        ),
        Expanded(
          child: _buildRankingList(),
        ),
      ],
    );
  }

  Widget _buildRankingHeader() {
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            FilledButton.tonalIcon(
              onPressed: _openFeaturedFilterSheet,
              icon: const Icon(Icons.filter_list),
              label: Text(context.l10n.tr('label_filter')),
            ),
            const SizedBox(width: 8),
            PopupMenuButton<String>(
              onSelected: (value) {
                setState(() {
                  _featuredSort = value;
                });
                _loadFeaturedToilets(showErrors: true);
              },
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: 'rank',
                  child: Text(context.l10n.tr('label_sort_rank')),
                ),
                PopupMenuItem(
                  value: 'rating',
                  child: Text(context.l10n.tr('label_sort_rating')),
                ),
                PopupMenuItem(
                  value: 'latest',
                  child: Text(context.l10n.tr('label_sort_latest_added')),
                ),
              ],
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceVariant,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: colorScheme.outlineVariant),
                ),
                child: Row(
                  children: [
                    Icon(Icons.sort, size: 18, color: colorScheme.onSurfaceVariant),
                    const SizedBox(width: 6),
                    Text(
                      _featuredSortLabel(context, _featuredSort),
                      style: TextStyle(color: colorScheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
            ),
            const Spacer(),
            IconButton(
              onPressed: () => _loadFeaturedToilets(showErrors: true),
              icon: const Icon(Icons.refresh),
              tooltip: context.l10n.tr('label_refresh'),
            ),
          ],
        ),
        if (_featuredProvince != null ||
            _featuredCity != null ||
            _featuredKeyword != null) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            children: [
              if (_featuredProvince != null && _featuredProvince!.isNotEmpty)
                _buildFilterChip('省份: ${_featuredProvince!}'),
              if (_featuredCity != null && _featuredCity!.isNotEmpty)
                _buildFilterChip('城市: ${_featuredCity!}'),
              if (_featuredKeyword != null && _featuredKeyword!.isNotEmpty)
                _buildFilterChip('关键词: ${_featuredKeyword!}'),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildFilterChip(String label) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          color: colorScheme.onSecondaryContainer,
        ),
      ),
    );
  }

  Widget _buildRankingList() {
    if (_featuredLoading) {
      return ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: 5,
        separatorBuilder: (context, index) => const SizedBox(height: 12),
        itemBuilder: (context, index) => _buildSkeletonCard(),
      );
    }
    if (_featuredError != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(_featuredError!),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => _loadFeaturedToilets(showErrors: true),
              child: Text(context.l10n.tr('label_retry')),
            ),
          ],
        ),
      );
    }
    if (_featuredToilets.isEmpty) {
      return Center(
        child: Text(context.l10n.tr('label_no_data')),
      );
    }
    return RefreshIndicator(
      onRefresh: () => _loadFeaturedToilets(showErrors: true),
      child: ListView.separated(
        controller: _rankingScrollController,
        padding: const EdgeInsets.all(16),
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: _featuredToilets.length + (_featuredHasMore ? 1 : 0),
        separatorBuilder: (context, index) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          if (index >= _featuredToilets.length) {
            return _featuredLoadingMore
                ? _buildLoadingMore()
                : const SizedBox.shrink();
          }
          return _buildFeaturedCard(_featuredToilets[index]);
        },
      ),
    );
  }

  Widget _buildFeaturedCard(FeaturedToilet toilet) {
    final colorScheme = Theme.of(context).colorScheme;
    final hasPhoto = toilet.photoUrl != null && toilet.photoUrl!.isNotEmpty;
    final canNavigate =
        toilet.latitude != null && toilet.longitude != null;
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              borderRadius: const BorderRadius.horizontal(left: Radius.circular(16)),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => ReviewPage(
                      placeName: toilet.name,
                      locationId: toilet.id,
                    ),
                  ),
                );
              },
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.horizontal(left: Radius.circular(16)),
                    child: SizedBox(
                      width: 120,
                      height: 140,
                      child: hasPhoto
                          ? Image.network(
                              toilet.photoUrl!,
                              fit: BoxFit.cover,
                              errorBuilder: (context, _, __) => _buildFallbackThumbnail(colorScheme),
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
                          Text(
                            toilet.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: colorScheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: 6),
                          if (toilet.rating != null)
                            Row(
                              children: [
                                Icon(Icons.star, size: 14, color: colorScheme.primary),
                                const SizedBox(width: 4),
                                Text(
                                  toilet.rating!.toStringAsFixed(1),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          const SizedBox(height: 6),
                          Text(
                            toilet.address,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                          if (toilet.openHours != null && toilet.openHours!.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                Icon(Icons.schedule, size: 14, color: colorScheme.onSurfaceVariant),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    toilet.openHours!,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                          if (toilet.tags.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 4,
                              children: toilet.tags.take(3).map((tag) {
                                return Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: colorScheme.surfaceVariant,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    tag,
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                  ),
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
              onTap: canNavigate ? () => _openFeaturedNavigation(toilet) : null,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.navigation,
                    color: canNavigate ? colorScheme.primary : colorScheme.outline,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    context.l10n.tr('label_navigation'),
                    style: TextStyle(
                      fontSize: 12,
                      color: canNavigate ? colorScheme.primary : colorScheme.outline,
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

  Future<void> _openFeaturedNavigation(FeaturedToilet toilet) async {
    if (toilet.latitude == null || toilet.longitude == null) return;
    await MapLauncher.openNavigation(
      context,
      lat: toilet.latitude!,
      lng: toilet.longitude!,
      label: toilet.name,
      useGlass: AppThemeScope.of(context).useGlassEffect,
    );
  }

  void _openFeaturedFilterSheet() {
    _featuredProvinceController.text = _featuredProvince ?? '';
    _featuredCityController.text = _featuredCity ?? '';
    _featuredKeywordController.text = _featuredKeyword ?? '';
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final colorScheme = Theme.of(context).colorScheme;
        final useGlass = AppThemeScope.of(context).useGlassEffect;
        final content = Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 16,
            bottom: MediaQuery.of(context).viewInsets.bottom + 16,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildFilterField(
                controller: _featuredProvinceController,
                label: context.l10n.tr('label_filter_province'),
              ),
              const SizedBox(height: 12),
              _buildFilterField(
                controller: _featuredCityController,
                label: context.l10n.tr('label_filter_city'),
              ),
              const SizedBox(height: 12),
              _buildFilterField(
                controller: _featuredKeywordController,
                label: context.l10n.tr('label_filter_keyword'),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        _featuredProvinceController.clear();
                        _featuredCityController.clear();
                        _featuredKeywordController.clear();
                      },
                      child: Text(context.l10n.tr('label_clear')),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: () {
                        setState(() {
                          _featuredProvince = _featuredProvinceController.text.trim();
                          _featuredCity = _featuredCityController.text.trim();
                          _featuredKeyword = _featuredKeywordController.text.trim();
                        });
                        Navigator.pop(context);
                        _loadFeaturedToilets(showErrors: true);
                      },
                      child: Text(context.l10n.tr('label_apply')),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
        return useGlass
            ? GlassSurface(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                child: content,
              )
            : Container(
                decoration: BoxDecoration(
                  color: colorScheme.surface,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                ),
                child: content,
              );
      },
    );
  }

  Widget _buildFilterField({
    required TextEditingController controller,
    required String label,
  }) {
    return TextField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  String _mapFeaturedSort(String sort) {
    switch (sort) {
      case 'rating':
        return 'rating,desc';
      case 'latest':
        return 'createdAt,desc';
      case 'rank':
      default:
        return 'rankScore,desc';
    }
  }

  String _featuredSortLabel(BuildContext context, String sort) {
    final l10n = context.l10n;
    switch (sort) {
      case 'rating':
        return l10n.tr('label_sort_rating');
      case 'latest':
        return l10n.tr('label_sort_latest_added');
      default:
        return l10n.tr('label_sort_rank');
    }
  }

  Widget _buildPresetRow() {
    final colorScheme = Theme.of(context).colorScheme;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: _searchPresets.map((preset) {
        final isSelected = _activePreset.label == preset.label;
        return ChoiceChip(
          label: Text(_presetLabel(preset, context)),
          selected: isSelected,
          onSelected: (_) => _handlePresetSelection(preset),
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
      }).toList(),
    );
  }

  String _presetLabel(_SearchPreset preset, BuildContext context) {
    final l10n = context.l10n;
    switch (preset.label) {
      case '附近厕所':
        return l10n.tr('preset_nearby');
      case '地铁厕所':
        return l10n.tr('preset_subway');
      case '母婴室':
        return l10n.tr('preset_mother');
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

class _SubwayFilterResult {
  const _SubwayFilterResult(this.cityCode, this.cityName, this.lines);

  final String cityCode;
  final String cityName;
  final List<String> lines;
}

class _SubwayFilterSheet extends StatefulWidget {
  const _SubwayFilterSheet({
    required this.metroService,
    required this.initialLineNames,
    this.initialCityCode,
    this.initialCityName,
  });

  final MetroService metroService;
  final String? initialCityCode;
  final String? initialCityName;
  final List<String> initialLineNames;

  @override
  State<_SubwayFilterSheet> createState() => _SubwayFilterSheetState();
}

class _SubwayFilterSheetState extends State<_SubwayFilterSheet> {
  List<MetroCity> _cities = [];
  List<MetroLine> _lines = [];
  bool _loadingCities = true;
  bool _loadingLines = false;
  String? _error;
  MetroCity? _selectedCity;
  final Set<String> _selectedLineNames = {};

  @override
  void initState() {
    super.initState();
    _selectedLineNames.addAll(widget.initialLineNames);
    _loadCities();
  }

  Future<void> _loadCities() async {
    setState(() {
      _loadingCities = true;
      _error = null;
    });
    try {
      final cities = await widget.metroService.fetchCities();
      if (!mounted) return;
      MetroCity? city;
      if (widget.initialCityCode != null) {
        for (final item in cities) {
          if (item.code == widget.initialCityCode) {
            city = item;
            break;
          }
        }
      }
      if (city == null && widget.initialCityName != null) {
        for (final item in cities) {
          if (item.name == widget.initialCityName) {
            city = item;
            break;
          }
        }
      }
      city ??= cities.isNotEmpty ? cities.first : null;

      setState(() {
        _cities = cities;
        _selectedCity = city;
        _loadingCities = false;
      });

      if (city != null) {
        await _loadLines(city.code);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadingCities = false;
        _error = '加载城市失败';
      });
    }
  }

  Future<void> _loadLines(String cityCode) async {
    setState(() {
      _loadingLines = true;
      _error = null;
    });
    try {
      final lines = await widget.metroService.fetchLines(cityCode);
      if (!mounted) return;
      setState(() {
        _lines = lines;
        _loadingLines = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadingLines = false;
        _error = '加载线路失败';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final useGlass = AppThemeScope.of(context).useGlassEffect;
    final sheetBody = Container(
      decoration: BoxDecoration(
        color: useGlass
            ? colorScheme.surface.withOpacity(0.55)
            : colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(
          top: BorderSide(color: colorScheme.outlineVariant),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 44,
              height: 4,
              decoration: BoxDecoration(
                color: colorScheme.outlineVariant,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            '地铁厕所筛选',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            '城市',
            style: TextStyle(
              fontSize: 13,
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          if (_loadingCities)
            LinearProgressIndicator(color: colorScheme.primary)
          else if (_cities.isNotEmpty)
            DropdownButtonFormField<MetroCity>(
              value: _selectedCity,
              items: _cities
                  .map(
                    (city) => DropdownMenuItem(
                      value: city,
                      child: Text(city.name),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value == null) return;
                setState(() {
                  _selectedCity = value;
                  _selectedLineNames.clear();
                });
                _loadLines(value.code);
              },
              decoration: InputDecoration(
                filled: true,
                fillColor: colorScheme.surfaceContainerHigh,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: colorScheme.outlineVariant),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: colorScheme.outlineVariant),
                ),
              ),
            )
          else
            Text(
              '暂无城市数据',
              style: TextStyle(color: colorScheme.onSurfaceVariant),
            ),
          const SizedBox(height: 16),
          Text(
            '线路',
            style: TextStyle(
              fontSize: 13,
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          if (_loadingLines)
            LinearProgressIndicator(color: colorScheme.primary)
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _lines.map((line) {
                final selected = _selectedLineNames.contains(line.name);
                return FilterChip(
                  selected: selected,
                  label: Text(line.name),
                  onSelected: (value) {
                    setState(() {
                      if (value) {
                        _selectedLineNames.add(line.name);
                      } else {
                        _selectedLineNames.remove(line.name);
                      }
                    });
                  },
                );
              }).toList(),
            ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(
              _error!,
              style: TextStyle(color: colorScheme.error),
            ),
          ],
          const SizedBox(height: 20),
          Row(
            children: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(context.l10n.tr('label_cancel')),
              ),
              const Spacer(),
              FilledButton(
                onPressed: _selectedCity == null
                    ? null
                    : () {
                        Navigator.pop(
                          context,
                          _SubwayFilterResult(
                            _selectedCity!.code,
                            _selectedCity!.name,
                            _selectedLineNames.toList(),
                          ),
                        );
                      },
                child: Text(context.l10n.tr('label_confirm')),
              ),
            ],
          ),
        ],
      ),
    );

    if (!useGlass) {
      return sheetBody;
    }

    return GlassSurface(
      blur: 24,
      opacity: 0.75,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      border: Border.all(
        color: colorScheme.outlineVariant.withOpacity(0.6),
      ),
      child: sheetBody,
    );
  }
}

class _LocationCoordinate {
  const _LocationCoordinate(this.latitude, this.longitude, this.label);

  final double latitude;
  final double longitude;
  final String? label;
}
