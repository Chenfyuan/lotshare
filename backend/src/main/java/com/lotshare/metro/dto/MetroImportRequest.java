package com.lotshare.metro.dto;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.NotNull;
import java.util.List;

public record MetroImportRequest(
    @NotBlank String cityCode,
    @NotBlank String cityName,
    String countryCode,
    @NotEmpty List<@Valid LinePayload> lines
) {
  public record LinePayload(
      @NotBlank String code,
      @NotBlank String name,
      String colorHex,
      @NotEmpty List<@Valid StationPayload> stations
  ) {}

  public record StationPayload(
      @NotBlank String code,
      @NotBlank String name,
      @NotNull Integer sequenceIndex,
      @NotNull Double latitude,
      @NotNull Double longitude,
      Boolean hasRestroom,
      String restroomLocation,
      List<@Valid RestroomPayload> restrooms
  ) {}

  public record RestroomPayload(
      String zoneTag,
      @NotBlank String locationDesc,
      String note,
      List<String> featureTags,
      Boolean isAvailable
  ) {}
}
