package com.lotshare.metro.dto;

public record SubwayLineResponse(
    Long id,
    String code,
    String name,
    String colorHex,
    String cityCode,
    String cityName
) {}
