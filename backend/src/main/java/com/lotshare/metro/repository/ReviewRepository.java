package com.lotshare.metro.repository;

import com.lotshare.metro.domain.Review;
import java.util.List;
import org.springframework.data.jpa.repository.JpaRepository;

public interface ReviewRepository extends JpaRepository<Review, Long> {
  List<Review> findByLocationIdOrderByCreatedAtDesc(String locationId);
  List<Review> findByLocationIdOrderByLikeCountDesc(String locationId);
  List<Review> findByUserIdOrderByCreatedAtDesc(String userId);
}
