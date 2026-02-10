package com.lotshare.metro.dto;

import jakarta.validation.constraints.NotNull;

public record ReviewLikeRequest(@NotNull Boolean liked) {}
