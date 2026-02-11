package com.lotshare.metro.controller;

import com.lotshare.metro.dto.CityRequest;
import com.lotshare.metro.dto.CityResponse;
import com.lotshare.metro.service.CityService;
import jakarta.validation.Valid;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1/cities")
public class CityController {
  private final CityService cityService;

  /** 构造器注入城市服务。 */
  public CityController(CityService cityService) {
    this.cityService = cityService;
  }

  /** 分页查询城市列表。 */
  @GetMapping
  public Page<CityResponse> list(Pageable pageable) {
    return cityService.listCities(pageable);
  }

  /** 根据城市编码查询详情。 */
  @GetMapping("/{code}")
  public ResponseEntity<CityResponse> get(@PathVariable String code) {
    return cityService.getByCode(code)
        .map(ResponseEntity::ok)
        .orElseGet(() -> ResponseEntity.notFound().build());
  }

  /** 创建城市信息。 */
  @PostMapping
  public ResponseEntity<CityResponse> create(@Valid @RequestBody CityRequest request) {
    return ResponseEntity.ok(cityService.create(request));
  }

  /** 更新城市信息。 */
  @PutMapping("/{code}")
  public ResponseEntity<CityResponse> update(
      @PathVariable String code,
      @Valid @RequestBody CityRequest request
  ) {
    return cityService.update(code, request)
        .map(ResponseEntity::ok)
        .orElseGet(() -> ResponseEntity.notFound().build());
  }

  /** 删除城市信息。 */
  @DeleteMapping("/{code}")
  public ResponseEntity<Void> delete(@PathVariable String code) {
    return cityService.delete(code)
        ? ResponseEntity.noContent().build()
        : ResponseEntity.notFound().build();
  }
}
