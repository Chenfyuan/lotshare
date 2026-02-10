package com.lotshare.metro.dto;

import jakarta.validation.constraints.NotBlank;

public record CityRequest(
    @NotBlank String code,
    @NotBlank String name,
    String countryCode
) {}
