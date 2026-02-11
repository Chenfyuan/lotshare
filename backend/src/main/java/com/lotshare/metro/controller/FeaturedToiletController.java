package com.lotshare.metro.controller;

import com.lotshare.metro.dto.FeaturedToiletRequest;
import com.lotshare.metro.dto.FeaturedToiletResponse;
import com.lotshare.metro.service.FeaturedToiletService;
import jakarta.validation.Valid;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/v1/featured-toilets")
public class FeaturedToiletController {
  private final FeaturedToiletService service;

  public FeaturedToiletController(FeaturedToiletService service) {
    this.service = service;
  }

  @GetMapping
  public Page<FeaturedToiletResponse> list(
      @RequestParam(value = "province", required = false) String province,
      @RequestParam(value = "city", required = false) String city,
      @RequestParam(value = "keyword", required = false) String keyword,
      Pageable pageable
  ) {
    return service.list(province, city, keyword, pageable);
  }

  @GetMapping("/{id}")
  public ResponseEntity<FeaturedToiletResponse> get(@PathVariable Long id) {
    return service.get(id)
        .map(ResponseEntity::ok)
        .orElseGet(() -> ResponseEntity.notFound().build());
  }

  @PostMapping
  public ResponseEntity<FeaturedToiletResponse> create(
      @Valid @RequestBody FeaturedToiletRequest request
  ) {
    return ResponseEntity.status(HttpStatus.CREATED).body(service.create(request));
  }

  @PutMapping("/{id}")
  public ResponseEntity<FeaturedToiletResponse> update(
      @PathVariable Long id,
      @Valid @RequestBody FeaturedToiletRequest request
  ) {
    return service.update(id, request)
        .map(ResponseEntity::ok)
        .orElseGet(() -> ResponseEntity.notFound().build());
  }

  @DeleteMapping("/{id}")
  public ResponseEntity<Void> delete(@PathVariable Long id) {
    return service.delete(id)
        ? ResponseEntity.noContent().build()
        : ResponseEntity.notFound().build();
  }
}
