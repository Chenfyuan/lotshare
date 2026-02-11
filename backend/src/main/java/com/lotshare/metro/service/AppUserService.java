package com.lotshare.metro.service;

import com.lotshare.metro.domain.AppUser;
import com.lotshare.metro.domain.UserAchievement;
import com.lotshare.metro.dto.*;
import com.lotshare.metro.repository.AppUserRepository;
import com.lotshare.metro.repository.UserAchievementRepository;

import java.time.Instant;
import java.util.List;
import java.util.Optional;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * 用户业务逻辑：当前用户、统计、成就与积分。
 */
@Service
public class AppUserService {
    private final AppUserRepository userRepository;
    private final UserAchievementRepository achievementRepository;

    /**
     * 构造器注入用户与成就仓库。
     */
    public AppUserService(
            AppUserRepository userRepository,
            UserAchievementRepository achievementRepository
    ) {
        this.userRepository = userRepository;
        this.achievementRepository = achievementRepository;
    }

    /**
     * 获取当前用户信息，不存在则初始化默认用户。
     */
    @Transactional
    public UserResponse getCurrentUser() {
        AppUser user = ensureDefaultUser();
        return toResponse(user);
    }

    /**
     * 根据用户 ID 查询用户信息。
     */
    @Transactional(readOnly = true)
    public Optional<UserResponse> getUser(Long userId) {
        return userRepository.findById(userId).map(this::toResponse);
    }

    /**
     * 更新当前用户信息。
     */
    @Transactional
    public UserResponse updateCurrentUser(UserUpdateRequest request) {
        AppUser user = ensureDefaultUser();
        if (request.name() != null && !request.name().isBlank()) {
            user.setName(request.name());
        }
        if (request.avatarUrl() != null) {
            user.setAvatarUrl(request.avatarUrl());
        }
        return toResponse(userRepository.save(user));
    }

    /**
     * 查询用户统计信息。
     */
    @Transactional(readOnly = true)
    public UserStatsResponse getStats(Long userId) {
        AppUser user = userRepository.findById(userId).orElseThrow();
        return new UserStatsResponse(
                user.getContributions(),
                user.getFavorites(),
                user.getReviews()
        );
    }

    /**
     * 查询用户成就列表。
     */
    @Transactional(readOnly = true)
    public List<AchievementResponse> getAchievements(Long userId) {
        return achievementRepository.findByUserIdOrderByEarnedAtDesc(userId)
                .stream()
                .map(this::toAchievementResponse)
                .toList();
    }

    /**
     * 为用户增加积分，最小为 0。
     */
    @Transactional
    public int addPoints(Long userId, int delta) {
        AppUser user = userRepository.findById(userId).orElseThrow();
        user.setPoints(Math.max(0, user.getPoints() + delta));
        return userRepository.save(user).getPoints();
    }

    /**
     * 若无用户则创建默认用户。
     */
    private AppUser ensureDefaultUser() {
        return userRepository.findAll().stream().findFirst().orElseGet(() -> {
            AppUser user = new AppUser();
            user.setName("张三");
            user.setLevel("LV.5 探索者");
            user.setPoints(1250);
            user.setContributions(23);
            user.setReviews(18);
            user.setFavorites(45);
            AppUser saved = userRepository.save(user);
            seedAchievements(saved);
            return saved;
        });
    }

    /**
     * 初始化默认成就数据。
     */
    private void seedAchievements(AppUser user) {
        if (!achievementRepository.findByUserIdOrderByEarnedAtDesc(user.getId()).isEmpty()) {
            return;
        }
        UserAchievement first = new UserAchievement();
        first.setUser(user);
        first.setTitle("首次贡献");
        first.setDescription("完成第一次地点贡献");
        first.setIconUrl("https://via.placeholder.com/100");
        first.setEarnedAt(Instant.now().minusSeconds(60L * 60 * 24 * 30));

        UserAchievement helper = new UserAchievement();
        helper.setUser(user);
        helper.setTitle("热心助人");
        helper.setDescription("累计贡献10个地点");
        helper.setIconUrl("https://via.placeholder.com/100");
        helper.setEarnedAt(Instant.now().minusSeconds(60L * 60 * 24 * 15));

        UserAchievement reviewer = new UserAchievement();
        reviewer.setUser(user);
        reviewer.setTitle("评论达人");
        reviewer.setDescription("累计发表20条评论");
        reviewer.setIconUrl("https://via.placeholder.com/100");
        reviewer.setEarnedAt(Instant.now().minusSeconds(60L * 60 * 24 * 7));

        achievementRepository.saveAll(List.of(first, helper, reviewer));
    }

    /**
     * 将用户实体转换为响应 DTO。
     */
    private UserResponse toResponse(AppUser user) {
        List<AchievementResponse> achievements = achievementRepository
                .findByUserIdOrderByEarnedAtDesc(user.getId())
                .stream()
                .map(this::toAchievementResponse)
                .toList();

        return new UserResponse(
                user.getId(),
                user.getName(),
                user.getAvatarUrl(),
                user.getLevel(),
                user.getPoints(),
                new UserStatsResponse(
                        user.getContributions(),
                        user.getFavorites(),
                        user.getReviews()
                ),
                achievements
        );
    }

    /**
     * 将成就实体转换为响应 DTO。
     */
    private AchievementResponse toAchievementResponse(UserAchievement achievement) {
        return new AchievementResponse(
                achievement.getId(),
                achievement.getTitle(),
                achievement.getDescription(),
                achievement.getIconUrl(),
                achievement.getEarnedAt()
        );
    }
}
