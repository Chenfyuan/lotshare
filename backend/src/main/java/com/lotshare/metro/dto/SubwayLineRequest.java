package com.lotshare.metro.dto;

import jakarta.validation.constraints.NotBlank;

public record SubwayLineRequest(
    @NotBlank String cityCode,
    @NotBlank String code,
    @NotBlank String name,
    String colorHex
) {}
