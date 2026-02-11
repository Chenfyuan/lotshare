package com.lotshare.metro.service;

import com.lotshare.metro.domain.Review;
import com.lotshare.metro.dto.ReviewCreateRequest;
import com.lotshare.metro.dto.ReviewLikeRequest;
import com.lotshare.metro.dto.ReviewReportRequest;
import com.lotshare.metro.dto.ReviewResponse;
import com.lotshare.metro.repository.ReviewRepository;
import java.util.List;
import java.util.Optional;
import org.springframework.stereotype.Service;

@Service
public class ReviewService {
  private final ReviewRepository reviewRepository;

  public ReviewService(ReviewRepository reviewRepository) {
    this.reviewRepository = reviewRepository;
  }

  public List<ReviewResponse> listByLocation(String locationId, String sort) {
    List<Review> reviews;
    if ("hot".equalsIgnoreCase(sort)) {
      reviews = reviewRepository.findByLocationIdOrderByLikeCountDesc(locationId);
    } else {
      reviews = reviewRepository.findByLocationIdOrderByCreatedAtDesc(locationId);
    }
    return reviews.stream().map(this::toResponse).toList();
  }

  public List<ReviewResponse> listByUser(String userId) {
    return reviewRepository.findByUserIdOrderByCreatedAtDesc(userId)
        .stream()
        .map(this::toResponse)
        .toList();
  }

  public ReviewResponse create(String locationId, ReviewCreateRequest request) {
    Review review = new Review();
    review.setLocationId(locationId);
    review.setUserId(request.userId());
    review.setUserName(request.userName());
    review.setUserAvatarUrl(request.userAvatarUrl());
    review.setRating(request.rating());
    review.setComment(request.comment());
    if (request.photos() != null) {
      review.setPhotos(request.photos());
    }
    return toResponse(reviewRepository.save(review));
  }

  public Optional<ReviewResponse> toggleLike(Long reviewId, ReviewLikeRequest request) {
    return reviewRepository.findWithPhotosById(reviewId).map(review -> {
      int delta = request.liked() ? 1 : -1;
      review.setLikeCount(Math.max(0, review.getLikeCount() + delta));
      return toResponse(reviewRepository.save(review));
    });
  }

  public Optional<ReviewResponse> report(Long reviewId, ReviewReportRequest request) {
    return reviewRepository.findWithPhotosById(reviewId).map(review -> {
      review.setReportCount(review.getReportCount() + 1);
      return toResponse(reviewRepository.save(review));
    });
  }

  public boolean delete(Long reviewId) {
    if (!reviewRepository.existsById(reviewId)) return false;
    reviewRepository.deleteById(reviewId);
    return true;
  }

  private ReviewResponse toResponse(Review review) {
    return new ReviewResponse(
        review.getId(),
        review.getLocationId(),
        review.getUserId(),
        review.getUserName(),
        review.getUserAvatarUrl(),
        review.getRating(),
        review.getComment(),
        review.getPhotos(),
        review.getCreatedAt(),
        review.getLikeCount(),
        false
    );
  }
}
