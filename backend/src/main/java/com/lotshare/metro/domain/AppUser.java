package com.lotshare.metro.domain;

import jakarta.persistence.*;
import java.time.Instant;
import org.hibernate.annotations.CreationTimestamp;
import org.hibernate.annotations.UpdateTimestamp;

/**
 * 用户实体：用于展示“我的”页所需的基础用户信息与统计。
 */
@Entity
@Table(name = "users", indexes = {
    @Index(name = "idx_users_name", columnList = "name")
})
public class AppUser {
  @Id
  @GeneratedValue(strategy = GenerationType.IDENTITY)
  private Long id;

  @Column(nullable = false, length = 64)
  private String name;

  @Column(name = "avatar_url", length = 512)
  private String avatarUrl;

  @Column(length = 32, nullable = false)
  private String level = "LV.1 探索者";

  @Column(nullable = false)
  private int points = 0;

  @Column(nullable = false)
  private int contributions = 0;

  @Column(nullable = false)
  private int favorites = 0;

  @Column(nullable = false)
  private int reviews = 0;

  @CreationTimestamp
  @Column(name = "created_at", nullable = false, updatable = false)
  private Instant createdAt;

  @UpdateTimestamp
  @Column(name = "updated_at", nullable = false)
  private Instant updatedAt;

  public Long getId() {
    return id;
  }

  public String getName() {
    return name;
  }

  public void setName(String name) {
    this.name = name;
  }

  public String getAvatarUrl() {
    return avatarUrl;
  }

  public void setAvatarUrl(String avatarUrl) {
    this.avatarUrl = avatarUrl;
  }

  public String getLevel() {
    return level;
  }

  public void setLevel(String level) {
    this.level = level;
  }

  public int getPoints() {
    return points;
  }

  public void setPoints(int points) {
    this.points = points;
  }

  public int getContributions() {
    return contributions;
  }

  public void setContributions(int contributions) {
    this.contributions = contributions;
  }

  public int getFavorites() {
    return favorites;
  }

  public void setFavorites(int favorites) {
    this.favorites = favorites;
  }

  public int getReviews() {
    return reviews;
  }

  public void setReviews(int reviews) {
    this.reviews = reviews;
  }

  public Instant getCreatedAt() {
    return createdAt;
  }

  public Instant getUpdatedAt() {
    return updatedAt;
  }
}
