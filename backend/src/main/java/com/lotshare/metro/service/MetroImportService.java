package com.lotshare.metro.service;

import com.lotshare.metro.domain.City;
import com.lotshare.metro.domain.SubwayLine;
import com.lotshare.metro.domain.SubwayStation;
import com.lotshare.metro.dto.MetroImportRequest;
import com.lotshare.metro.repository.CityRepository;
import com.lotshare.metro.repository.SubwayLineRepository;
import com.lotshare.metro.repository.SubwayStationRepository;
import jakarta.transaction.Transactional;
import java.util.Optional;
import org.springframework.stereotype.Service;

@Service
public class MetroImportService {
  private final CityRepository cityRepository;
  private final SubwayLineRepository lineRepository;
  private final SubwayStationRepository stationRepository;

  /** 构造器注入地铁相关仓库。 */
  public MetroImportService(
      CityRepository cityRepository,
      SubwayLineRepository lineRepository,
      SubwayStationRepository stationRepository
  ) {
    this.cityRepository = cityRepository;
    this.lineRepository = lineRepository;
    this.stationRepository = stationRepository;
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
        station.setHasRestroom(Boolean.TRUE.equals(stationPayload.hasRestroom()));
        station.setRestroomLocation(stationPayload.restroomLocation());
        stationRepository.save(station);
      }
    }
  }
}
