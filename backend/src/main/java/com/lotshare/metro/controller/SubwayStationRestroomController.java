package com.lotshare.metro.controller;

import com.lotshare.metro.dto.SubwayStationRestroomReviewRequest;
import com.lotshare.metro.dto.SubwayStationRestroomRequest;
import com.lotshare.metro.dto.SubwayStationRestroomResponse;
import com.lotshare.metro.service.SubwayStationRestroomService;
import jakarta.validation.Valid;
import java.util.List;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1/stations/{cityCode}/{lineCode}/{stationCode}/restrooms")
public class SubwayStationRestroomController {
  private final SubwayStationRestroomService restroomService;

  /** 构造器注入地铁站厕所服务。 */
  public SubwayStationRestroomController(SubwayStationRestroomService restroomService) {
    this.restroomService = restroomService;
  }

  /** 查询指定站点下的厕所列表。 */
  @GetMapping
  public List<SubwayStationRestroomResponse> list(
      @PathVariable String cityCode,
      @PathVariable String lineCode,
      @PathVariable String stationCode
  ) {
    return restroomService.listRestrooms(cityCode, lineCode, stationCode);
  }

  /** 在指定站点下创建厕所记录。 */
  @PostMapping
  public ResponseEntity<SubwayStationRestroomResponse> create(
      @PathVariable String cityCode,
      @PathVariable String lineCode,
      @PathVariable String stationCode,
      @Valid @RequestBody SubwayStationRestroomRequest request
  ) {
    return restroomService.create(cityCode, lineCode, stationCode, request)
        .map(response -> ResponseEntity.status(HttpStatus.CREATED).body(response))
        .orElseGet(() -> ResponseEntity.notFound().build());
  }

  /** 更新指定厕所记录。 */
  @PutMapping("/{restroomId}")
  public ResponseEntity<SubwayStationRestroomResponse> update(
      @PathVariable String cityCode,
      @PathVariable String lineCode,
      @PathVariable String stationCode,
      @PathVariable Long restroomId,
      @Valid @RequestBody SubwayStationRestroomRequest request
  ) {
    return restroomService.update(cityCode, lineCode, stationCode, restroomId, request)
        .map(ResponseEntity::ok)
        .orElseGet(() -> ResponseEntity.notFound().build());
  }

  /** 审核指定厕所记录。 */
  @PatchMapping("/{restroomId}/review")
  public ResponseEntity<SubwayStationRestroomResponse> review(
      @PathVariable String cityCode,
      @PathVariable String lineCode,
      @PathVariable String stationCode,
      @PathVariable Long restroomId,
      @Valid @RequestBody SubwayStationRestroomReviewRequest request
  ) {
    return restroomService.review(cityCode, lineCode, stationCode, restroomId, request)
        .map(ResponseEntity::ok)
        .orElseGet(() -> ResponseEntity.notFound().build());
  }

  /** 删除指定厕所记录。 */
  @DeleteMapping("/{restroomId}")
  public ResponseEntity<Void> delete(
      @PathVariable String cityCode,
      @PathVariable String lineCode,
      @PathVariable String stationCode,
      @PathVariable Long restroomId
  ) {
    return restroomService.delete(cityCode, lineCode, stationCode, restroomId)
        ? ResponseEntity.noContent().build()
        : ResponseEntity.notFound().build();
  }
}
