package com.lotshare.metro.repository;

import com.lotshare.metro.domain.SubwayLine;
import java.util.List;
import java.util.Optional;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;

public interface SubwayLineRepository extends JpaRepository<SubwayLine, Long> {
  List<SubwayLine> findByCityCode(String cityCode);
  Page<SubwayLine> findByCityCode(String cityCode, Pageable pageable);
  Optional<SubwayLine> findByCityCodeAndCode(String cityCode, String code);
}
