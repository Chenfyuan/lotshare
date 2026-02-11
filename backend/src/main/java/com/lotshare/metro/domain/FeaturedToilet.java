package com.lotshare.metro.domain;

import jakarta.persistence.*;
import java.time.Instant;
import org.hibernate.annotations.CreationTimestamp;
import org.hibernate.annotations.UpdateTimestamp;

/**
 * 必拉榜公厕实体：用于展示全国精选公厕榜单。
 */
@Entity
@Table(name = "featured_toilets", indexes = {
    @Index(name = "idx_featured_province_city", columnList = "province,city"),
    @Index(name = "idx_featured_rank", columnList = "rank_score")
})
public class FeaturedToilet {
  @Id
  @GeneratedValue(strategy = GenerationType.IDENTITY)
  private Long id;

  @Column(nullable = false, length = 128)
  private String name;

  @Column(nullable = false, length = 256)
  private String address;

  @Column(length = 64)
  private String city;

  @Column(length = 64)
  private String province;

  @Column
  private Double latitude;

  @Column
  private Double longitude;

  @Column
  private Double rating;

  @Column(name = "open_hours", length = 128)
  private String openHours;

  @Column(name = "photo_url", length = 512)
  private String photoUrl;

  @Column(length = 256)
  private String tags;

  @Column(columnDefinition = "TEXT")
  private String description;

  @Column(name = "rank_score")
  private Double rankScore;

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

  public String getAddress() {
    return address;
  }

  public void setAddress(String address) {
    this.address = address;
  }

  public String getCity() {
    return city;
  }

  public void setCity(String city) {
    this.city = city;
  }

  public String getProvince() {
    return province;
  }

  public void setProvince(String province) {
    this.province = province;
  }

  public Double getLatitude() {
    return latitude;
  }

  public void setLatitude(Double latitude) {
    this.latitude = latitude;
  }

  public Double getLongitude() {
    return longitude;
  }

  public void setLongitude(Double longitude) {
    this.longitude = longitude;
  }

  public Double getRating() {
    return rating;
  }

  public void setRating(Double rating) {
    this.rating = rating;
  }

  public String getOpenHours() {
    return openHours;
  }

  public void setOpenHours(String openHours) {
    this.openHours = openHours;
  }

  public String getPhotoUrl() {
    return photoUrl;
  }

  public void setPhotoUrl(String photoUrl) {
    this.photoUrl = photoUrl;
  }

  public String getTags() {
    return tags;
  }

  public void setTags(String tags) {
    this.tags = tags;
  }

  public String getDescription() {
    return description;
  }

  public void setDescription(String description) {
    this.description = description;
  }

  public Double getRankScore() {
    return rankScore;
  }

  public void setRankScore(Double rankScore) {
    this.rankScore = rankScore;
  }

  public Instant getCreatedAt() {
    return createdAt;
  }

  public Instant getUpdatedAt() {
    return updatedAt;
  }
}
