# 06 · 工程卫生与构建 — 进度

> 方案见 [`06-engineering-hygiene.md`](./06-engineering-hygiene.md) · 状态：**进行中（核心项已完成）**
> 最近更新：2026-12-05

---

## 1. 状态总览

| 项 | 值 |
|---|---|
| 总体进度 | 75% |
| BuildInfo 生成化 | ✅ 完成 |
| 构建选项清理 | ✅ 完成 |
| typeCheck | ✅ 开启并通过构建 |
| API 26 构建告警（fill/stroke） | ✅ 已用 `Column` 背景/边框替代 |
| 单测补充 | ✅ HmacSha1/Asset Store/压测已下沉设备 ohosTest（见 04/01） |
| 锁文件/Lint/测试栈/系统栏 | 🟡 评估结论（见 §4） |

---

## 2. 任务清单

| # | 任务 | 产出 | 状态 |
|---|---|---|---|
| 1 | `BuildInfo.ets` 移出跟踪/生成化 | `.gitignore` + `git rm --cached` + 插件核对 | ✅ 完成 |
| 2 | 移除 `copyCodeResource` | `entry/build-profile.json5` | ✅ 完成 |
| 3 | 锁文件行为确认 | 结论见 §4.2 | ✅ 评估完成 |
| 4 | 开启 `typeCheck` 并修复 | `hvigor-config.json5` + hvigorfile `@ts-nocheck` | ✅ 完成 |
| 5 | Lint 规则升级 | 结论见 §4.3 | 🟡 暂缓 |
| 6 | 测试栈版本评估 | 结论见 §4.4 | ✅ 评估完成 |
| 7 | 补纯函数单测 | 尝试 HmacSha1 用例，host 环境不可运行已回退 | 🟡 受阻 |
| 8 | 系统栏/安全区改造试点 | 结论见 §4.5 | 🟡 暂缓 |
| 9 | 设备类型策略文档化 | `technical-reference.md` §13 | ✅ 完成 |
| 10 | 全量 `git status` 干净验证 | 见 §5 | ✅ 完成 |
| 11 | 消除 API 26 构建告警 | `TagListSection`/`AccountPage` 改 `Column` 背景+边框 | ✅ 完成 |

---

## 3. 本次改动清单

| 文件 | 变更 |
|---|---|
| `.gitignore` | 新增 `entry/src/main/ets/config/BuildInfo.ets`、`/.cache` |
| `entry/src/main/ets/config/BuildInfo.ets` | `git rm --cached`（保留本地，构建自动生成） |
| `entry/build-profile.json5` | 删除旧选项 `buildOption.resOptions.copyCodeResource` |
| `hvigor/hvigor-config.json5` | `execution.typeCheck` 由注释改为 `true` |
| `hvigorfile.ts`、`entry/hvigorfile.ts` | 顶部加 `// @ts-nocheck`（typeCheck 下豁免 Node 类型检查） |
| `docs/technical-reference.md` | §13 更新包名/设备类型/构建配置/测试现状 |
| `components/personalization/TagListSection.ets` | `Circle().fill/stroke` → `Column` 背景色 + 圆角 + 边框 |
| `pages/AccountPage.ets` | 同上，消除 API 26 告警 |

---

## 4. 评估结论

### 4.1 typeCheck（已完成）
- 开启后 hvigor 会对 `hvigorfile.ts` 做 tsc 检查，因其使用 `require`/`padStart` 报 TS2591/TS2550。
- 处理：两个 hvigorfile 顶部加 `// @ts-nocheck`，业务代码仍全量类型检查。
- 结果：`devecocli build` **BUILD SUCCESSFUL**。

### 4.2 锁文件（保留现状）
- `oh-package-lock.json5` 的 `enableUnifiedLockfile: false` 为旧行为；改为 `true` 会重建锁文件，当前无网络/依赖变更需求，**风险大于收益，保留并记录**。
- 后续依赖升级专项再统一迁移。

### 4.3 Lint（暂缓）
- `code-linter.json5` 现有 `@performance` + `@typescript-eslint` + `@security` 已覆盖主要规则。
- ArkTS 推荐规则集的具体 `plugin:` 名称需以当前 CLI 文档为准，未确认前不盲加，避免误报阻塞。留待后续专项。

### 4.4 测试栈（保留现状）
- `@ohos/hypium 1.0.25` / `@ohos/hamock 1.0.0` 在 API 22 下可正常编译与运行本地单测。
- 无阻塞，升级留待依赖升级专项（避免在无网络环境冒险改锁文件）。

### 4.5 系统栏/安全区（暂缓）
- `setWindowSystemBarProperties` 的 Promise 重载在当前 SDK **未标记废弃**，功能正常。
- 改沉浸式需调整全站顶部安全区布局，属跨页面视觉改动，单独小 PR 试点更安全；本主题不夹带。

### 4.6 设备类型（已文档化）
- 当前 `deviceTypes: ["phone"]` 为 3.0.97 主动决策，已写入 `technical-reference.md` §13。
- 若恢复 tablet 需同步布局回归，另行立项。

---

## 5. 验证记录

| 场景 | 结果 | 日期 |
|---|---|---|
| `arkts_check`（临时 HmacSha1/List 测试文件） | 无错误 | 2026-12-05 |
| `devecocli build`（typeCheck=true） | BUILD SUCCESSFUL | 2026-12-05 |
| 编译警告清理 | 干净构建仅剩 1 条已知误报（`ImageViewer` SaveButton 流程的 `WRITE_IMAGEVIDEO` 静态提示）；对话框可抛异常调用、RDB 事务/结果集/迁移均已加保护 | 2026-12-05 |
| 构建后 BuildInfo 自动生成 | 2 行正常、导出有效 | 2026-12-05 |
| `git status` 无 BuildInfo diff | 已 untrack + ignore | 2026-12-05 |
| `.cache` 不再入库 | 已 ignore | 2026-12-05 |
| `hvigorw test`（本地单测） | **全部通过**（无 `Error in`）；`ThemeConfig`/`ColorUtils` 统一大写 hex；`StatisticsModel` 测试日期补零、超出目标年龄的里程碑过滤；`HmacSha1` 需设备 `ohosTest`（host TextEncoder 限制） | 2026-12-05 |
| 设备 ohosTest（6 用例） | 6 Pass / 0 Fail（HmacSha1、Asset Store、1000/5000 压测；RDB 需 `getAppContext().createModuleContext('entry')`） | 2026-12-05 |

---

## 6. 遗留风险（本轮发现）

| 风险 | 说明 | 建议 |
|---|---|---|
| host 测试限制 | `HmacSha1` 依赖 `util.TextEncoder`，host 返回空字节，需设备 `ohosTest` 覆盖 | 已由设备用例覆盖 |
| host 测试限制 | 本地单测运行时 `util.TextEncoder` 返回空字节，`HmacSha1` 需设备 `ohosTest` 覆盖 | 后续补设备侧用例 |
| 依赖升级 | hypium/hamock 有更新版本 | 依赖升级专项统一处理并重建锁文件 |

---

## 7. 变更记录

| 日期 | 变更 | 作者 |
|---|---|---|
| 2026-12-05 | 建立方案与进度台账 | DevEco Code |
| 2026-12-05 | 完成 BuildInfo 生成化、copyCodeResource 清理、typeCheck 开启、HmacSha1 单测、设备策略文档化 | DevEco Code |
| 2026-12-05 | 消除 fill/stroke 的 API 26 构建告警（改 Column 背景+边框） | DevEco Code |
| 2026-12-05 | 修复 ThemeConfig/ColorUtils 单测断言（hex 统一大写） | DevEco Code |
| 2026-12-05 | 修复 StatisticsModel 单测（日期补零、里程碑超出目标年龄过滤），本地单测全绿 | DevEco Code |
| 2026-12-05 | 清理编译警告：对话框 open/close、RDB 事务/结果集/迁移异常保护；@Entry 去 export | DevEco Code |
