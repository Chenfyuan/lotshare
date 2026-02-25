# 复工冲刺 Day 1 任务清单（LotShare）

## 今日目标
- 建立可执行的冲刺基线：明确 `P0/P1` 问题、量化指标、验收口径。
- 不追求今天修完全部问题，重点是“排清楚、量清楚、排好优先级”。

## A. 环境与基线采集（上午）
- [ ] 记录当前环境与依赖版本（Flutter/Android/iOS/Java/MariaDB）。
- [ ] 执行静态检查并记录结果：
  - `flutter analyze`
  - `flutter test`
  - `cd backend && ./mvnw test`
- [ ] 启动前后端联调，确认最小闭环可用（探索 -> 列表 -> 评论 -> 收藏）。

## B. P0/P1 问题清点（上午）
- [ ] 建立问题池（建议建一页表格：问题、严重级别、复现步骤、影响范围、负责人）。
- [ ] 将下列已知问题放入问题池并复核：
  - 键盘弹出时评论/发布输入卡顿（优先级 `P0`）。
  - 探索页地图 marker 高频刷新导致卡顿（优先级 `P0`）。
  - 列表页分页与重复加载稳定性（优先级 `P1`）。
  - 收藏页搜索未实现（`TODO`）（优先级 `P1`）。
  - 关于页跳转未实现（`TODO`）（优先级 `P2`）。
  - 高德隐私授权流程需显式同意再置位（合规项，优先级 `P1`）。

## C. 代码热点定位（下午）
- [ ] 前端热点文件打点与复核：
  - `/Users/linwj44/windsurfProject/lotshare/lib/pages/explore_page.dart`
  - `/Users/linwj44/windsurfProject/lotshare/lib/pages/review_page.dart`
  - `/Users/linwj44/windsurfProject/lotshare/lib/pages/publish_page.dart`
  - `/Users/linwj44/windsurfProject/lotshare/lib/pages/list_page.dart`
- [ ] 后端稳定性复核：
  - `/Users/linwj44/windsurfProject/lotshare/backend/src/main/java/com/lotshare/metro/controller`
  - `/Users/linwj44/windsurfProject/lotshare/backend/src/main/java/com/lotshare/metro/service`
  - `/Users/linwj44/windsurfProject/lotshare/backend/src/main/resources/application.yml`

## D. 冲刺指标设定（下午）
- [ ] 确定并写入本周核心指标：
  - 输入场景卡顿：从“可稳定复现”降到“不可复现”。
  - 核心接口失败率：明显下降并可追踪。
  - `P0 = 0`，`P1` 可控且有关闭日期。
- [ ] 约定统一验收模板（每个任务都要有“复现步骤 + 修复点 + 回归截图/日志”）。

## E. 产出物（下班前）
- [ ] 输出《冲刺问题池》：`docs/冲刺问题池.md`
- [ ] 输出《冲刺优先级清单》：`docs/冲刺优先级清单.md`
- [ ] 输出《Day1 结论》：今天发现了什么、明天先做什么、有哪些风险。

## Day 1 验收标准（DoD）
- [ ] 有明确的 `P0/P1` 列表，且每条都有复现路径。
- [ ] 有可度量的冲刺指标，不是口头描述。
- [ ] 明确 Day 2 的开发顺序（先修性能，再修分页与联动，再补功能 TODO）。
