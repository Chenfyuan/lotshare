package com.lotshare.metro.dto;

public record UserStatsResponse(
    int contributions,
    int favorites,
    int reviews
) {}
