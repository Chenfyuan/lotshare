package com.lotshare.metro.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;

public record SubwayStationRequest(
    @NotBlank String cityCode,
    @NotBlank String lineCode,
    @NotBlank String code,
    @NotBlank String name,
    @NotNull Integer sequenceIndex,
    @NotNull Double latitude,
    @NotNull Double longitude,
    Boolean hasRestroom,
    String restroomLocation
) {}
