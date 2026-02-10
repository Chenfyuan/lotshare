package com.lotshare.metro.repository;

import com.lotshare.metro.domain.UserAchievement;
import java.util.List;
import org.springframework.data.jpa.repository.JpaRepository;

public interface UserAchievementRepository extends JpaRepository<UserAchievement, Long> {
  List<UserAchievement> findByUserIdOrderByEarnedAtDesc(Long userId);
}
