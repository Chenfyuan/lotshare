package com.lotshare.metro.service;

import com.lotshare.metro.domain.FeaturedToilet;
import com.lotshare.metro.dto.FeaturedToiletRequest;
import com.lotshare.metro.dto.FeaturedToiletResponse;
import com.lotshare.metro.repository.FeaturedToiletRepository;

import java.util.Arrays;
import java.util.List;
import java.util.Optional;
import java.util.stream.Collectors;

import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Pageable;
import org.springframework.data.domain.Sort;
import org.springframework.stereotype.Service;

/**
 * 必拉榜业务逻辑：支持筛选、排序、分页与增删改查。
 */
@Service
public class FeaturedToiletService {
    private final FeaturedToiletRepository repository;

    /**
     * 构造器注入榜单仓库。
     */
    public FeaturedToiletService(FeaturedToiletRepository repository) {
        this.repository = repository;
    }

    /**
     * 查询必拉榜列表，支持筛选与分页。
     */
    public Page<FeaturedToiletResponse> list(
            String province,
            String city,
            String keyword,
            Pageable pageable
    ) {
        Pageable sorted = ensureSort(pageable);
        if (keyword != null && !keyword.isBlank()) {
            return repository.findByNameContainingIgnoreCaseOrAddressContainingIgnoreCase(
                    keyword,
                    keyword,
                    sorted
            ).map(this::toResponse);
        }
        if (province != null && !province.isBlank() && city != null && !city.isBlank()) {
            return repository.findByProvinceAndCity(province, city, sorted).map(this::toResponse);
        }
        if (province != null && !province.isBlank()) {
            return repository.findByProvince(province, sorted).map(this::toResponse);
        }
        if (city != null && !city.isBlank()) {
            return repository.findByCity(city, sorted).map(this::toResponse);
        }
        return repository.findAll(sorted).map(this::toResponse);
    }

    /**
     * 查询单条必拉榜详情。
     */
    public Optional<FeaturedToiletResponse> get(Long id) {
        return repository.findById(id).map(this::toResponse);
    }

    /**
     * 新增必拉榜记录。
     */
    public FeaturedToiletResponse create(FeaturedToiletRequest request) {
        FeaturedToilet entity = toEntity(request, new FeaturedToilet());
        return toResponse(repository.save(entity));
    }

    /**
     * 更新必拉榜记录。
     */
    public Optional<FeaturedToiletResponse> update(Long id, FeaturedToiletRequest request) {
        return repository.findById(id).map(entity -> toEntity(request, entity))
                .map(repository::save)
                .map(this::toResponse);
    }

    /**
     * 删除必拉榜记录。
     */
    public boolean delete(Long id) {
        if (!repository.existsById(id)) return false;
        repository.deleteById(id);
        return true;
    }

    /**
     * 将请求 DTO 转为实体并填充字段。
     */
    private FeaturedToilet toEntity(FeaturedToiletRequest request, FeaturedToilet entity) {
        entity.setName(request.name());
        entity.setAddress(request.address());
        entity.setCity(request.city());
        entity.setProvince(request.province());
        entity.setLatitude(request.latitude());
        entity.setLongitude(request.longitude());
        entity.setRating(request.rating());
        entity.setOpenHours(request.openHours());
        entity.setPhotoUrl(request.photoUrl());
        entity.setTags(joinTags(request.tags()));
        entity.setDescription(request.description());
        entity.setRankScore(request.rankScore());
        return entity;
    }

    /**
     * 将实体转换为响应 DTO。
     */
    private FeaturedToiletResponse toResponse(FeaturedToilet entity) {
        return new FeaturedToiletResponse(
                entity.getId(),
                entity.getName(),
                entity.getAddress(),
                entity.getCity(),
                entity.getProvince(),
                entity.getLatitude(),
                entity.getLongitude(),
                entity.getRating(),
                entity.getOpenHours(),
                entity.getPhotoUrl(),
                splitTags(entity.getTags()),
                entity.getDescription(),
                entity.getRankScore(),
                entity.getCreatedAt()
        );
    }

    /**
     * 规范化标签并拼接为字符串存储。
     */
    private String joinTags(List<String> tags) {
        if (tags == null || tags.isEmpty()) return null;
        return tags.stream()
                .map(String::trim)
                .filter(s -> !s.isEmpty())
                .collect(Collectors.joining(","));
    }

    /**
     * 将标签字符串拆分为列表。
     */
    private List<String> splitTags(String tags) {
        if (tags == null || tags.isBlank()) return List.of();
        return Arrays.stream(tags.split(","))
                .map(String::trim)
                .filter(s -> !s.isEmpty())
                .toList();
    }

    /**
     * 如果没有传入排序，使用默认榜单排序策略。
     */
    private Pageable ensureSort(Pageable pageable) {
        if (pageable.getSort().isSorted()) {
            return pageable;
        }
        return PageRequest.of(
                pageable.getPageNumber(),
                pageable.getPageSize(),
                Sort.by(Sort.Order.desc("rankScore"), Sort.Order.desc("rating"), Sort.Order.desc("id"))
        );
    }
}
