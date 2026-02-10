package com.lotshare.metro.service;

import com.lotshare.metro.domain.SubwayLine;
import com.lotshare.metro.domain.SubwayStation;
import com.lotshare.metro.dto.SubwayStationRequest;
import com.lotshare.metro.dto.SubwayStationResponse;
import com.lotshare.metro.repository.SubwayLineRepository;
import com.lotshare.metro.repository.SubwayStationRepository;
import java.util.Optional;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.stereotype.Service;

@Service
public class SubwayStationService {
  private final SubwayStationRepository stationRepository;
  private final SubwayLineRepository lineRepository;

  public SubwayStationService(
      SubwayStationRepository stationRepository,
      SubwayLineRepository lineRepository
  ) {
    this.stationRepository = stationRepository;
    this.lineRepository = lineRepository;
  }

  public Page<SubwayStationResponse> listStations(
      String cityCode,
      String lineCode,
      Pageable pageable
  ) {
    if (cityCode == null || cityCode.isBlank() || lineCode == null || lineCode.isBlank()) {
      return stationRepository.findAll(pageable).map(this::toResponse);
    }
    return stationRepository
        .findByLineCityCodeAndLineCode(cityCode, lineCode, pageable)
        .map(this::toResponse);
  }

  public Optional<SubwayStationResponse> getStation(
      String cityCode,
      String lineCode,
      String stationCode
  ) {
    return stationRepository.findByLineCityCodeAndLineCodeAndCode(
            cityCode, lineCode, stationCode)
        .map(this::toResponse);
  }

  public Optional<SubwayStationResponse> create(SubwayStationRequest request) {
    Optional<SubwayLine> lineOpt =
        lineRepository.findByCityCodeAndCode(request.cityCode(), request.lineCode());
    if (lineOpt.isEmpty()) return Optional.empty();
    SubwayStation station = new SubwayStation();
    station.setLine(lineOpt.get());
    station.setCode(request.code());
    station.setName(request.name());
    station.setSequenceIndex(request.sequenceIndex());
    station.setLatitude(request.latitude());
    station.setLongitude(request.longitude());
    station.setHasRestroom(Boolean.TRUE.equals(request.hasRestroom()));
    return Optional.of(toResponse(stationRepository.save(station)));
  }

  public Optional<SubwayStationResponse> update(
      String cityCode,
      String lineCode,
      String stationCode,
      SubwayStationRequest request
  ) {
    return stationRepository
        .findByLineCityCodeAndLineCodeAndCode(cityCode, lineCode, stationCode)
        .map(station -> {
          station.setName(request.name());
          station.setSequenceIndex(request.sequenceIndex());
          station.setLatitude(request.latitude());
          station.setLongitude(request.longitude());
          station.setHasRestroom(Boolean.TRUE.equals(request.hasRestroom()));
          return toResponse(stationRepository.save(station));
        });
  }

  public boolean delete(String cityCode, String lineCode, String stationCode) {
    return stationRepository
        .findByLineCityCodeAndLineCodeAndCode(cityCode, lineCode, stationCode)
        .map(station -> {
          stationRepository.delete(station);
          return true;
        })
        .orElse(false);
  }

  private SubwayStationResponse toResponse(SubwayStation station) {
    final var line = station.getLine();
    final var city = line != null ? line.getCity() : null;
    return new SubwayStationResponse(
        station.getId(),
        station.getCode(),
        station.getName(),
        station.getSequenceIndex(),
        station.getLatitude(),
        station.getLongitude(),
        station.isHasRestroom(),
        line != null ? line.getCode() : null,
        line != null ? line.getName() : null,
        city != null ? city.getCode() : null,
        city != null ? city.getName() : null
    );
  }
}
