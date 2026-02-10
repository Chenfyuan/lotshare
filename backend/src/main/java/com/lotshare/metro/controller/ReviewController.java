package com.lotshare.metro.controller;

import com.lotshare.metro.dto.ReviewCreateRequest;
import com.lotshare.metro.dto.ReviewLikeRequest;
import com.lotshare.metro.dto.ReviewReportRequest;
import com.lotshare.metro.dto.ReviewResponse;
import com.lotshare.metro.service.ReviewService;
import jakarta.validation.Valid;
import java.util.List;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/v1")
public class ReviewController {
  private final ReviewService reviewService;

  public ReviewController(ReviewService reviewService) {
    this.reviewService = reviewService;
  }

  @GetMapping("/locations/{locationId}/reviews")
  public List<ReviewResponse> listByLocation(
      @PathVariable String locationId,
      @RequestParam(value = "sort", required = false, defaultValue = "latest") String sort
  ) {
    return reviewService.listByLocation(locationId, sort);
  }

  @PostMapping("/locations/{locationId}/reviews")
  public ResponseEntity<ReviewResponse> create(
      @PathVariable String locationId,
      @Valid @RequestBody ReviewCreateRequest request
  ) {
    return ResponseEntity.status(HttpStatus.CREATED).body(reviewService.create(locationId, request));
  }

  @PostMapping("/reviews/{reviewId}/like")
  public ResponseEntity<ReviewResponse> toggleLike(
      @PathVariable Long reviewId,
      @Valid @RequestBody ReviewLikeRequest request
  ) {
    return reviewService.toggleLike(reviewId, request)
        .map(ResponseEntity::ok)
        .orElseGet(() -> ResponseEntity.notFound().build());
  }

  @PostMapping("/reviews/{reviewId}/report")
  public ResponseEntity<ReviewResponse> report(
      @PathVariable Long reviewId,
      @RequestBody ReviewReportRequest request
  ) {
    return reviewService.report(reviewId, request)
        .map(ResponseEntity::ok)
        .orElseGet(() -> ResponseEntity.notFound().build());
  }

  @DeleteMapping("/reviews/{reviewId}")
  public ResponseEntity<Void> delete(@PathVariable Long reviewId) {
    return reviewService.delete(reviewId)
        ? ResponseEntity.noContent().build()
        : ResponseEntity.notFound().build();
  }

  @GetMapping("/users/{userId}/reviews")
  public List<ReviewResponse> listByUser(@PathVariable String userId) {
    return reviewService.listByUser(userId);
  }
}
