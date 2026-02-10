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

  public CityService(CityRepository cityRepository) {
    this.cityRepository = cityRepository;
  }

  public Page<CityResponse> listCities(Pageable pageable) {
    return cityRepository.findAll(pageable).map(this::toResponse);
  }

  public Optional<CityResponse> getByCode(String code) {
    return cityRepository.findByCode(code).map(this::toResponse);
  }

  public CityResponse create(CityRequest request) {
    City city = new City();
    city.setCode(request.code());
    city.setName(request.name());
    if (request.countryCode() != null && !request.countryCode().isBlank()) {
      city.setCountryCode(request.countryCode());
    }
    return toResponse(cityRepository.save(city));
  }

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

  private CityResponse toResponse(City city) {
    return new CityResponse(city.getId(), city.getCode(), city.getName(), city.getCountryCode());
  }
}
