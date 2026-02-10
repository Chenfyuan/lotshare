package com.lotshare.metro.domain;

import jakarta.persistence.*;
import java.util.ArrayList;
import java.util.List;

@Entity
@Table(name = "subway_lines", indexes = {
    @Index(name = "idx_lines_city_code", columnList = "city_id,code", unique = true),
    @Index(name = "idx_lines_name", columnList = "name")
})
public class SubwayLine {
  @Id
  @GeneratedValue(strategy = GenerationType.IDENTITY)
  private Long id;

  @Column(nullable = false, length = 32)
  private String code;

  @Column(nullable = false, length = 64)
  private String name;

  @Column(length = 16)
  private String colorHex;

  @ManyToOne(fetch = FetchType.LAZY, optional = false)
  @JoinColumn(name = "city_id", nullable = false)
  private City city;

  @OneToMany(mappedBy = "line", cascade = CascadeType.ALL, orphanRemoval = true)
  @OrderBy("sequenceIndex ASC")
  private List<SubwayStation> stations = new ArrayList<>();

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

  public String getColorHex() {
    return colorHex;
  }

  public void setColorHex(String colorHex) {
    this.colorHex = colorHex;
  }

  public City getCity() {
    return city;
  }

  public void setCity(City city) {
    this.city = city;
  }

  public List<SubwayStation> getStations() {
    return stations;
  }

  public void addStation(SubwayStation station) {
    stations.add(station);
    station.setLine(this);
  }

  public void removeStation(SubwayStation station) {
    stations.remove(station);
    station.setLine(null);
  }
}
