package com.lotshare.metro.repository;

import com.lotshare.metro.domain.SubwayStation;
import java.util.List;
import java.util.Optional;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;

public interface SubwayStationRepository extends JpaRepository<SubwayStation, Long> {
  List<SubwayStation> findByLineCityCodeAndLineCode(String cityCode, String lineCode);
  Page<SubwayStation> findByLineCityCodeAndLineCode(
      String cityCode, String lineCode, Pageable pageable);
  Optional<SubwayStation> findByLineCityCodeAndLineCodeAndCode(
      String cityCode, String lineCode, String code);
}
