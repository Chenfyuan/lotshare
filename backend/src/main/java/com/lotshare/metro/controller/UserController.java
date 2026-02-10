package com.lotshare.metro.controller;

import com.lotshare.metro.dto.*;
import com.lotshare.metro.service.AppUserService;
import jakarta.validation.Valid;
import java.util.List;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/v1/users")
public class UserController {
  private final AppUserService userService;

  public UserController(AppUserService userService) {
    this.userService = userService;
  }

  @GetMapping("/me")
  public UserResponse me() {
    return userService.getCurrentUser();
  }

  @PatchMapping("/me")
  public UserResponse updateMe(@RequestBody UserUpdateRequest request) {
    return userService.updateCurrentUser(request);
  }

  @GetMapping("/{userId}")
  public ResponseEntity<UserResponse> getUser(@PathVariable Long userId) {
    return userService.getUser(userId)
        .map(ResponseEntity::ok)
        .orElseGet(() -> ResponseEntity.notFound().build());
  }

  @GetMapping("/{userId}/stats")
  public ResponseEntity<UserStatsResponse> stats(@PathVariable Long userId) {
    return ResponseEntity.ok(userService.getStats(userId));
  }

  @GetMapping("/{userId}/achievements")
  public ResponseEntity<List<AchievementResponse>> achievements(@PathVariable Long userId) {
    return ResponseEntity.ok(userService.getAchievements(userId));
  }

  @PostMapping("/{userId}/points")
  public ResponseEntity<Integer> addPoints(
      @PathVariable Long userId,
      @Valid @RequestBody AddPointsRequest request
  ) {
    return ResponseEntity.ok(userService.addPoints(userId, request.delta()));
  }
}
