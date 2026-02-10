package com.lotshare.metro.dto;

import java.time.Instant;
import java.util.List;

public record ReviewResponse(
    Long id,
    String locationId,
    String userId,
    String userName,
    String userAvatarUrl,
    double rating,
    String comment,
    List<String> photos,
    Instant createdAt,
    int likeCount,
    boolean isLiked
) {}
