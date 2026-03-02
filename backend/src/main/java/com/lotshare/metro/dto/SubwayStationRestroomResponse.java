package com.lotshare.metro.dto;

import java.time.LocalDateTime;
import java.util.List;

public record SubwayStationRestroomResponse(
    Long id,
    Long stationId,
    String stationCode,
    String stationName,
    String lineCode,
    String lineName,
    String cityCode,
    String cityName,
    String zoneTag,
    String locationDesc,
    String note,
    List<String> featureTags,
    boolean isAvailable,
    String reviewStatus,
    String reviewNote,
    LocalDateTime reviewedAt,
    LocalDateTime createdAt,
    LocalDateTime updatedAt
) {}
