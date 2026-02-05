import 'package:flutter/material.dart';
import '../main.dart';
import '../widgets/glass_widgets.dart';
import '../models/models.dart';
import '../services/services.dart';
import '../widgets/skeleton.dart';
import 'review_page.dart';
import '../utils/map_launcher.dart';

class ListPage extends StatefulWidget {
  const ListPage({super.key});

  @override
  State<ListPage> createState() => _ListPageState();
}

class _ListPageState extends State<ListPage> {
  final LocationService _locationService = LocationService();
  List<Location> _locations = [];
  bool _isLoading = true;
  String? _errorMessage;
  String _selectedFilter = '离我最近';

  @override
  void initState() {
    super.initState();
    _loadLocations();
  }

  Future<void> _loadLocations() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final response = await _locationService.getNearbyLocations(
      latitude: 31.2304,
      longitude: 121.4737,
      radius: 5.0,
    );

    if (mounted) {
      setState(() {
        _isLoading = false;
        if (response.success) {
          _locations = response.data ?? [];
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
              title: Text('洗手间列表'),
              centerTitle: true,
            )
          : AppBar(
              title: const Text('洗手间列表'),
              centerTitle: true,
            ),
      body: Column(
        children: [
          Container(
            color: colorScheme.surface,
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _buildSearchBar(),
                const SizedBox(height: 16),
                _buildFilterChips(),
              ],
            ),
          ),
          Expanded(
            child: _buildLocationList(),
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
              onPressed: _loadLocations,
              child: const Text('重试'),
            ),
          ],
        ),
      );
    }

    if (_locations.isEmpty) {
      return const Center(
        child: Text('暂无数据'),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadLocations,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _locations.length,
        separatorBuilder: (context, index) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          return _buildLocationCard(_locations[index]);
        },
      ),
    );
  }

  Widget _buildLocationCard(Location location) {
    final colorScheme = Theme.of(context).colorScheme;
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
                  Container(
                    width: 120,
                    height: 140,
                    decoration: BoxDecoration(
                      borderRadius:
                          const BorderRadius.horizontal(left: Radius.circular(16)),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          colorScheme.primaryContainer,
                          colorScheme.primary.withOpacity(0.9),
                        ],
                      ),
                    ),
                    child: Icon(
                      Icons.wc,
                      size: 50,
                      color: colorScheme.onPrimaryContainer.withOpacity(0.8),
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
                              if (location.isRecommended)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: colorScheme.tertiaryContainer,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    '推荐',
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: colorScheme.onTertiaryContainer,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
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
                                location.rating.toString(),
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
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Wrap(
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
                              ),
                              if (location.distance != null)
                                Text(
                                  location.distance!,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: colorScheme.onSurfaceVariant,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                            ],
                          ),
                          if (location.status != null) ...[
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Icon(
                                  Icons.circle,
                                  size: 8,
                                  color: location.status == '开放中'
                                      ? colorScheme.primary
                                      : colorScheme.outline,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  location.status!,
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
                    '导航',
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
    );
  }


  Widget _buildSearchBar() {
    final colorScheme = Theme.of(context).colorScheme;
    return SearchBar(
      hintText: '搜索附近的洗手间',
      leading: Icon(
        Icons.search,
        color: colorScheme.onSurfaceVariant,
      ),
      trailing: [
        IconButton(
          icon: Icon(
            Icons.mic,
            color: colorScheme.onSurfaceVariant,
          ),
          onPressed: () {
            // TODO: 实现语音搜索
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

  Widget _buildFilterChips() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _buildFilterChip(
            '离我最近',
            Icons.near_me,
            _selectedFilter == '离我最近',
          ),
          const SizedBox(width: 8),
          _buildFilterChip(
            '评分最高',
            Icons.star,
            _selectedFilter == '评分最高',
          ),
          const SizedBox(width: 8),
          _buildFilterChip(
            '有纸巾',
            Icons.description,
            _selectedFilter == '有纸巾',
          ),
          const SizedBox(width: 8),
          _buildFilterChip(
            '无障碍',
            Icons.accessible,
            _selectedFilter == '无障碍',
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, IconData icon, bool isSelected) {
    final colorScheme = Theme.of(context).colorScheme;
    return FilterChip(
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isSelected)
            Icon(
              Icons.check,
              size: 16,
              color: colorScheme.onSecondaryContainer,
            )
          else
            Icon(
              icon,
              size: 16,
              color: colorScheme.onSurfaceVariant,
            ),
          const SizedBox(width: 4),
          Text(label),
        ],
      ),
      selected: isSelected,
      onSelected: (selected) {
        setState(() {
          _selectedFilter = label;
        });
      },
      backgroundColor: colorScheme.surface,
      selectedColor: colorScheme.secondaryContainer,
      labelStyle: TextStyle(
        color: isSelected ? colorScheme.onSecondaryContainer : colorScheme.onSurfaceVariant,
        fontSize: 14,
      ),
      side: BorderSide(
        color: isSelected ? colorScheme.secondary : colorScheme.outline,
      ),
      showCheckmark: false,
    );
  }

}
