package com.lotshare.metro.controller;

import com.lotshare.metro.dto.SubwayStationRequest;
import com.lotshare.metro.dto.SubwayStationResponse;
import com.lotshare.metro.service.SubwayStationService;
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
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1/stations")
public class SubwayStationController {
  private final SubwayStationService stationService;

  public SubwayStationController(SubwayStationService stationService) {
    this.stationService = stationService;
  }

  @GetMapping
  public Page<SubwayStationResponse> list(
      @RequestParam(required = false) String cityCode,
      @RequestParam(required = false) String lineCode,
      Pageable pageable
  ) {
    return stationService.listStations(cityCode, lineCode, pageable);
  }

  @GetMapping("/{cityCode}/{lineCode}/{stationCode}")
  public ResponseEntity<SubwayStationResponse> get(
      @PathVariable String cityCode,
      @PathVariable String lineCode,
      @PathVariable String stationCode
  ) {
    return stationService.getStation(cityCode, lineCode, stationCode)
        .map(ResponseEntity::ok)
        .orElseGet(() -> ResponseEntity.notFound().build());
  }

  @PostMapping
  public ResponseEntity<SubwayStationResponse> create(
      @Valid @RequestBody SubwayStationRequest request
  ) {
    return stationService.create(request)
        .map(ResponseEntity::ok)
        .orElseGet(() -> ResponseEntity.badRequest().build());
  }

  @PutMapping("/{cityCode}/{lineCode}/{stationCode}")
  public ResponseEntity<SubwayStationResponse> update(
      @PathVariable String cityCode,
      @PathVariable String lineCode,
      @PathVariable String stationCode,
      @Valid @RequestBody SubwayStationRequest request
  ) {
    return stationService.update(cityCode, lineCode, stationCode, request)
        .map(ResponseEntity::ok)
        .orElseGet(() -> ResponseEntity.notFound().build());
  }

  @DeleteMapping("/{cityCode}/{lineCode}/{stationCode}")
  public ResponseEntity<Void> delete(
      @PathVariable String cityCode,
      @PathVariable String lineCode,
      @PathVariable String stationCode
  ) {
    return stationService.delete(cityCode, lineCode, stationCode)
        ? ResponseEntity.noContent().build()
        : ResponseEntity.notFound().build();
  }
}
