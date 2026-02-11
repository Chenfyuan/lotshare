package com.lotshare.metro.repository;

import com.lotshare.metro.domain.FeaturedToilet;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;

public interface FeaturedToiletRepository extends JpaRepository<FeaturedToilet, Long> {
  Page<FeaturedToilet> findByProvince(String province, Pageable pageable);
  Page<FeaturedToilet> findByCity(String city, Pageable pageable);
  Page<FeaturedToilet> findByProvinceAndCity(String province, String city, Pageable pageable);
  Page<FeaturedToilet> findByNameContainingIgnoreCaseOrAddressContainingIgnoreCase(
      String name,
      String address,
      Pageable pageable
  );
}
