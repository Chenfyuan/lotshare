package com.lotshare.metro.domain;

import jakarta.persistence.*;
import java.time.Instant;

/**
 * 用户成就实体：用于展示用户已获得的徽章/成就。
 */
@Entity
@Table(name = "user_achievements", indexes = {
    @Index(name = "idx_achievements_user", columnList = "user_id"),
    @Index(name = "idx_achievements_earned_at", columnList = "earned_at")
})
public class UserAchievement {
  @Id
  @GeneratedValue(strategy = GenerationType.IDENTITY)
  private Long id;

  @ManyToOne(fetch = FetchType.LAZY, optional = false)
  @JoinColumn(name = "user_id", nullable = false)
  private AppUser user;

  @Column(nullable = false, length = 64)
  private String title;

  @Column(nullable = false, length = 256)
  private String description;

  @Column(name = "icon_url", nullable = false, length = 512)
  private String iconUrl;

  @Column(name = "earned_at", nullable = false)
  private Instant earnedAt;

  public Long getId() {
    return id;
  }

  public AppUser getUser() {
    return user;
  }

  public void setUser(AppUser user) {
    this.user = user;
  }

  public String getTitle() {
    return title;
  }

  public void setTitle(String title) {
    this.title = title;
  }

  public String getDescription() {
    return description;
  }

  public void setDescription(String description) {
    this.description = description;
  }

  public String getIconUrl() {
    return iconUrl;
  }

  public void setIconUrl(String iconUrl) {
    this.iconUrl = iconUrl;
  }

  public Instant getEarnedAt() {
    return earnedAt;
  }

  public void setEarnedAt(Instant earnedAt) {
    this.earnedAt = earnedAt;
  }
}
