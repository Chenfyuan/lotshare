package com.lotshare.metro.service;

import com.lotshare.metro.domain.Review;
import com.lotshare.metro.dto.ReviewCreateRequest;
import com.lotshare.metro.dto.ReviewCountResponse;
import com.lotshare.metro.dto.ReviewLikeRequest;
import com.lotshare.metro.dto.ReviewReportRequest;
import com.lotshare.metro.dto.ReviewResponse;
import com.lotshare.metro.dto.ReviewUpdateRequest;
import com.lotshare.metro.repository.ReviewRepository;

import java.util.List;
import java.util.Optional;

import org.springframework.stereotype.Service;

/**
 * 评论业务逻辑：支持列表、创建、点赞、举报、删除。
 */
@Service
public class ReviewService {
    private final ReviewRepository reviewRepository;

    /**
     * 构造器注入评论仓库。
     */
    public ReviewService(ReviewRepository reviewRepository) {
        this.reviewRepository = reviewRepository;
    }

    /**
     * 按地点查询评论列表，并按排序策略返回。
     */
    public List<ReviewResponse> listByLocation(String locationId, String sort) {
        List<Review> reviews;
        if ("hot".equalsIgnoreCase(sort)) {
            reviews = reviewRepository.findByLocationIdOrderByLikeCountDesc(locationId);
        } else {
            reviews = reviewRepository.findByLocationIdOrderByCreatedAtDesc(locationId);
        }
        return reviews.stream().map(this::toResponse).toList();
    }

    /**
     * 按用户查询评论列表。
     */
    public List<ReviewResponse> listByUser(String userId) {
        return reviewRepository.findByUserIdOrderByCreatedAtDesc(userId)
                .stream()
                .map(this::toResponse)
                .toList();
    }

    /**
     * 按地点批量统计评论数量。
     */
    public List<ReviewCountResponse> countByLocations(List<String> locationIds) {
        if (locationIds == null || locationIds.isEmpty()) {
            return List.of();
        }
        return reviewRepository.countByLocationIds(
                locationIds.stream()
                        .filter(id -> id != null && !id.isBlank())
                        .distinct()
                        .toList()
        );
    }

    /**
     * 创建评论记录。
     */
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

    /**
     * 点赞或取消点赞评论。
     */
    public Optional<ReviewResponse> toggleLike(Long reviewId, ReviewLikeRequest request) {
        return reviewRepository.findWithPhotosById(reviewId).map(review -> {
            int delta = request.liked() ? 1 : -1;
            review.setLikeCount(Math.max(0, review.getLikeCount() + delta));
            return toResponse(reviewRepository.save(review));
        });
    }

    /**
     * 举报评论。
     */
    public Optional<ReviewResponse> report(Long reviewId, ReviewReportRequest request) {
        return reviewRepository.findWithPhotosById(reviewId).map(review -> {
            review.setReportCount(review.getReportCount() + 1);
            return toResponse(reviewRepository.save(review));
        });
    }

    /**
     * 修改评论（仅允许作者本人）。
     */
    public Optional<ReviewResponse> update(Long reviewId, ReviewUpdateRequest request) {
        return reviewRepository.findWithPhotosByIdAndUserId(reviewId, request.userId())
                .map(review -> {
                    review.setRating(request.rating());
                    review.setComment(request.comment());
                    review.setPhotos(request.photos() == null ? List.of() : request.photos());
                    return toResponse(reviewRepository.save(review));
                });
    }

    /**
     * 删除评论。
     */
    public boolean delete(Long reviewId, String userId) {
        Optional<Review> reviewOptional = reviewRepository.findWithPhotosById(reviewId);
        if (reviewOptional.isEmpty()) return false;
        Review review = reviewOptional.get();
        if (userId != null && !userId.isBlank() && !userId.equals(review.getUserId())) {
            return false;
        }
        reviewRepository.delete(review);
        return true;
    }

    /**
     * 将评论实体转换为响应 DTO。
     */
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
