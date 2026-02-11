package com.lotshare.metro.repository;

import com.lotshare.metro.domain.FeaturedToilet;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;

public interface FeaturedToiletRepository extends JpaRepository<FeaturedToilet, Long> {
    /**
     * 按省份查询榜单。
     */
    Page<FeaturedToilet> findByProvince(String province, Pageable pageable);

    /**
     * 按城市查询榜单。
     */
    Page<FeaturedToilet> findByCity(String city, Pageable pageable);

    /**
     * 按省份+城市查询榜单。
     */
    Page<FeaturedToilet> findByProvinceAndCity(String province, String city, Pageable pageable);

    /**
     * 按名称或地址模糊查询榜单。
     */
    Page<FeaturedToilet> findByNameContainingIgnoreCaseOrAddressContainingIgnoreCase(
            String name,
            String address,
            Pageable pageable
    );
}
