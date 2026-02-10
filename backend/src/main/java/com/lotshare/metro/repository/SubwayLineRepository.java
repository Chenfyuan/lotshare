package com.lotshare.metro.repository;

import com.lotshare.metro.domain.SubwayLine;
import java.util.List;
import java.util.Optional;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.EntityGraph;
import org.springframework.data.jpa.repository.JpaRepository;

public interface SubwayLineRepository extends JpaRepository<SubwayLine, Long> {
  @EntityGraph(attributePaths = "city")
  Page<SubwayLine> findAll(Pageable pageable);

  List<SubwayLine> findByCityCode(String cityCode);

  @EntityGraph(attributePaths = "city")
  Page<SubwayLine> findByCityCode(String cityCode, Pageable pageable);

  @EntityGraph(attributePaths = "city")
  Optional<SubwayLine> findByCityCodeAndCode(String cityCode, String code);
}
