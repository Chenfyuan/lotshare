package com.lotshare.metro.service;

import com.lotshare.metro.domain.City;
import com.lotshare.metro.domain.SubwayLine;
import com.lotshare.metro.dto.SubwayLineRequest;
import com.lotshare.metro.dto.SubwayLineResponse;
import com.lotshare.metro.repository.CityRepository;
import com.lotshare.metro.repository.SubwayLineRepository;

import java.util.Optional;

import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.stereotype.Service;

@Service
public class SubwayLineService {
    private final SubwayLineRepository lineRepository;
    private final CityRepository cityRepository;

    /**
     * 构造器注入线路与城市仓库。
     */
    public SubwayLineService(SubwayLineRepository lineRepository, CityRepository cityRepository) {
        this.lineRepository = lineRepository;
        this.cityRepository = cityRepository;
    }

    /**
     * 分页查询线路列表，可按城市过滤。
     */
    public Page<SubwayLineResponse> listLines(String cityCode, Pageable pageable) {
        if (cityCode == null || cityCode.isBlank()) {
            return lineRepository.findAll(pageable).map(this::toResponse);
        }
        return lineRepository.findByCityCode(cityCode, pageable).map(this::toResponse);
    }

    /**
     * 查询线路详情。
     */
    public Optional<SubwayLineResponse> getLine(String cityCode, String lineCode) {
        return lineRepository.findByCityCodeAndCode(cityCode, lineCode).map(this::toResponse);
    }

    /**
     * 创建线路。
     */
    public Optional<SubwayLineResponse> create(SubwayLineRequest request) {
        Optional<City> cityOpt = cityRepository.findByCode(request.cityCode());
        if (cityOpt.isEmpty()) return Optional.empty();
        SubwayLine line = new SubwayLine();
        line.setCity(cityOpt.get());
        line.setCode(request.code());
        line.setName(request.name());
        line.setColorHex(request.colorHex());
        return Optional.of(toResponse(lineRepository.save(line)));
    }

    /**
     * 更新线路信息。
     */
    public Optional<SubwayLineResponse> update(
            String cityCode,
            String lineCode,
            SubwayLineRequest request
    ) {
        return lineRepository.findByCityCodeAndCode(cityCode, lineCode).map(line -> {
            line.setName(request.name());
            line.setColorHex(request.colorHex());
            return toResponse(lineRepository.save(line));
        });
    }

    /**
     * 删除线路。
     */
    public boolean delete(String cityCode, String lineCode) {
        return lineRepository.findByCityCodeAndCode(cityCode, lineCode).map(line -> {
            lineRepository.delete(line);
            return true;
        }).orElse(false);
    }

    /**
     * 将实体转换为响应 DTO。
     */
    private SubwayLineResponse toResponse(SubwayLine line) {
        final var city = line.getCity();
        return new SubwayLineResponse(
                line.getId(),
                line.getCode(),
                line.getName(),
                line.getColorHex(),
                city != null ? city.getCode() : null,
                city != null ? city.getName() : null
        );
    }
}
