package com.lotshare.metro.domain;

import jakarta.persistence.*;
import java.time.LocalDateTime;

@Entity
@Table(name = "subway_station_restrooms", indexes = {
    @Index(name = "idx_station_restroom_station", columnList = "station_id"),
    @Index(name = "idx_station_restroom_available", columnList = "station_id,is_available")
})
public class SubwayStationRestroom {
  @Id
  @GeneratedValue(strategy = GenerationType.IDENTITY)
  private Long id;

  @ManyToOne(fetch = FetchType.LAZY, optional = false)
  @JoinColumn(name = "station_id", nullable = false)
  private SubwayStation station;

  @Column(length = 64)
  private String zoneTag;

  @Column(nullable = false, length = 255)
  private String locationDesc;

  @Column(length = 500)
  private String note;

  @Column(length = 500)
  private String featureTags;

  @Column(nullable = false)
  private boolean isAvailable = true;

  @Enumerated(EnumType.STRING)
  @Column(length = 16)
  private SubwayRestroomReviewStatus reviewStatus;

  @Column(length = 500)
  private String reviewNote;

  private LocalDateTime reviewedAt;

  @Column(nullable = false)
  private LocalDateTime createdAt;

  @Column(nullable = false)
  private LocalDateTime updatedAt;

  @PrePersist
  public void onCreate() {
    final LocalDateTime now = LocalDateTime.now();
    createdAt = now;
    updatedAt = now;
    if (reviewStatus == null) {
      reviewStatus = SubwayRestroomReviewStatus.PENDING;
    }
  }

  @PreUpdate
  public void onUpdate() {
    updatedAt = LocalDateTime.now();
  }

  public Long getId() {
    return id;
  }

  public SubwayStation getStation() {
    return station;
  }

  public void setStation(SubwayStation station) {
    this.station = station;
  }

  public String getZoneTag() {
    return zoneTag;
  }

  public void setZoneTag(String zoneTag) {
    this.zoneTag = zoneTag;
  }

  public String getLocationDesc() {
    return locationDesc;
  }

  public void setLocationDesc(String locationDesc) {
    this.locationDesc = locationDesc;
  }

  public String getNote() {
    return note;
  }

  public void setNote(String note) {
    this.note = note;
  }

  public String getFeatureTags() {
    return featureTags;
  }

  public void setFeatureTags(String featureTags) {
    this.featureTags = featureTags;
  }

  public boolean isAvailable() {
    return isAvailable;
  }

  public void setAvailable(boolean available) {
    isAvailable = available;
  }

  public LocalDateTime getCreatedAt() {
    return createdAt;
  }

  public LocalDateTime getUpdatedAt() {
    return updatedAt;
  }

  public SubwayRestroomReviewStatus getReviewStatus() {
    return reviewStatus;
  }

  public void setReviewStatus(SubwayRestroomReviewStatus reviewStatus) {
    this.reviewStatus = reviewStatus;
  }

  public String getReviewNote() {
    return reviewNote;
  }

  public void setReviewNote(String reviewNote) {
    this.reviewNote = reviewNote;
  }

  public LocalDateTime getReviewedAt() {
    return reviewedAt;
  }

  public void setReviewedAt(LocalDateTime reviewedAt) {
    this.reviewedAt = reviewedAt;
  }
}
