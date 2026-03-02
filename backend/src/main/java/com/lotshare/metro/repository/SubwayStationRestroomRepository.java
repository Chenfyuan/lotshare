package com.lotshare.metro.repository;

import com.lotshare.metro.domain.SubwayStationRestroom;
import java.util.List;
import java.util.Optional;
import org.springframework.data.jpa.repository.EntityGraph;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;

public interface SubwayStationRestroomRepository extends JpaRepository<SubwayStationRestroom, Long> {
  /**
   * 查询某个站点下的厕所列表。
   */
  @EntityGraph(attributePaths = {"station", "station.line", "station.line.city"})
  @Query("""
      select r from SubwayStationRestroom r
      where r.station.line.city.code = :cityCode
        and r.station.line.code = :lineCode
        and r.station.code = :stationCode
        and (r.reviewStatus is null or r.reviewStatus = com.lotshare.metro.domain.SubwayRestroomReviewStatus.APPROVED)
      order by r.id asc
      """)
  List<SubwayStationRestroom> findPublicVisibleByStationLineCityCodeAndStationLineCodeAndStationCodeOrderByIdAsc(
      String cityCode,
      String lineCode,
      String stationCode
  );

  /**
   * 查询某个站点下的单个厕所记录。
   */
  @EntityGraph(attributePaths = {"station", "station.line", "station.line.city"})
  Optional<SubwayStationRestroom> findByIdAndStationLineCityCodeAndStationLineCodeAndStationCode(
      Long id,
      String cityCode,
      String lineCode,
      String stationCode
  );

  /**
   * 查询站点下仍可用的厕所记录，用于回填摘要。
   */
  @Query("""
      select r from SubwayStationRestroom r
      where r.station.id = :stationId
        and r.isAvailable = true
        and (r.reviewStatus is null or r.reviewStatus = com.lotshare.metro.domain.SubwayRestroomReviewStatus.APPROVED)
      order by r.id asc
      """)
  List<SubwayStationRestroom> findPublicVisibleAvailableByStationIdOrderByIdAsc(Long stationId);

  /**
   * 导入前清空某个站点下的厕所数据，避免重复。
   */
  void deleteByStationId(Long stationId);
}
