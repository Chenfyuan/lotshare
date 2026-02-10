class User {
  final String id;
  final String name;
  final String? avatarUrl;
  final String level;
  final int points;
  final UserStats stats;
  final List<Achievement> achievements;

  User({
    required this.id,
    required this.name,
    this.avatarUrl,
    required this.level,
    required this.points,
    required this.stats,
    this.achievements = const [],
  });

  factory User.fromJson(Map<String, dynamic> json) {
    final idValue = json['id'];
    final id = idValue == null ? '' : idValue.toString();
    return User(
      id: id,
      name: json['name'] as String,
      avatarUrl: json['avatarUrl'] as String?,
      level: json['level'] as String,
      points: json['points'] as int,
      stats: UserStats.fromJson(json['stats'] as Map<String, dynamic>),
      achievements: (json['achievements'] as List<dynamic>?)
              ?.map((e) => Achievement.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'avatarUrl': avatarUrl,
      'level': level,
      'points': points,
      'stats': stats.toJson(),
      'achievements': achievements.map((e) => e.toJson()).toList(),
    };
  }
}

class UserStats {
  final int contributions;
  final int favorites;
  final int reviews;

  UserStats({
    required this.contributions,
    required this.favorites,
    required this.reviews,
  });

  factory UserStats.fromJson(Map<String, dynamic> json) {
    return UserStats(
      contributions: json['contributions'] as int,
      favorites: json['favorites'] as int,
      reviews: json['reviews'] as int,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'contributions': contributions,
      'favorites': favorites,
      'reviews': reviews,
    };
  }
}

class Achievement {
  final String id;
  final String title;
  final String description;
  final String iconUrl;
  final DateTime earnedAt;

  Achievement({
    required this.id,
    required this.title,
    required this.description,
    required this.iconUrl,
    required this.earnedAt,
  });

  factory Achievement.fromJson(Map<String, dynamic> json) {
    final idValue = json['id'];
    final id = idValue == null ? '' : idValue.toString();
    return Achievement(
      id: id,
      title: json['title'] as String,
      description: json['description'] as String,
      iconUrl: json['iconUrl'] as String,
      earnedAt: DateTime.parse(json['earnedAt'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'iconUrl': iconUrl,
      'earnedAt': earnedAt.toIso8601String(),
    };
  }
}
