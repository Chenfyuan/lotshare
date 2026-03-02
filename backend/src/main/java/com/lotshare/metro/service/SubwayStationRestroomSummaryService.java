package com.lotshare.metro.service;

import com.lotshare.metro.domain.SubwayStation;
import com.lotshare.metro.domain.SubwayStationRestroom;
import com.lotshare.metro.repository.SubwayStationRepository;
import com.lotshare.metro.repository.SubwayStationRestroomRepository;
import java.util.List;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class SubwayStationRestroomSummaryService {
  private final SubwayStationRepository stationRepository;
  private final SubwayStationRestroomRepository restroomRepository;

  /** 构造器注入站点仓库与厕所仓库。 */
  public SubwayStationRestroomSummaryService(
      SubwayStationRepository stationRepository,
      SubwayStationRestroomRepository restroomRepository
  ) {
    this.stationRepository = stationRepository;
    this.restroomRepository = restroomRepository;
  }

  /** 根据厕所明细回填站点摘要字段。 */
  @Transactional
  public void refreshSummary(SubwayStation station) {
    if (station.getId() == null) {
      return;
    }
    final List<SubwayStationRestroom> availableRestrooms =
        restroomRepository.findPublicVisibleAvailableByStationIdOrderByIdAsc(station.getId());
    station.setHasRestroom(!availableRestrooms.isEmpty());
    station.setRestroomLocation(buildSummaryLocation(availableRestrooms));
    stationRepository.save(station);
  }

  /** 将多个厕所位置聚合成站点摘要，避免只保留第一条导致信息丢失。 */
  private String buildSummaryLocation(List<SubwayStationRestroom> restrooms) {
    if (restrooms.isEmpty()) {
      return null;
    }
    final String summary = restrooms.stream()
        .map(SubwayStationRestroom::getLocationDesc)
        .filter(location -> location != null && !location.isBlank())
        .map(String::trim)
        .distinct()
        .reduce((left, right) -> left + "；" + right)
        .orElse("");
    return summary.isBlank() ? null : summary;
  }
}
