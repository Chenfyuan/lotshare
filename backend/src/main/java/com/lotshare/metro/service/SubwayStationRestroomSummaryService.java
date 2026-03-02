package com.lotshare.metro.service;

import com.lotshare.metro.domain.SubwayStation;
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
    final List<com.lotshare.metro.domain.SubwayStationRestroom> availableRestrooms =
        restroomRepository.findByStationIdAndIsAvailableTrueOrderByIdAsc(station.getId());
    station.setHasRestroom(!availableRestrooms.isEmpty());
    station.setRestroomLocation(
        availableRestrooms.isEmpty() ? null : availableRestrooms.get(0).getLocationDesc()
    );
    stationRepository.save(station);
  }
}
