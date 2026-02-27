package com.lotshare.metro.repository;

import com.lotshare.metro.domain.SubwayStation;

import java.util.List;
import java.util.Optional;

import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.EntityGraph;
import org.springframework.data.jpa.repository.JpaRepository;

public interface SubwayStationRepository extends JpaRepository<SubwayStation, Long> {
    /**
     * 分页查询全部站点，并预加载线路与城市，避免懒加载异常。
     */
    @Override
    @EntityGraph(attributePaths = {"line", "line.city"})
    Page<SubwayStation> findAll(Pageable pageable);

    /**
     * 按城市+线路查询站点（不分页）。
     */
    @EntityGraph(attributePaths = {"line", "line.city"})
    List<SubwayStation> findByLineCityCodeAndLineCode(String cityCode, String lineCode);

    /**
     * 按城市+线路分页查询站点。
     */
    @EntityGraph(attributePaths = {"line", "line.city"})
    Page<SubwayStation> findByLineCityCodeAndLineCode(
            String cityCode, String lineCode, Pageable pageable);

    /**
     * 按城市+线路+站点编码查询站点。
     */
    @EntityGraph(attributePaths = {"line", "line.city"})
    Optional<SubwayStation> findByLineCityCodeAndLineCodeAndCode(
            String cityCode, String lineCode, String code);
}
