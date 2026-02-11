package com.lotshare.metro.dto;

import java.time.Instant;
import java.util.List;

public record FeaturedToiletResponse(
    Long id,
    String name,
    String address,
    String city,
    String province,
    Double latitude,
    Double longitude,
    Double rating,
    String openHours,
    String photoUrl,
    List<String> tags,
    String description,
    Double rankScore,
    Instant createdAt
) {}
