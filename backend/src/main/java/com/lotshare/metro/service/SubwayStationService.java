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
import org.springframework.transaction.annotation.Transactional;

@Service
public class SubwayStationService {
    private final SubwayStationRepository stationRepository;
    private final SubwayLineRepository lineRepository;

    /**
     * 构造器注入站点与线路仓库。
     */
    public SubwayStationService(
            SubwayStationRepository stationRepository,
            SubwayLineRepository lineRepository
    ) {
        this.stationRepository = stationRepository;
        this.lineRepository = lineRepository;
    }

    /**
     * 分页查询站点列表，可按城市/线路过滤。
     */
    @Transactional(readOnly = true)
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

    /**
     * 查询站点详情。
     */
    @Transactional(readOnly = true)
    public Optional<SubwayStationResponse> getStation(
            String cityCode,
            String lineCode,
            String stationCode
    ) {
        return stationRepository.findByLineCityCodeAndLineCodeAndCode(
                        cityCode, lineCode, stationCode)
                .map(this::toResponse);
    }

    /**
     * 创建站点。
     */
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
        station.setRestroomLocation(request.restroomLocation());
        return Optional.of(toResponse(stationRepository.save(station)));
    }

    /**
     * 更新站点信息。
     */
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
                    station.setRestroomLocation(request.restroomLocation());
                    return toResponse(stationRepository.save(station));
                });
    }

    /**
     * 删除站点。
     */
    public boolean delete(String cityCode, String lineCode, String stationCode) {
        return stationRepository
                .findByLineCityCodeAndLineCodeAndCode(cityCode, lineCode, stationCode)
                .map(station -> {
                    stationRepository.delete(station);
                    return true;
                })
                .orElse(false);
    }

    /**
     * 将实体转换为响应 DTO。
     */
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
                station.getRestroomLocation(),
                line != null ? line.getCode() : null,
                line != null ? line.getName() : null,
                city != null ? city.getCode() : null,
                city != null ? city.getName() : null
        );
    }
}
