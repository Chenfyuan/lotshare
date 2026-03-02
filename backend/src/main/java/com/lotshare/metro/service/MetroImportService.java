package com.lotshare.metro.service;

import com.lotshare.metro.domain.City;
import com.lotshare.metro.domain.SubwayLine;
import com.lotshare.metro.domain.SubwayRestroomReviewStatus;
import com.lotshare.metro.domain.SubwayStation;
import com.lotshare.metro.domain.SubwayStationRestroom;
import java.time.LocalDateTime;
import com.lotshare.metro.dto.MetroImportRequest;
import com.lotshare.metro.repository.CityRepository;
import com.lotshare.metro.repository.SubwayLineRepository;
import com.lotshare.metro.repository.SubwayStationRepository;
import com.lotshare.metro.repository.SubwayStationRestroomRepository;
import jakarta.transaction.Transactional;
import java.util.List;
import java.util.Optional;
import java.util.stream.Collectors;
import org.springframework.stereotype.Service;

@Service
public class MetroImportService {
  private final CityRepository cityRepository;
  private final SubwayLineRepository lineRepository;
  private final SubwayStationRepository stationRepository;
  private final SubwayStationRestroomRepository restroomRepository;
  private final SubwayStationRestroomSummaryService summaryService;

  /** 构造器注入地铁相关仓库。 */
  public MetroImportService(
      CityRepository cityRepository,
      SubwayLineRepository lineRepository,
      SubwayStationRepository stationRepository,
      SubwayStationRestroomRepository restroomRepository,
      SubwayStationRestroomSummaryService summaryService
  ) {
    this.cityRepository = cityRepository;
    this.lineRepository = lineRepository;
    this.stationRepository = stationRepository;
    this.restroomRepository = restroomRepository;
    this.summaryService = summaryService;
  }

  /** 导入城市、线路与站点数据（整批事务）。 */
  @Transactional
  public void importMetro(MetroImportRequest request) {
    City city = cityRepository.findByCode(request.cityCode())
        .orElseGet(City::new);
    city.setCode(request.cityCode());
    city.setName(request.cityName());
    if (request.countryCode() != null && !request.countryCode().isBlank()) {
      city.setCountryCode(request.countryCode());
    }
    city = cityRepository.save(city);

    for (MetroImportRequest.LinePayload linePayload : request.lines()) {
      Optional<SubwayLine> existingLine =
          lineRepository.findByCityCodeAndCode(request.cityCode(), linePayload.code());
      SubwayLine line = existingLine.orElseGet(SubwayLine::new);
      line.setCity(city);
      line.setCode(linePayload.code());
      line.setName(linePayload.name());
      line.setColorHex(linePayload.colorHex());
      line = lineRepository.save(line);

      for (MetroImportRequest.StationPayload stationPayload : linePayload.stations()) {
        Optional<SubwayStation> existingStation = stationRepository
            .findByLineCityCodeAndLineCodeAndCode(
                request.cityCode(),
                linePayload.code(),
                stationPayload.code()
            );
        SubwayStation station = existingStation.orElseGet(SubwayStation::new);
        station.setLine(line);
        station.setCode(stationPayload.code());
        station.setName(stationPayload.name());
        station.setSequenceIndex(stationPayload.sequenceIndex());
        station.setLatitude(stationPayload.latitude());
        station.setLongitude(stationPayload.longitude());
        station.setHasRestroom(false);
        station.setRestroomLocation(null);
        station = stationRepository.save(station);

        restroomRepository.deleteByStationId(station.getId());
        importRestrooms(station, stationPayload);
        summaryService.refreshSummary(station);
      }
    }
  }

  /** 导入某个站点下的厕所列表，并兼容旧的摘要字段。 */
  private void importRestrooms(
      SubwayStation station,
      MetroImportRequest.StationPayload stationPayload
  ) {
    if (stationPayload.restrooms() != null && !stationPayload.restrooms().isEmpty()) {
      for (MetroImportRequest.RestroomPayload restroomPayload : stationPayload.restrooms()) {
        restroomRepository.save(toRestroomEntity(station, restroomPayload));
      }
      return;
    }

    if (Boolean.TRUE.equals(stationPayload.hasRestroom())
        && stationPayload.restroomLocation() != null
        && !stationPayload.restroomLocation().isBlank()) {
      SubwayStationRestroom restroom = new SubwayStationRestroom();
      restroom.setStation(station);
      restroom.setLocationDesc(stationPayload.restroomLocation().trim());
      restroom.setAvailable(true);
      restroom.setReviewStatus(SubwayRestroomReviewStatus.APPROVED);
      restroom.setReviewedAt(LocalDateTime.now());
      restroomRepository.save(restroom);
    }
  }

  /** 将导入 DTO 转换为厕所实体。 */
  private SubwayStationRestroom toRestroomEntity(
      SubwayStation station,
      MetroImportRequest.RestroomPayload restroomPayload
  ) {
    SubwayStationRestroom restroom = new SubwayStationRestroom();
    restroom.setStation(station);
    restroom.setZoneTag(normalizeText(restroomPayload.zoneTag()));
    restroom.setLocationDesc(restroomPayload.locationDesc().trim());
    restroom.setNote(normalizeText(restroomPayload.note()));
    restroom.setFeatureTags(joinTags(restroomPayload.featureTags()));
    restroom.setAvailable(restroomPayload.isAvailable() == null || restroomPayload.isAvailable());
    restroom.setReviewStatus(SubwayRestroomReviewStatus.APPROVED);
    restroom.setReviewedAt(LocalDateTime.now());
    return restroom;
  }

  /** 清洗普通文本字段。 */
  private String normalizeText(String value) {
    if (value == null) {
      return null;
    }
    String trimmed = value.trim();
    return trimmed.isEmpty() ? null : trimmed;
  }

  /** 将标签列表压平成逗号分隔字符串。 */
  private String joinTags(List<String> tags) {
    if (tags == null || tags.isEmpty()) {
      return null;
    }
    String joined = tags.stream()
        .filter(tag -> tag != null && !tag.isBlank())
        .map(String::trim)
        .distinct()
        .collect(Collectors.joining(","));
    return joined.isBlank() ? null : joined;
  }
}
