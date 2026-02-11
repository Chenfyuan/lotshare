package com.lotshare.metro.controller;

import com.lotshare.metro.dto.MetroImportRequest;
import com.lotshare.metro.service.MetroImportService;
import jakarta.validation.Valid;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1/import")
public class MetroImportController {
  private final MetroImportService importService;

  /** 构造器注入导入服务。 */
  public MetroImportController(MetroImportService importService) {
    this.importService = importService;
  }

  /** 通过 JSON 批量导入地铁数据。 */
  @PostMapping("/metro")
  public ResponseEntity<Void> importMetro(@Valid @RequestBody MetroImportRequest request) {
    importService.importMetro(request);
    return ResponseEntity.ok().build();
  }
}
