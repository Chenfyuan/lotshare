package com.lotshare.metro.domain;

import jakarta.persistence.*;

@Entity
@Table(name = "subway_stations", indexes = {
    @Index(name = "idx_station_line_code", columnList = "line_id,code", unique = true),
    @Index(name = "idx_station_name", columnList = "name")
})
public class SubwayStation {
  @Id
  @GeneratedValue(strategy = GenerationType.IDENTITY)
  private Long id;

  @Column(nullable = false, length = 32)
  private String code;

  @Column(nullable = false, length = 64)
  private String name;

  @Column(nullable = false)
  private int sequenceIndex;

  @Column(nullable = false)
  private double latitude;

  @Column(nullable = false)
  private double longitude;

  @Column(nullable = false)
  private boolean hasRestroom = false;

  @Column(length = 255)
  private String restroomLocation;

  @ManyToOne(fetch = FetchType.LAZY, optional = false)
  @JoinColumn(name = "line_id", nullable = false)
  private SubwayLine line;

  public Long getId() {
    return id;
  }

  public String getCode() {
    return code;
  }

  public void setCode(String code) {
    this.code = code;
  }

  public String getName() {
    return name;
  }

  public void setName(String name) {
    this.name = name;
  }

  public int getSequenceIndex() {
    return sequenceIndex;
  }

  public void setSequenceIndex(int sequenceIndex) {
    this.sequenceIndex = sequenceIndex;
  }

  public double getLatitude() {
    return latitude;
  }

  public void setLatitude(double latitude) {
    this.latitude = latitude;
  }

  public double getLongitude() {
    return longitude;
  }

  public void setLongitude(double longitude) {
    this.longitude = longitude;
  }

  public boolean isHasRestroom() {
    return hasRestroom;
  }

  public void setHasRestroom(boolean hasRestroom) {
    this.hasRestroom = hasRestroom;
  }

  public String getRestroomLocation() {
    return restroomLocation;
  }

  public void setRestroomLocation(String restroomLocation) {
    this.restroomLocation = restroomLocation;
  }

  public SubwayLine getLine() {
    return line;
  }

  public void setLine(SubwayLine line) {
    this.line = line;
  }
}
