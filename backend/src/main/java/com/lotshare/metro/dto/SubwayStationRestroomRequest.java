package com.lotshare.metro.dto;

import jakarta.validation.constraints.NotBlank;
import java.util.List;

public record SubwayStationRestroomRequest(
    String zoneTag,
    @NotBlank String locationDesc,
    String note,
    List<String> featureTags,
    Boolean isAvailable
) {}
