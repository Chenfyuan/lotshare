package com.lotshare.metro.dto;

public record SubwayStationResponse(
    Long id,
    String code,
    String name,
    int sequenceIndex,
    double latitude,
    double longitude,
    boolean hasRestroom,
    String restroomLocation,
    String lineCode,
    String lineName,
    String cityCode,
    String cityName
) {}
