package com.lotshare.metro.dto;

import java.time.Instant;

public record AchievementResponse(
    Long id,
    String title,
    String description,
    String iconUrl,
    Instant earnedAt
) {}
