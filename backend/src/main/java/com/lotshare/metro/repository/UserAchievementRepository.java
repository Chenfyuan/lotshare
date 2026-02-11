package com.lotshare.metro.repository;

import com.lotshare.metro.domain.UserAchievement;
import java.util.List;
import org.springframework.data.jpa.repository.JpaRepository;

public interface UserAchievementRepository extends JpaRepository<UserAchievement, Long> {
  /** 按用户查询成就列表，按获得时间倒序。 */
  List<UserAchievement> findByUserIdOrderByEarnedAtDesc(Long userId);
}
