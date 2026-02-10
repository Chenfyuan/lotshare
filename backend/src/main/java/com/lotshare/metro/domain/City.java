package com.lotshare.metro.domain;

import jakarta.persistence.*;
import java.util.ArrayList;
import java.util.List;

@Entity
@Table(name = "cities", indexes = {
    @Index(name = "idx_cities_code", columnList = "code", unique = true),
    @Index(name = "idx_cities_name", columnList = "name")
})
public class City {
  @Id
  @GeneratedValue(strategy = GenerationType.IDENTITY)
  private Long id;

  @Column(nullable = false, length = 32)
  private String code;

  @Column(nullable = false, length = 64)
  private String name;

  @Column(length = 16)
  private String countryCode = "CN";

  @OneToMany(mappedBy = "city", cascade = CascadeType.ALL, orphanRemoval = true)
  private List<SubwayLine> lines = new ArrayList<>();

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

  public String getCountryCode() {
    return countryCode;
  }

  public void setCountryCode(String countryCode) {
    this.countryCode = countryCode;
  }

  public List<SubwayLine> getLines() {
    return lines;
  }

  public void addLine(SubwayLine line) {
    lines.add(line);
    line.setCity(this);
  }

  public void removeLine(SubwayLine line) {
    lines.remove(line);
    line.setCity(null);
  }
}
