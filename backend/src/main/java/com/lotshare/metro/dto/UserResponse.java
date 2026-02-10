package com.lotshare.metro.dto;

import java.util.List;

public record UserResponse(
    Long id,
    String name,
    String avatarUrl,
    String level,
    int points,
    UserStatsResponse stats,
    List<AchievementResponse> achievements
) {}
