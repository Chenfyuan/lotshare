package com.lotshare.metro.repository;

import com.lotshare.metro.domain.SubwayLine;

import java.util.List;
import java.util.Optional;

import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.EntityGraph;
import org.springframework.data.jpa.repository.JpaRepository;

public interface SubwayLineRepository extends JpaRepository<SubwayLine, Long> {
    /**
     * 查询线路列表并预加载城市信息。
     */
    @EntityGraph(attributePaths = "city")
    Page<SubwayLine> findAll(Pageable pageable);

    /**
     * 按城市查询线路（不分页）。
     */
    List<SubwayLine> findByCityCode(String cityCode);

    /**
     * 按城市查询线路并预加载城市信息。
     */
    @EntityGraph(attributePaths = "city")
    Page<SubwayLine> findByCityCode(String cityCode, Pageable pageable);

    /**
     * 按城市+线路编码查询线路并预加载城市信息。
     */
    @EntityGraph(attributePaths = "city")
    Optional<SubwayLine> findByCityCodeAndCode(String cityCode, String code);
}
