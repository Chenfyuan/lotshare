package com.lotshare.metro.dto;

/**
 * 评论数量聚合响应：用于按地点批量返回评论总数。
 */
public record ReviewCountResponse(
    String locationId,
    long count
) {}
