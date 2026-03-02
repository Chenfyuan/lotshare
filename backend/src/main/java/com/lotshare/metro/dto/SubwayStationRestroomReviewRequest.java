package com.lotshare.metro.dto;

import jakarta.validation.constraints.NotNull;

/**
 * 地铁站厕所审核请求。
 */
public record SubwayStationRestroomReviewRequest(
    @NotNull Boolean approved,
    String reviewNote
) {}
