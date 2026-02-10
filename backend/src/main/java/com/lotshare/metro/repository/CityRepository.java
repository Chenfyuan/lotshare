package com.lotshare.metro.repository;

import com.lotshare.metro.domain.City;
import java.util.Optional;
import org.springframework.data.jpa.repository.JpaRepository;

public interface CityRepository extends JpaRepository<City, Long> {
  Optional<City> findByCode(String code);
}
