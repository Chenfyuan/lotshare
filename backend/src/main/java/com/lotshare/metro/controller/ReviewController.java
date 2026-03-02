package com.lotshare.metro.controller;

import com.lotshare.metro.dto.ReviewCreateRequest;
import com.lotshare.metro.dto.ReviewCountResponse;
import com.lotshare.metro.dto.ReviewLikeRequest;
import com.lotshare.metro.dto.ReviewReportRequest;
import com.lotshare.metro.dto.ReviewResponse;
import com.lotshare.metro.dto.ReviewUpdateRequest;
import com.lotshare.metro.service.ReviewService;
import jakarta.validation.Valid;

import java.util.List;

import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

/**
 * 评论接口：提供评论列表、创建、点赞、举报、删除等能力。
 */
@RestController
@RequestMapping("/api/v1")
public class ReviewController {
    private final ReviewService reviewService;

    /**
     * 构造器注入评论服务。
     */
    public ReviewController(ReviewService reviewService) {
        this.reviewService = reviewService;
    }

    /**
     * 按地点查询评论列表，支持排序。
     */
    @GetMapping("/locations/{locationId}/reviews")
    public List<ReviewResponse> listByLocation(
            @PathVariable String locationId,
            @RequestParam(value = "sort", required = false, defaultValue = "latest") String sort
    ) {
        return reviewService.listByLocation(locationId, sort);
    }

    /**
     * 按地点批量返回评论数量，供列表卡片做轻量展示。
     */
    @GetMapping("/reviews/counts")
    public List<ReviewCountResponse> countByLocations(
            @RequestParam("locationIds") List<String> locationIds
    ) {
        return reviewService.countByLocations(locationIds);
    }

    /**
     * 为指定地点创建评论。
     */
    @PostMapping("/locations/{locationId}/reviews")
    public ResponseEntity<ReviewResponse> create(
            @PathVariable String locationId,
            @Valid @RequestBody ReviewCreateRequest request
    ) {
        return ResponseEntity.status(HttpStatus.CREATED).body(reviewService.create(locationId, request));
    }

    /**
     * 点赞或取消点赞指定评论。
     */
    @PostMapping("/reviews/{reviewId}/like")
    public ResponseEntity<ReviewResponse> toggleLike(
            @PathVariable Long reviewId,
            @Valid @RequestBody ReviewLikeRequest request
    ) {
        return reviewService.toggleLike(reviewId, request)
                .map(ResponseEntity::ok)
                .orElseGet(() -> ResponseEntity.notFound().build());
    }

    /**
     * 举报指定评论。
     */
    @PostMapping("/reviews/{reviewId}/report")
    public ResponseEntity<ReviewResponse> report(
            @PathVariable Long reviewId,
            @RequestBody ReviewReportRequest request
    ) {
        return reviewService.report(reviewId, request)
                .map(ResponseEntity::ok)
                .orElseGet(() -> ResponseEntity.notFound().build());
    }

    /**
     * 修改指定评论（仅作者可修改）。
     */
    @PatchMapping("/reviews/{reviewId}")
    public ResponseEntity<ReviewResponse> update(
            @PathVariable Long reviewId,
            @Valid @RequestBody ReviewUpdateRequest request
    ) {
        return reviewService.update(reviewId, request)
                .map(ResponseEntity::ok)
                .orElseGet(() -> ResponseEntity.notFound().build());
    }

    /**
     * 删除指定评论。
     */
    @DeleteMapping("/reviews/{reviewId}")
    public ResponseEntity<Void> delete(
            @PathVariable Long reviewId,
            @RequestParam(value = "userId", required = false) String userId
    ) {
        return reviewService.delete(reviewId, userId)
                ? ResponseEntity.noContent().build()
                : ResponseEntity.notFound().build();
    }

    /**
     * 按用户查询评论列表。
     */
    @GetMapping("/users/{userId}/reviews")
    public List<ReviewResponse> listByUser(@PathVariable String userId) {
        return reviewService.listByUser(userId);
    }
}
