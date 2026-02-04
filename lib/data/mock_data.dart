import '../models/location.dart';
import '../models/user.dart';

class MockData {
  static final User currentUser = User(
    id: '1',
    name: '张三',
    avatarUrl: null,
    level: 'LV.5 探索者',
    points: 1250,
    stats: UserStats(
      contributions: 23,
      favorites: 45,
      reviews: 18,
    ),
    achievements: [],
  );

  static final List<Location> locations = [
    Location(
      id: '1',
      name: '人民广场公共洗手间',
      address: '黄浦区南京西路128号',
      latitude: 31.2304,
      longitude: 121.4737,
      rating: 4.5,
      reviewCount: 128,
      imageUrl: 'https://via.placeholder.com/400x250',
      facilities: ['有纸巾', '无障碍', '免费'],
      tags: ['无障碍', '150m'],
      status: '开放中',
      distance: '150m',
      isFavorite: true,
      isRecommended: true,
      openingHours: '24小时',
      description: '位于人民广场地铁站附近，设施齐全，环境整洁。',
    ),
    Location(
      id: '2',
      name: 'K11 购物中心洗手间',
      address: '淮海中路300号地下二层',
      latitude: 31.2240,
      longitude: 121.4690,
      rating: 4.9,
      reviewCount: 256,
      imageUrl: 'https://via.placeholder.com/400x250',
      facilities: ['有纸巾', '有热水', '母婴室'],
      tags: ['母婴室', '450m'],
      distance: '450m',
      isFavorite: true,
      isRecommended: false,
      openingHours: '10:00-22:00',
      description: '商场内部洗手间，设施高档，有母婴室。',
    ),
    Location(
      id: '3',
      name: '静安寺地铁站洗手间',
      address: '静安区南京西路1686号',
      latitude: 31.2270,
      longitude: 121.4450,
      rating: 4.2,
      reviewCount: 89,
      imageUrl: 'https://via.placeholder.com/400x250',
      facilities: ['免费', '24小时'],
      tags: ['24小时', '800m'],
      distance: '800m',
      isFavorite: false,
      isRecommended: true,
      openingHours: '24小时',
      description: '地铁站内公共洗手间，免费使用。',
    ),
    Location(
      id: '4',
      name: '南京路步行街公厕',
      address: '黄浦区南京东路558号',
      latitude: 31.2350,
      longitude: 121.4800,
      rating: 3.8,
      reviewCount: 45,
      imageUrl: 'https://via.placeholder.com/400x250',
      facilities: ['免费'],
      tags: ['免费', '1.2km'],
      distance: '1.2km',
      isFavorite: false,
      isRecommended: false,
      openingHours: '06:00-22:00',
      description: '步行街公共洗手间，人流量大。',
    ),
  ];

  static List<Location> get favoriteLocations {
    return locations.where((loc) => loc.isFavorite).toList();
  }

  static List<Location> get recommendedLocations {
    return locations.where((loc) => loc.isRecommended).toList();
  }

  static List<Location> getNearbyLocations({int limit = 10}) {
    return locations.take(limit).toList();
  }

  static Location? getLocationById(String id) {
    try {
      return locations.firstWhere((loc) => loc.id == id);
    } catch (e) {
      return null;
    }
  }
}
