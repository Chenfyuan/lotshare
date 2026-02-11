package com.lotshare.metro.repository;

import com.lotshare.metro.domain.Review;
import java.util.List;
import java.util.Optional;

import org.springframework.data.jpa.repository.EntityGraph;
import org.springframework.data.jpa.repository.JpaRepository;

public interface ReviewRepository extends JpaRepository<Review, Long> {
  @EntityGraph(attributePaths = "photos")
  List<Review> findByLocationIdOrderByCreatedAtDesc(String locationId);

  @EntityGraph(attributePaths = "photos")
  List<Review> findByLocationIdOrderByLikeCountDesc(String locationId);

  @EntityGraph(attributePaths = "photos")
  List<Review> findByUserIdOrderByCreatedAtDesc(String userId);

  @EntityGraph(attributePaths = "photos")
  Optional<Review> findWithPhotosById(Long id);
}
