package com.lotshare.metro.repository;

import com.lotshare.metro.domain.Review;
import com.lotshare.metro.dto.ReviewCountResponse;

import java.util.List;
import java.util.Optional;

import org.springframework.data.jpa.repository.EntityGraph;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;

public interface ReviewRepository extends JpaRepository<Review, Long> {
    /**
     * 按地点查询评论，按创建时间倒序。
     */
    @EntityGraph(attributePaths = "photos")
    List<Review> findByLocationIdOrderByCreatedAtDesc(String locationId);

    /**
     * 按地点查询评论，按点赞数倒序。
     */
    @EntityGraph(attributePaths = "photos")
    List<Review> findByLocationIdOrderByLikeCountDesc(String locationId);

    /**
     * 按用户查询评论，按创建时间倒序。
     */
    @EntityGraph(attributePaths = "photos")
    List<Review> findByUserIdOrderByCreatedAtDesc(String userId);

    /**
     * 按地点批量统计评论数量。
     */
    @Query("""
        select new com.lotshare.metro.dto.ReviewCountResponse(r.locationId, count(r))
        from Review r
        where r.locationId in :locationIds
        group by r.locationId
        """)
    List<ReviewCountResponse> countByLocationIds(List<String> locationIds);

    /**
     * 查询评论并立即加载图片列表。
     */
    @EntityGraph(attributePaths = "photos")
    Optional<Review> findWithPhotosById(Long id);

    /**
     * 按评论 ID + 用户 ID 查询评论并加载图片列表（用于作者操作校验）。
     */
    @EntityGraph(attributePaths = "photos")
    Optional<Review> findWithPhotosByIdAndUserId(Long id, String userId);
}
