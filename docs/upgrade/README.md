# Record Life 技术升级计划（总览）

> 版本基线：3.1.0（versionCode 30100）· API 22（SDK 6.0.2）· Stage 模型 · ArkTS
> 文档状态：**已落地（3.1.0）**
> 维护方式：本文件是唯一「总计划 + 索引」，各主题的方案与进度分别落到 `NN-*.md` / `NN-*-progress.md`，**增量更新**，不新建一次性文档。

---

## 1. 背景与结论

Record Life 的**底层技术栈并不落后**：已全面使用 `@kit.*` 模块化导入、Stage 模型、API 22、`photoAccessHelper`、`UIContext`、ArkTS 严格模式，且几乎没有第三方运行时依赖。

真正需要升级的是**架构范式与工程安全**。对照 API 22 的推荐实践，当前存在 6 个成体系的落后点，按风险从高到低归并为 6 个升级主题（大点）。

| 结论 | 说明 |
|---|---|
| 不需要「换框架 / 升大版本 SDK」 | 运行时与 SDK 均为当前版本 |
| 需要「换范式」 | 数据层、状态管理、路由三处仍是上一代做法 |
| 需要「补安全/供应链」 | 云存储密钥、签名配置、CI 第三方镜像 |
| 需要「整理工程卫生」 | 构建选项、锁文件、生成物、测试栈、Lint |

---

## 2. 目标与原则

**目标**

1. 让数据层可扩展（记录量增长不劣化启动/保存/搜索）。
2. 让页面状态模型迁移到 V2，降低后续新页面心智成本。
3. 让路由与上下文符合 API 22 推荐（Navigation + UIContext），消除全局 context。
4. 消除密钥/凭据/供应链可被利用或误伤的风险点。
5. 消除主线程同步 IO，保证交互流畅。
6. 清理过时构建配置与生成物，让仓库与 CI 更稳。

**原则**

- **渐进、可回滚**：每个主题独立可发布，任何一步失败可退回上一版本。
- **接口不变、实现替换**：如存储迁移保持 `RecordRepository` 方法签名，调用方零改动。
- **先低风险后高风险**：工程卫生 → 安全 → IO → 路由 → 状态 → 存储。
- **每步可验收**：每篇进度文档都有明确完成定义（DoD）。
- **不引入无谓依赖**：优先系统 API，不因「升级」堆砌三方库。

---

## 3. 现状评估摘要

| 维度 | 现状 | 评价 |
|---|---|---|
| SDK / 运行时 | API 22、`@kit.*`、Stage、`photoAccessHelper` | ✅ 当前 |
| 文件 IO | `fileIo`（即 `@ohos.file.fs`），非废弃 API | ✅ API 正确，但大量 `*Sync` 在主线程 |
| 状态管理 | 全站 V1（`@State`/`@StorageLink`/`@Prop`） | ⚠️ 可用但非新代码推荐 |
| 路由 | `@Entry` 多页 + `getUIContext().getRouter()` | ⚠️ 手机端可用，非 Navigation 范式 |
| 数据存储 | Preferences 单 JSON 大字符串 | ⚠️ 16MB 上限、全量读改写、无查询 |
| 全局上下文 | `AppStorage.setOrCreate('uiContext', ...)` | ⚠️ 生命周期错配风险 |
| 云存储密钥 | 用户 SecretId/SecretKey 明文存配置 | ⚠️ 安全风险 |
| 签名配置 | `build-profile.json5` 含本地绝对路径/口令 | ⚠️ 依赖 skip-worktree 规避 |
| CI | 第三方 Docker 镜像提供 CLI 工具链 | ⚠️ 供应链风险 |
| 构建卫生 | `copyCodeResource`、旧锁文件、BuildInfo 入库 | ⚠️ 可清理 |

---

## 4. 升级主题（大点）

| # | 主题 | 优先级 | 影响面 | 预估工作量 | 依赖 | 方案文档 | 进度文档 |
|---|---|---|---|---|---|---|---|
| 01 | **数据存储现代化**（Preferences → RelationalStore） | P0 高 | 记录读写、备份、导入导出、数据看板 | 3~4 人日 | 无 | [01-storage.md](./01-storage.md) | [01-storage-progress.md](./01-storage-progress.md) |
| 02 | **状态管理 V1 → V2 渐进迁移** | P0 高 | 全部 pages/components | 5~8 人日（分批） | 01 之后更稳 | [02-state-v2.md](./02-state-v2.md) | [02-state-v2-progress.md](./02-state-v2-progress.md) |
| 03 | **路由与上下文现代化**（router → Navigation，去全局 context） | P1 中高 | pages、EntryAbility、导航参数 | 2~3 人日 | 可与 02 并行 | [03-routing.md](./03-routing.md) | [03-routing-progress.md](./03-routing-progress.md) |
| 04 | **安全与供应链**（云密钥、签名、CI 镜像） | P1 中高 | CloudStoragePage、CosService、build-profile、CI | 1~2 人日 | 无 | [04-security-ci.md](./04-security-ci.md) | [04-security-ci-progress.md](./04-security-ci-progress.md) |
| 05 | **主线程 IO 与性能**（同步 fileIo → 异步 / TaskPool） | P2 中 | ImageFileService、BackupManager、CosService、StorageService | 2~3 人日 | 01 之后更顺 | [05-io-performance.md](./05-io-performance.md) | [05-io-performance-progress.md](./05-io-performance-progress.md) |
| 06 | **工程卫生与构建现代化** | P2 中低 | build-profile、锁文件、BuildInfo、测试栈、Lint、window API | 1 人日 | 无 | [06-engineering-hygiene.md](./06-engineering-hygiene.md) | [06-engineering-hygiene-progress.md](./06-engineering-hygiene-progress.md) |
| 07 | **界面显示优化**（对比度/裁切/触控/安全区/一致性/无障碍） | P0 高 | pages + components 全部可见界面 | 4~6 人日（三批） | 功能主题基本收口 | [07-ui-optimization.md](./07-ui-optimization.md) | [07-ui-optimization-progress.md](./07-ui-optimization-progress.md) |

> 工作量为人日粗估，含自测，不含 UI 走查与云测复跑。

---

## 5. 里程碑与节奏

| 阶段 | 内容 | 出口标准 |
|---|---|---|
| M0 规划 | 本计划 + 6 组方案/进度文档 | 文档评审通过 |
| M1 低风险清理 | 主题 06、04 | 构建通过，无功能回归，CI 不依赖第三方镜像 |
| M2 性能与安全 | 主题 05、03 | 交互无同步 IO 长任务；路由/上下文符合 API 22 |
| M3 数据与状态 | 主题 01、02 | 数据迁移成功且可回滚；新页面全部 V2 |
| M4 界面收口 | 主题 07 三批 UI 优化 + 视觉矩阵回归 | 深浅色/多主题色/大字体无裁切、触控达标 |
| M5 收尾 | 全量回归 + CHANGELOG | ✅ 3.1.0 已发布（2026-12-05） |

**建议发版策略**：每个主题合并后按 `3.0.x` 递增发补丁/次版本；M3 完成后升 `3.1.0` 并在 CHANGELOG 记录「技术演进」。

---

## 6. 文档索引

- 总计划：[`README.md`](./README.md)（本文件）
- 01 数据存储：[方案](./01-storage.md) · [进度](./01-storage-progress.md)
- 02 状态管理 V2：[方案](./02-state-v2.md) · [进度](./02-state-v2-progress.md)
- 03 路由与上下文：[方案](./03-routing.md) · [进度](./03-routing-progress.md)
- 04 安全与供应链：[方案](./04-security-ci.md) · [进度](./04-security-ci-progress.md)
- 05 主线程 IO 与性能：[方案](./05-io-performance.md) · [进度](./05-io-performance-progress.md)
- 06 工程卫生与构建：[方案](./06-engineering-hygiene.md) · [进度](./06-engineering-hygiene-progress.md)
- 07 界面显示优化：[方案](./07-ui-optimization.md) · [进度](./07-ui-optimization-progress.md)

---

## 7. 风险与回滚原则

- **数据类改动**（主题 01）：迁移前自动生成 JSON 快照备份，保留旧 Preferences 键至少一个版本，失败自动回退读取旧源。
- **状态/路由类改动**（主题 02/03）：按页面逐个迁移，单个页面可独立回退，不一次性全量替换。
- **安全类改动**（主题 04）：密钥改加密存储后需兼容旧明文读取并一次性迁移，避免用户重新配置。
- **任何主题**：合并前必须 `devecocli build` 通过；涉及数据结构必须验证「新装 / 升级 / 导入备份」三条路径。

---

## 8. 变更记录

| 日期 | 变更 | 作者 |
|---|---|---|
| 2026-12-05 | 建立升级计划与 6 组主题文档 | DevEco Code |
| 2026-12-05 | 主题 02 状态 V2 完成；主题 03 路由 + 全局 context 清理完成，UI 回归通过 | DevEco Code |
| 2026-12-05 | 主题 04 HmacSha1/Asset Store 设备验证通过；主题 01 1000/5000 条压测完成；主题 06 API26 告警清理 | DevEco Code |
| 2026-12-05 | develop 移除腾讯云 COS/云存储功能，旧实现归档 `archive/cos` | DevEco Code |
| 2026-12-05 | 建立主题 07 界面显示优化：完成源码 UI 审计（20 项问题）与三批方案 | DevEco Code |
| 2026-12-05 | 主题 07 UI-1/UI-2/UI-3 完成；本地单测全绿；发版 3.1.0（versionCode 30100） | DevEco Code |
