package com.lotshare.metro.domain;

import jakarta.persistence.*;
import java.time.Instant;
import java.util.ArrayList;
import java.util.List;
import org.hibernate.annotations.CreationTimestamp;
import org.hibernate.annotations.UpdateTimestamp;

/**
 * 评论实体：用于保存用户对厕所地点的评价信息。
 */
@Entity
@Table(name = "reviews", indexes = {
    @Index(name = "idx_reviews_location", columnList = "location_id"),
    @Index(name = "idx_reviews_user", columnList = "user_id"),
    @Index(name = "idx_reviews_created_at", columnList = "created_at")
})
public class Review {
  @Id
  @GeneratedValue(strategy = GenerationType.IDENTITY)
  private Long id;

  @Column(name = "location_id", nullable = false, length = 64)
  private String locationId;

  @Column(name = "user_id", nullable = false, length = 64)
  private String userId;

  @Column(name = "user_name", nullable = false, length = 64)
  private String userName;

  @Column(name = "user_avatar_url", length = 512)
  private String userAvatarUrl;

  @Column(nullable = false)
  private double rating;

  @Column(columnDefinition = "TEXT")
  private String comment;

  @ElementCollection
  @CollectionTable(
      name = "review_photos",
      joinColumns = @JoinColumn(name = "review_id")
  )
  @OrderColumn(name = "position")
  @Column(name = "url", length = 512)
  private List<String> photos = new ArrayList<>();

  @Column(name = "like_count", nullable = false)
  private int likeCount = 0;

  @Column(name = "report_count", nullable = false)
  private int reportCount = 0;

  @CreationTimestamp
  @Column(name = "created_at", nullable = false, updatable = false)
  private Instant createdAt;

  @UpdateTimestamp
  @Column(name = "updated_at", nullable = false)
  private Instant updatedAt;

  public Long getId() {
    return id;
  }

  public String getLocationId() {
    return locationId;
  }

  public void setLocationId(String locationId) {
    this.locationId = locationId;
  }

  public String getUserId() {
    return userId;
  }

  public void setUserId(String userId) {
    this.userId = userId;
  }

  public String getUserName() {
    return userName;
  }

  public void setUserName(String userName) {
    this.userName = userName;
  }

  public String getUserAvatarUrl() {
    return userAvatarUrl;
  }

  public void setUserAvatarUrl(String userAvatarUrl) {
    this.userAvatarUrl = userAvatarUrl;
  }

  public double getRating() {
    return rating;
  }

  public void setRating(double rating) {
    this.rating = rating;
  }

  public String getComment() {
    return comment;
  }

  public void setComment(String comment) {
    this.comment = comment;
  }

  public List<String> getPhotos() {
    return photos;
  }

  public void setPhotos(List<String> photos) {
    this.photos = photos;
  }

  public int getLikeCount() {
    return likeCount;
  }

  public void setLikeCount(int likeCount) {
    this.likeCount = likeCount;
  }

  public int getReportCount() {
    return reportCount;
  }

  public void setReportCount(int reportCount) {
    this.reportCount = reportCount;
  }

  public Instant getCreatedAt() {
    return createdAt;
  }

  public Instant getUpdatedAt() {
    return updatedAt;
  }
}
