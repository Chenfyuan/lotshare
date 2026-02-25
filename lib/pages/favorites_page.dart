import 'package:flutter/material.dart';
import '../main.dart';
import '../widgets/glass_widgets.dart';
import '../models/models.dart';
import '../services/services.dart';
import 'review_page.dart';
import '../widgets/skeleton.dart';
import '../widgets/app_toast.dart';
import '../utils/map_launcher.dart';
import '../l10n/app_localizations.dart';

class FavoritesPage extends StatefulWidget {
  const FavoritesPage({super.key});

  @override
  State<FavoritesPage> createState() => FavoritesPageState();
}

class FavoritesPageState extends State<FavoritesPage> {
  final LocationService _locationService = LocationService();
  final TextEditingController _searchController = TextEditingController();
  List<Location> _favorites = [];
  bool _isLoading = true;
  String? _errorMessage;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
    _loadFavorites();
  }

  Future<void> refresh() async {
    await _loadFavorites();
  }

  Future<void> _loadFavorites() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final response = await _locationService.getFavorites();

    if (mounted) {
      setState(() {
        _isLoading = false;
        if (response.success) {
          _favorites = response.data ?? [];
        } else {
          _errorMessage =
          context.l10n.tr('label_load_failed');
        }
      });
    }
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final useGlass = AppThemeScope.of(context).useGlassEffect;
    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: useGlass
          ? GlassAppBar(
              title: Text(context.l10n.tr('title_favorites')),
              centerTitle: true,
            )
          : AppBar(
              title: Text(context.l10n.tr('title_favorites')),
              centerTitle: true,
            ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const SkeletonBox(height: 48, borderRadius: 28),
          const SizedBox(height: 20),
          ...List.generate(3, (index) => _buildSkeletonCard()),
        ],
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
              onPressed: _loadFavorites,
              child: Text(context.l10n.tr('label_retry')),
            ),
          ],
        ),
      );
    }

    if (_favorites.isEmpty) {
      return Center(
        child: Text(context.l10n.tr('label_no_favorites')),
      );
    }

    final filteredFavorites = _filteredFavorites;

    return RefreshIndicator(
      onRefresh: _loadFavorites,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          _buildSearchBar(),
          const SizedBox(height: 20),
          if (filteredFavorites.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 48),
              child: Center(
                child: Text(
                  context.l10n.tr('label_no_search_results'),
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            )
          else
            ...filteredFavorites.map((location) => Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: _buildFavoriteCard(location),
                )),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    final colorScheme = Theme.of(context).colorScheme;
    return SearchBar(
      controller: _searchController,
      hintText: context.l10n.tr('label_search_favorites'),
      leading: Icon(
        Icons.search,
        color: colorScheme.onSurfaceVariant,
      ),
      trailing: _searchQuery.isEmpty
          ? null
          : [
              IconButton(
                tooltip: context.l10n.tr('label_clear'),
                onPressed: () {
                  _searchController.clear();
                },
                icon: Icon(
                  Icons.close,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],

      elevation: MaterialStateProperty.all(0),
      backgroundColor: MaterialStateProperty.all(
        colorScheme.surfaceVariant,
      ),
      shape: MaterialStateProperty.all(
        RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28),
        ),
      ),
      padding: MaterialStateProperty.all(
        const EdgeInsets.symmetric(horizontal: 16),
      ),
    );
  }

  List<Location> get _filteredFavorites {
    final query = _searchQuery.trim().toLowerCase();
    if (query.isEmpty) return _favorites;
    return _favorites.where((location) => _matchesQuery(location, query)).toList();
  }

  void _onSearchChanged() {
    final nextQuery = _searchController.text;
    if (nextQuery == _searchQuery) return;
    setState(() {
      _searchQuery = nextQuery;
    });
  }

  bool _matchesQuery(Location location, String query) {
    final searchableFields = <String>[
      location.name,
      location.address,
      if (location.openingHours != null) location.openingHours!,
      if (location.description != null) location.description!,
      ...location.facilities,
      ...location.tags,
    ];
    return searchableFields.any((field) => field.toLowerCase().contains(query));
  }

  Widget _buildFavoriteCard(Location location) {
    final colorScheme = Theme.of(context).colorScheme;
    final imageUrl = location.imageUrl;
    final statusLabel = _statusLabel(context, location.status);
    final distance = location.distance;
    final ratingText = location.rating <= 0
        ? context.l10n.tr('label_no_rating')
        : location.rating.toStringAsFixed(1);
    return Card(
      color: colorScheme.surfaceContainer,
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
                              if (distance != null) ...[
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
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
                                const SizedBox(width: 6),
                              ],
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                constraints:
                                    const BoxConstraints(minWidth: 32, minHeight: 32),
                                padding: EdgeInsets.zero,
                                icon: Icon(
                                  Icons.favorite,
                                  color: colorScheme.error,
                                  size: 20,
                                ),
                                onPressed: () => _removeFavorite(location),
                                tooltip:
                                    context.l10n.tr('label_cancel_favorite'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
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
                          if (statusLabel != null) ...[
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                Icon(
                                  Icons.circle,
                                  size: 8,
                                  color: _isStatusOpen(location.status)
                                      ? colorScheme.primary
                                      : colorScheme.outline,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  statusLabel,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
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

  Future<void> _removeFavorite(Location location) async {
    final response = await _locationService.removeFavorite(location.id);
    if (!mounted) return;
    if (response.success) {
      setState(() {
        _favorites.removeWhere((item) => item.id == location.id);
      });
    }
    _showToast(context.l10n.tr('label_favorite_removed'));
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

  Widget _buildSkeletonCard() {
    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colorScheme.outlineVariant, width: 1),
      ),
      child: Row(
        children: [
          Container(
            width: 120,
            height: 140,
            decoration: BoxDecoration(
              borderRadius:
                  const BorderRadius.horizontal(left: Radius.circular(16)),
              color: colorScheme.surfaceVariant,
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

  String? _statusLabel(BuildContext context, String? status) {
    if (status == null || status.trim().isEmpty) return null;
    switch (status) {
      case '开放中':
        return context.l10n.tr('label_status_open');
      case '关闭':
        return context.l10n.tr('label_status_closed');
      default:
        return status;
    }
  }

  bool _isStatusOpen(String? status) {
    if (status == null) return false;
    return status == '开放中' || status.toLowerCase() == 'open';
  }

  void _showToast(String message) {
    if (!mounted) return;
    showAppToast(context, message);
  }
}
