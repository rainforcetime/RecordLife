# 06 · 工程卫生与构建现代化方案

> 优先级：P2 · 预估 1 人日 · 依赖：无（建议最先做，低风险）
> 进度见 [`06-engineering-hygiene-progress.md`](./06-engineering-hygiene-progress.md)

---

## 1. 背景与现状

一组「不致命但持续产生噪声/隐患」的旧配置与生成物：

| 项 | 位置 | 现状 |
|---|---|---|
| 构建日期文件入库 | `entry/src/main/ets/config/BuildInfo.ets` | 每次构建自动改写，`git status` 常驻脏文件 |
| 旧构建选项 | `entry/build-profile.json5:4-8` | `copyCodeResource.enable: false` 为旧 hvigor 遗留 |
| 旧锁文件行为 | `oh-package-lock.json5:4` | `enableUnifiedLockfile: false` |
| 测试栈版本 | `oh-package.json5:7-8` | `@ohos/hypium 1.0.25`、`@ohos/hamock 1.0.0` |
| 类型检查默认关 | `hvigor/hvigor-config.json5:10` | `typeCheck` 注释掉（默认 false） |
| Lint 规则较少 | `code-linter.json5:14-17` | 仅 performance + typescript-eslint，未启 ArkTS 推荐集 |
| 系统栏颜色 API | `entryability/EntryAbility.ets:146` | `setWindowSystemBarProperties` 设置状态栏颜色，未用沉浸式/安全区方案 |
| 设备类型 | `module.json5:7-9` | 仅 `phone`（历史主动移除 tablet） |

---

## 2. 目标

1. 仓库干净：生成物/本地配置不再产生持续 diff。
2. 构建配置只保留当前 hvigor 6.0.2 有意义的选项。
3. CI/本地开启类型检查，Lint 规则对齐 ArkTS 推荐。
4. 测试栈为当前可用版本（不阻塞运行）。
5. 系统栏/安全区采用 API 22 推荐写法。
6. 明确设备类型策略并文档化。

---

## 3. 具体改造

### 3.1 BuildInfo 生成物

- 将 `entry/src/main/ets/config/BuildInfo.ets` 加入 `.gitignore`。
- 确认 hvigor 的 `WriteBuildInfo` 任务在构建前**必定生成**该文件（不存在也能构建）。
- 若存在「IDE 首次 Sync 前文件缺失导致报错」问题，保留一个 `BuildInfo.template.ets` 并在构建任务中拷贝生成。
- `git rm --cached` 移出跟踪，保留本地文件。

### 3.2 构建选项清理

- 移除 `entry/build-profile.json5` 中 `resOptions.copyCodeResource`（旧选项）。
- 统一锁文件：评估将 `enableUnifiedLockfile` 置 `true`（或在团队约定下显式保留 false 并注释原因）。
- 复跑 `ohpm install` 确认锁文件稳定。

### 3.3 类型检查与 Lint

- 在 CI 与本地构建开启 `hvigor-config.json5` 的 `execution.typeCheck: true`，先跑一轮修复编译期类型问题。
- `code-linter.json5` 的 `ruleSet` 增加 ArkTS 推荐规则集（以当前 CLI 支持为准），先设为 warn 观察，再逐步提升为 error。

### 3.4 测试栈

- 评估升级 `@ohos/hypium` / `@ohos/hamock` 到与 API 22 匹配的版本。
- 由于当前几乎无自动化测试，优先补齐**纯函数单测**（`buildTimelineData`、`HmacSha1`、`StatisticsUtils`），再升级框架。

### 3.5 系统栏与安全区

- 评估改用沉浸式：`window.setWindowLayoutFullScreen(true)` + `.expandSafeArea()` / `getWindowAvoidArea` 计算安全区，替代直接给状态栏上色。
- 保留深浅色适配；避免状态栏与页面背景色不一致。
- 该改动涉及全站顶部布局，单独小 PR，先在一页验证。

### 3.6 设备类型

- 明确并文档化：当前仅 `phone` 是否有意为之。
- 若要恢复平板，需同步测试布局与 `deviceTypes`；否则在 `module.json5` 附近加注释说明。

### 3.7 CI 维护

- 保持 `actions/checkout@v4`、`upload-artifact@v4` 等最新 major（已满足）。
- 供应链改造见主题 04，避免重复。

---

## 4. 风险

| 风险 | 等级 | 缓解 |
|---|---|---|
| BuildInfo 缺失导致构建失败 | 中 | 构建任务保证生成 / 保留模板 |
| 开启 typeCheck 暴露大量历史错误 | 中 | 分批修，先 `skip` 白名单 |
| Lint 规则提升阻塞提交 | 低 | 先 warn 后 error |
| 沉浸式改动影响布局 | 中 | 单页试点 + 截图对比 |

---

## 5. 验收标准（DoD）

- [ ] 构建后 `git status` 无 `BuildInfo.ets` 变化。
- [ ] `entry/build-profile.json5` 无过时选项。
- [ ] 锁文件行为明确、`ohpm install` 稳定。
- [ ] CI `typeCheck` 通过。
- [ ] Lint 规则更新且不阻塞构建。
- [ ] 系统栏/安全区改动经实机验证。
- [ ] 设备类型策略写入 `docs/technical-reference.md`。
- [ ] `devecocli build` 通过。
