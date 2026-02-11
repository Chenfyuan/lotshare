package com.lotshare.metro.controller;

import com.lotshare.metro.dto.*;
import com.lotshare.metro.service.AppUserService;
import jakarta.validation.Valid;
import java.util.List;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

/**
 * 用户接口：用于“我的”页面信息展示与更新。
 */
@RestController
@RequestMapping("/api/v1/users")
public class UserController {
  private final AppUserService userService;

  /** 构造器注入用户服务。 */
  public UserController(AppUserService userService) {
    this.userService = userService;
  }

  /** 获取当前用户信息（用于“我的”页）。 */
  @GetMapping("/me")
  public UserResponse me() {
    return userService.getCurrentUser();
  }

  /** 更新当前用户信息。 */
  @PatchMapping("/me")
  public UserResponse updateMe(@RequestBody UserUpdateRequest request) {
    return userService.updateCurrentUser(request);
  }

  /** 查询指定用户信息。 */
  @GetMapping("/{userId}")
  public ResponseEntity<UserResponse> getUser(@PathVariable Long userId) {
    return userService.getUser(userId)
        .map(ResponseEntity::ok)
        .orElseGet(() -> ResponseEntity.notFound().build());
  }

  /** 查询用户统计信息。 */
  @GetMapping("/{userId}/stats")
  public ResponseEntity<UserStatsResponse> stats(@PathVariable Long userId) {
    return ResponseEntity.ok(userService.getStats(userId));
  }

  /** 查询用户成就列表。 */
  @GetMapping("/{userId}/achievements")
  public ResponseEntity<List<AchievementResponse>> achievements(@PathVariable Long userId) {
    return ResponseEntity.ok(userService.getAchievements(userId));
  }

  /** 为用户增加积分。 */
  @PostMapping("/{userId}/points")
  public ResponseEntity<Integer> addPoints(
      @PathVariable Long userId,
      @Valid @RequestBody AddPointsRequest request
  ) {
    return ResponseEntity.ok(userService.addPoints(userId, request.delta()));
  }
}
