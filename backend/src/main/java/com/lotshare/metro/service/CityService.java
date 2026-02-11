package com.lotshare.metro.service;

import com.lotshare.metro.domain.City;
import com.lotshare.metro.dto.CityRequest;
import com.lotshare.metro.dto.CityResponse;
import com.lotshare.metro.repository.CityRepository;

import java.util.Optional;

import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.stereotype.Service;

@Service
public class CityService {
    private final CityRepository cityRepository;

    /**
     * 构造器注入城市仓库。
     */
    public CityService(CityRepository cityRepository) {
        this.cityRepository = cityRepository;
    }

    /**
     * 分页查询城市列表。
     */
    public Page<CityResponse> listCities(Pageable pageable) {
        return cityRepository.findAll(pageable).map(this::toResponse);
    }

    /**
     * 根据城市编码查询详情。
     */
    public Optional<CityResponse> getByCode(String code) {
        return cityRepository.findByCode(code).map(this::toResponse);
    }

    /**
     * 创建城市。
     */
    public CityResponse create(CityRequest request) {
        City city = new City();
        city.setCode(request.code());
        city.setName(request.name());
        if (request.countryCode() != null && !request.countryCode().isBlank()) {
            city.setCountryCode(request.countryCode());
        }
        return toResponse(cityRepository.save(city));
    }

    /**
     * 更新城市信息。
     */
    public Optional<CityResponse> update(String code, CityRequest request) {
        return cityRepository.findByCode(code).map(city -> {
            city.setName(request.name());
            if (request.countryCode() != null && !request.countryCode().isBlank()) {
                city.setCountryCode(request.countryCode());
            }
            return toResponse(cityRepository.save(city));
        });
    }

    public boolean delete(String code) {
        return cityRepository.findByCode(code).map(city -> {
            cityRepository.delete(city);
            return true;
        }).orElse(false);
    }

    /**
     * 将实体转换为响应 DTO。
     */
    private CityResponse toResponse(City city) {
        return new CityResponse(city.getId(), city.getCode(), city.getName(), city.getCountryCode());
    }
}
