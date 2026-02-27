package com.lotshare.metro.dto;

import jakarta.validation.constraints.DecimalMax;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import java.util.List;

/**
 * 评论更新请求：仅允许评论作者修改评分、内容与图片。
 */
public record ReviewUpdateRequest(
    @NotBlank String userId,
    @NotNull @DecimalMin("1.0") @DecimalMax("5.0") Double rating,
    String comment,
    List<String> photos
) {}
