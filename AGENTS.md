# AGENTS.md — Record Life 开发约定（给 AI/协作者）

本文件记录在本仓库工作时的**环境、命令、约定与工作流**。修改项目前先读本文件与 `docs/technical-reference.md`。

---

## 1. 项目概览

- 应用：**Record Life（活着）** — HarmonyOS NEXT 生活记录应用
- 包名：`com.mumudlin.recordlife` · 版本：3.1.0（versionCode 30100）
- 技术栈：ArkTS / ArkUI · Stage 模型 · API 22（SDK 6.0.2）· 无运行时三方依赖
- 架构：`pages → viewmodel → service/repository → model`，单例显式注入
- 当前状态管理：**V1**（`@State`/`@StorageLink`），新代码迁移方向见 `docs/upgrade/02-state-v2.md`

---

## 2. 本机环境（Windows）

| 项 | 路径 / 说明 |
|---|---|
| DevEco / SDK | `DEVECO_HOME=D:\Software\DevEco Studio`，SDK：`D:\Software\DevEco Studio\sdk` |
| Node（DevEco 自带） | `D:\Software\DevEco Studio\tools\node\node.exe`（**不在系统 PATH**） |
| hvigor | `D:\Software\DevEco Studio\tools\hvigor\bin\hvigorw.bat` |
| `devecocli` | 需要 node 在 PATH 才能运行（见下） |

PowerShell 里先补 PATH 再构建：

```powershell
$env:PATH = "D:\Software\DevEco Studio\tools\node;D:\Software\DevEco Studio\tools\hvigor\bin;" + $env:PATH
$env:DEVECO_SDK_HOME = "D:\Software\DevEco Studio\sdk"
```

---

## 3. 常用命令

```powershell
# 静态检查（ArkTS 严格模式；改完 .ets 后、构建前跑一次）
#   注意：环境需先补 PATH
arkts_check        # 由工具调用，参数为改动的 .ets 文件列表

# 构建（必须通过才算完成）
devecocli build

# 运行到设备/模拟器（构建成功后）
devecocli run --skip-build

# 本地单元测试（host 运行时）
hvigorw test --no-daemon

# 设备侧 ohosTest（需 java 在 PATH：D:\Software\DevEco Studio\jbr\bin）
# 1) 构建测试包
hvigorw --mode module -p product=default -p module=entry@ohosTest -p buildMode=debug assembleHap --no-daemon
# 2) 安装应用包与测试包（hdc install -r <xxx-signed.hap>）
# 3) 执行（输出逐条用例结果）
hdc shell "aa test -b com.mumudlin.recordlife -m entry_test -s unittest OpenHarmonyTestRunner -s timeout 180000"
```

> ohosTest 内访问 RelationalStore 时，`getAppContext()` 的 base Context 会报 `Illegal context`，需 `getAppContext().createModuleContext('entry')`。

**规则**：涉及 `.ets` 的改动，结束前必须 `devecocli build` 成功；构建失败先修，再重跑构建（不要在失败与重试之间反复跑 `arkts_check`）。

---

## 4. 测试现状与坑

- 本地单测在 `entry/src/test/`，由 `List.test.ets` 注册（现有 15 个纯函数用例）。
- ⚠️ host 测试运行时 `util.TextEncoder` 返回**空字节**：依赖它的 `HmacSha1` 无法在 host 验证，需走设备 `ohosTest`。
- ✅ 本地单测已全绿：`ThemeConfig`/`ColorUtils` 统一大写 hex；`StatisticsModel` 日期补零、超出目标年龄的里程碑过滤。
- `HmacSha1` 依赖 `util.TextEncoder`，host 不可测，已由设备 `ohosTest` 覆盖。
- `hvigorw test` 即使有用例失败也可能显示 `BUILD SUCCESSFUL`，要看日志中的 `Error in ...`。

---

## 5. 代码约定（ArkTS）

- 使用 `@kit.*` 模块导入，禁止旧式 `@ohos.*`（历史已清零）。
- 禁止 `any`/`unknown`/`as const`/索引动态访问；对象字面量需显式类型上下文。
- 一个 struct 内**禁止混用 V1 与 V2** 装饰器；整块迁移。
- `@Component`（V1）内不要写 getter；用普通方法。
- 新增文案必须资源化（`resources/base` + `en_US` 双份）。
- 权限变更同步 `module.json5`（`$string` 原因/场景齐全）。
- 除用户明确要求外，不主动加注释。

---

## 6. 文档约定

| 位置 | 用途 |
|---|---|
| `docs/CHANGELOG.md` | 每次发版顶部新增章节（增量追加） |
| `docs/technical-reference.md` | 实现细节，随实现变更增量维护 |
| `docs/upgrade/README.md` | 技术升级总计划 + 主题索引 |
| `docs/upgrade/NN-*.md` / `NN-*-progress.md` | 各主题方案 / 进度台账 |
| `docs/archive/` | 已归档历史文档（不再更新） |

- 不新建一次性文档（PR 说明、复查记录写进 CHANGELOG 或提交说明）。
- 进度文档随落地更新状态、验证记录、变更日志。

---

## 7. ★ Git 工作流：每个改动都要存档

**硬性要求：每一次完成的功能/修复/文档改动，都必须提交到 git 存档，不能只留在工作区。**

```powershell
git status                 # 先看改动
git diff                   # 复核内容
git add <本次相关文件>      # 只加本次改动
git commit -m "<中文概述>"  # 提交存档
```

约定：

1. **改完即提交**：一个逻辑改动一个 commit，不积累大量未提交改动。
2. **精准暂存**：只 `git add` 本次相关文件，不 `git add -A` 误带无关文件。
3. **提交信息**：中文、概述本次变更（可带 `feat/fix/docs/refactor` 前缀），与仓库现有风格一致。
4. **禁止提交的内容**：
   - 构建自动生成物：`entry/src/main/ets/config/BuildInfo.ets`（已 gitignore）
   - 本地/自动配置差异：根 `build-profile.json5`（本地重排/签名路径）、`oh-package-lock.json5`（ohpm 自动补全 `addonSdk`）
   - `release/`、`*.local.json`、`.cache/`、`build/`、`oh_modules/`
   - `.sign/`（DevEco 本地签名配置，可能含明文口令）
5. **不提交密钥**：任何口令、SecretId/SecretKey、签名密码不得入库。
6. **不擅自改写历史**：不 force-push、不 amend 已推送提交、不 rebase 他人分支。

> 若某次改动确实不应提交（例如纯本地实验），需在回复中明确说明原因。

### 7.1 推送前检查清单

```powershell
git status --short              # 只应有预期文件；build-profile/oh-package-lock 保持未暂存
git status --ignored            # 确认 .sign/ release/ *.local.json 均被忽略
git log --oneline origin/develop..HEAD   # 复核待推送提交
```

- **不要 `git add -A`**：根 `build-profile.json5`、`oh-package-lock.json5` 的本地差异不提交。
- 需要归档的分支单独推送，例如 COS 旧实现：`git push origin archive/cos`。
- 推送：`git push origin develop`。

### 7.2 出包 / 签名注意

- **AGC 上传 `.app`（App Pack）**；`.hap` 仅用于设备安装/自测。
- 正式签名材料在本机 `D:\Environment\HarmonyOS\RecordLifeKeys`，**不入库**；密码只放 `release-config.local.json` 或 IDE Signing Configs。
- 打包：
  ```powershell
  hvigorw --mode project -p product=default -p buildMode=release assembleApp --no-daemon
  powershell -File scripts/sign-hap.ps1 -Config release-config.local.json `
    -InFile "build/outputs/default/RecordLife-default-unsigned.app" `
    -OutFile "release/RecordLife_<版本>_release.app"
  ```
- 签名后确认：`hap-sign-tool verify-app` 通过，`verify-profile` 的 `type = release`。
- 用 distribution/release 证书签的包 `hdc install` 会报 `not trusted app source`，属正常，非侧载用途。
- CI 已切华为官方 Command Line Tools：需在仓库 Secrets 配置 `HARMONY_CLT_URL`（官方 CLT Linux x64 直链）与可选 `HARMONY_CLT_SHA256`；升级 CLT 时更新缓存 key。

---

## 8. 升级计划状态（摘要）

详见 `docs/upgrade/README.md`。当前：

- 01 数据存储：进行中（RelationalStore + 自动迁移/回退；1000/5000 条压测完成，查询优化/增量写按数据暂缓）
- 02 状态 V2：完成（组件/页面/弹窗均 V2；桌面卡片 `QuickRecordCard` 因 form 限制保留 V1；`@CustomDialog` 已改 `openCustomDialog`；全局状态见 `config/GlobalStateV2.ets`）
- 03 路由：完成（router → Navigation + 系统路由表；全局 context 已改为显式注入，UI 回归通过）
- 04 安全：云存储功能已从 develop 移除（旧实现归档 `archive/cos`）；CI 已切官方 Command Line Tools；签名去敏暂缓
- 05 IO：进行中（全工程同步 fileIo 已改异步；TaskPool/分批限流未做）
- 06 工程卫生：进行中（BuildInfo 生成化、typeCheck、API26 告警清理完成；锁文件/Lint/测试栈/系统栏暂缓）
- 07 界面显示优化：完成（UI-1 P0 + UI-2 P1 + UI-3 P2；仅响应式/大屏策略暂缓）

修改某项升级前，先读对应主题的方案与进度文档，完成后同步更新进度。
