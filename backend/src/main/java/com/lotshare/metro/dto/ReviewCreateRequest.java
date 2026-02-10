package com.lotshare.metro.dto;

import jakarta.validation.constraints.DecimalMax;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import java.util.List;

public record ReviewCreateRequest(
    @NotBlank String userId,
    @NotBlank String userName,
    String userAvatarUrl,
    @NotNull @DecimalMin("1.0") @DecimalMax("5.0") Double rating,
    String comment,
    List<String> photos
) {}
