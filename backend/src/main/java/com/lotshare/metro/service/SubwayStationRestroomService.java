package com.lotshare.metro.service;

import com.lotshare.metro.domain.SubwayStation;
import com.lotshare.metro.domain.SubwayRestroomReviewStatus;
import com.lotshare.metro.domain.SubwayStationRestroom;
import com.lotshare.metro.dto.SubwayStationRestroomReviewRequest;
import com.lotshare.metro.dto.SubwayStationRestroomRequest;
import com.lotshare.metro.dto.SubwayStationRestroomResponse;
import java.time.LocalDateTime;
import com.lotshare.metro.repository.SubwayStationRepository;
import com.lotshare.metro.repository.SubwayStationRestroomRepository;
import java.util.Arrays;
import java.util.Collections;
import java.util.List;
import java.util.Optional;
import java.util.stream.Collectors;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class SubwayStationRestroomService {
  private final SubwayStationRepository stationRepository;
  private final SubwayStationRestroomRepository restroomRepository;
  private final SubwayStationRestroomSummaryService summaryService;

  /** 构造器注入站点、厕所仓库与摘要回填服务。 */
  public SubwayStationRestroomService(
      SubwayStationRepository stationRepository,
      SubwayStationRestroomRepository restroomRepository,
      SubwayStationRestroomSummaryService summaryService
  ) {
    this.stationRepository = stationRepository;
    this.restroomRepository = restroomRepository;
    this.summaryService = summaryService;
  }

  /** 查询某个站点下的厕所明细列表。 */
  @Transactional(readOnly = true)
  public List<SubwayStationRestroomResponse> listRestrooms(
      String cityCode,
      String lineCode,
      String stationCode
  ) {
    return restroomRepository
        .findPublicVisibleByStationLineCityCodeAndStationLineCodeAndStationCodeOrderByIdAsc(
            cityCode, lineCode, stationCode)
        .stream()
        .map(this::toResponse)
        .toList();
  }

  /** 在指定站点下创建厕所明细。 */
  @Transactional
  public Optional<SubwayStationRestroomResponse> create(
      String cityCode,
      String lineCode,
      String stationCode,
      SubwayStationRestroomRequest request
  ) {
    return stationRepository
        .findByLineCityCodeAndLineCodeAndCode(cityCode, lineCode, stationCode)
        .map(station -> {
          final SubwayStationRestroom restroom = new SubwayStationRestroom();
          restroom.setStation(station);
          // 调试阶段暂时跳过审核流，提交后直接按已通过处理。
          restroom.setReviewStatus(SubwayRestroomReviewStatus.APPROVED);
          restroom.setReviewNote(null);
          restroom.setReviewedAt(LocalDateTime.now());
          applyRequest(restroom, request);
          final SubwayStationRestroom saved = restroomRepository.save(restroom);
          summaryService.refreshSummary(station);
          return toResponse(saved);
        });
  }

  /** 更新指定厕所明细。 */
  @Transactional
  public Optional<SubwayStationRestroomResponse> update(
      String cityCode,
      String lineCode,
      String stationCode,
      Long restroomId,
      SubwayStationRestroomRequest request
  ) {
    return restroomRepository
        .findByIdAndStationLineCityCodeAndStationLineCodeAndStationCode(
            restroomId, cityCode, lineCode, stationCode)
        .map(restroom -> {
          applyRequest(restroom, request);
          final SubwayStationRestroom saved = restroomRepository.save(restroom);
          summaryService.refreshSummary(restroom.getStation());
          return toResponse(saved);
        });
  }

  /** 删除指定厕所明细。 */
  @Transactional
  public boolean delete(
      String cityCode,
      String lineCode,
      String stationCode,
      Long restroomId
  ) {
    return restroomRepository
        .findByIdAndStationLineCityCodeAndStationLineCodeAndStationCode(
            restroomId, cityCode, lineCode, stationCode)
        .map(restroom -> {
          final SubwayStation station = restroom.getStation();
          restroomRepository.delete(restroom);
          summaryService.refreshSummary(station);
          return true;
        })
        .orElse(false);
  }

  /** 审核指定厕所明细。 */
  @Transactional
  public Optional<SubwayStationRestroomResponse> review(
      String cityCode,
      String lineCode,
      String stationCode,
      Long restroomId,
      SubwayStationRestroomReviewRequest request
  ) {
    return restroomRepository
        .findByIdAndStationLineCityCodeAndStationLineCodeAndStationCode(
            restroomId, cityCode, lineCode, stationCode)
        .map(restroom -> {
          restroom.setReviewStatus(Boolean.TRUE.equals(request.approved())
              ? SubwayRestroomReviewStatus.APPROVED
              : SubwayRestroomReviewStatus.REJECTED);
          restroom.setReviewNote(normalizeText(request.reviewNote()));
          restroom.setReviewedAt(LocalDateTime.now());
          final SubwayStationRestroom saved = restroomRepository.save(restroom);
          summaryService.refreshSummary(restroom.getStation());
          return toResponse(saved);
        });
  }

  /** 将请求 DTO 写入厕所实体。 */
  private void applyRequest(
      SubwayStationRestroom restroom,
      SubwayStationRestroomRequest request
  ) {
    restroom.setZoneTag(normalizeText(request.zoneTag()));
    restroom.setLocationDesc(request.locationDesc().trim());
    restroom.setNote(normalizeText(request.note()));
    restroom.setFeatureTags(joinTags(request.featureTags()));
    restroom.setAvailable(request.isAvailable() == null || request.isAvailable());
  }

  /** 将实体转换为响应 DTO。 */
  private SubwayStationRestroomResponse toResponse(SubwayStationRestroom restroom) {
    final SubwayStation station = restroom.getStation();
    final var line = station != null ? station.getLine() : null;
    final var city = line != null ? line.getCity() : null;
    return new SubwayStationRestroomResponse(
        restroom.getId(),
        station != null ? station.getId() : null,
        station != null ? station.getCode() : null,
        station != null ? station.getName() : null,
        line != null ? line.getCode() : null,
        line != null ? line.getName() : null,
        city != null ? city.getCode() : null,
        city != null ? city.getName() : null,
        restroom.getZoneTag(),
        restroom.getLocationDesc(),
        restroom.getNote(),
        splitTags(restroom.getFeatureTags()),
        restroom.isAvailable(),
        resolveReviewStatus(restroom).name(),
        restroom.getReviewNote(),
        restroom.getReviewedAt(),
        restroom.getCreatedAt(),
        restroom.getUpdatedAt()
    );
  }

  /** 清洗普通文本字段。 */
  private String normalizeText(String value) {
    if (value == null) {
      return null;
    }
    final String trimmed = value.trim();
    return trimmed.isEmpty() ? null : trimmed;
  }

  /** 将标签列表压平成逗号分隔字符串。 */
  private String joinTags(List<String> tags) {
    if (tags == null || tags.isEmpty()) {
      return null;
    }
    final String joined = tags.stream()
        .filter(tag -> tag != null && !tag.isBlank())
        .map(String::trim)
        .distinct()
        .collect(Collectors.joining(","));
    return joined.isBlank() ? null : joined;
  }

  /** 将数据库中的标签字符串还原为列表。 */
  private List<String> splitTags(String featureTags) {
    if (featureTags == null || featureTags.isBlank()) {
      return Collections.emptyList();
    }
    return Arrays.stream(featureTags.split(","))
        .map(String::trim)
        .filter(tag -> !tag.isEmpty())
        .toList();
  }

  /** 兼容旧数据：空状态按已通过处理。 */
  private SubwayRestroomReviewStatus resolveReviewStatus(SubwayStationRestroom restroom) {
    return restroom.getReviewStatus() == null
        ? SubwayRestroomReviewStatus.APPROVED
        : restroom.getReviewStatus();
  }
}
