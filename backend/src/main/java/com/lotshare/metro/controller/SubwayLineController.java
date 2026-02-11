package com.lotshare.metro.controller;

import com.lotshare.metro.dto.SubwayLineRequest;
import com.lotshare.metro.dto.SubwayLineResponse;
import com.lotshare.metro.service.SubwayLineService;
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
@RequestMapping("/api/v1/lines")
public class SubwayLineController {
    private final SubwayLineService lineService;

    /**
     * 构造器注入线路服务。
     */
    public SubwayLineController(SubwayLineService lineService) {
        this.lineService = lineService;
    }

    /**
     * 分页查询线路列表，可按城市过滤。
     */
    @GetMapping
    public Page<SubwayLineResponse> list(
            @RequestParam(required = false) String cityCode,
            Pageable pageable
    ) {
        return lineService.listLines(cityCode, pageable);
    }

    /**
     * 根据城市编码与线路编码查询线路详情。
     */
    @GetMapping("/{cityCode}/{lineCode}")
    public ResponseEntity<SubwayLineResponse> get(
            @PathVariable String cityCode,
            @PathVariable String lineCode
    ) {
        return lineService.getLine(cityCode, lineCode)
                .map(ResponseEntity::ok)
                .orElseGet(() -> ResponseEntity.notFound().build());
    }

    /**
     * 创建线路。
     */
    @PostMapping
    public ResponseEntity<SubwayLineResponse> create(@Valid @RequestBody SubwayLineRequest request) {
        return lineService.create(request)
                .map(ResponseEntity::ok)
                .orElseGet(() -> ResponseEntity.badRequest().build());
    }

    /**
     * 更新线路信息。
     */
    @PutMapping("/{cityCode}/{lineCode}")
    public ResponseEntity<SubwayLineResponse> update(
            @PathVariable String cityCode,
            @PathVariable String lineCode,
            @Valid @RequestBody SubwayLineRequest request
    ) {
        return lineService.update(cityCode, lineCode, request)
                .map(ResponseEntity::ok)
                .orElseGet(() -> ResponseEntity.notFound().build());
    }

    /**
     * 删除线路。
     */
    @DeleteMapping("/{cityCode}/{lineCode}")
    public ResponseEntity<Void> delete(
            @PathVariable String cityCode,
            @PathVariable String lineCode
    ) {
        return lineService.delete(cityCode, lineCode)
                ? ResponseEntity.noContent().build()
                : ResponseEntity.notFound().build();
    }
}
