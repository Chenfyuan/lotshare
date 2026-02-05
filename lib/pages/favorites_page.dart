import 'package:flutter/material.dart';
import '../main.dart';
import '../widgets/glass_widgets.dart';
import '../models/models.dart';
import '../services/services.dart';
import 'review_page.dart';
import '../widgets/skeleton.dart';

class FavoritesPage extends StatefulWidget {
  const FavoritesPage({super.key});

  @override
  State<FavoritesPage> createState() => _FavoritesPageState();
}

class _FavoritesPageState extends State<FavoritesPage> {
  final LocationService _locationService = LocationService();
  List<Location> _favorites = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadFavorites();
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
          _errorMessage = response.message ?? '加载失败';
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final useGlass = AppThemeScope.of(context).useGlassEffect;
    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: useGlass
          ? const GlassAppBar(
              title: Text('我的收藏'),
              centerTitle: true,
            )
          : AppBar(
              title: const Text('我的收藏'),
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
              child: const Text('重试'),
            ),
          ],
        ),
      );
    }

    if (_favorites.isEmpty) {
      return const Center(
        child: Text('暂无收藏'),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadFavorites,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildSearchBar(),
          const SizedBox(height: 20),
          ..._favorites.map((location) => Padding(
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
      hintText: '搜索我的收藏',
      leading: Icon(
        Icons.search,
        color: colorScheme.onSurfaceVariant,
      ),
      trailing: [
        IconButton(
          icon: Icon(
            Icons.filter_list,
            color: colorScheme.onSurfaceVariant,
          ),
          onPressed: () {
            // TODO: 实现筛选功能
          },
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
      onTap: () {
        // TODO: 打开搜索页面或展开搜索功能
      },
      onChanged: (value) {
        // TODO: 实现搜索逻辑
      },
    );
  }

  Widget _buildFavoriteCard(Location location) {
    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: colorScheme.outlineVariant,
          width: 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                Container(
                  height: 200,
                  width: double.infinity,
                  color: colorScheme.primaryContainer,
                  child: Center(
                    child: Icon(
                      Icons.wc,
                      size: 80,
                      color: colorScheme.onPrimaryContainer.withOpacity(0.3),
                    ),
                  ),
                ),
                if (location.status != null)
                  Positioned(
                    top: 12,
                    left: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: colorScheme.surface,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.circle,
                            size: 8,
                            color: location.status == '开放中'
                                ? colorScheme.tertiary
                                : colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            location.status!,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: colorScheme.onSurface,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                Positioned(
                  top: 12,
                  right: 12,
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: colorScheme.surface,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.favorite,
                      color: colorScheme.error,
                      size: 24,
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          location.name,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onSurface,
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          Icon(
                            Icons.star,
                            color: colorScheme.primary,
                            size: 20,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            location.rating.toString(),
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: colorScheme.onSurface,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    location.address,
                    style: TextStyle(
                      fontSize: 14,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    children: location.tags.map((tag) {
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: colorScheme.secondaryContainer,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          tag,
                          style: TextStyle(
                            fontSize: 12,
                            color: colorScheme.onSecondaryContainer,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSkeletonCard() {
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Card(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: colorScheme.outlineVariant, width: 1),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 200,
              width: double.infinity,
              color: colorScheme.surfaceVariant,
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  SkeletonLine(width: 180, height: 16),
                  SizedBox(height: 8),
                  SkeletonLine(width: 220),
                  SizedBox(height: 12),
                  SkeletonLine(width: 160),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
