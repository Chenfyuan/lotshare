package com.lotshare.metro.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import java.util.List;

public record FeaturedToiletRequest(
    @NotBlank String name,
    @NotBlank String address,
    String city,
    String province,
    Double latitude,
    Double longitude,
    Double rating,
    String openHours,
    String photoUrl,
    List<String> tags,
    String description,
    @NotNull Double rankScore
) {}
