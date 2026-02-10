package com.lotshare.metro.dto;

import jakarta.validation.constraints.NotNull;

public record AddPointsRequest(@NotNull Integer delta) {}
