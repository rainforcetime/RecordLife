# 04 · 安全与供应链方案（云密钥 / 签名 / CI 镜像）

> 优先级：P1 · 预估 1~2 人日 · 依赖：无
> 进度见 [`04-security-ci-progress.md`](./04-security-ci-progress.md)

---

## 1. 背景与现状

| 风险点 | 位置 | 现状 |
|---|---|---|
| 云存储密钥 | `model/UserConfigModel.ets:21-22`、`service/CosService.ets:233-238`、`CloudStoragePage.ets:24-25,45-46` | 用户 SecretId/SecretKey **明文**存于配置（Preferences JSON），签名时直接读取 |
| 自实现 HMAC-SHA1 | `common/utils/HmacSha1.ets` | 纯 ArkTS 实现，供 COS V5 签名；SHA1 为 COS 约定算法 |
| 签名材料 | `build-profile.json5:3-16` | 含本地证书绝对路径与口令；`git ls-files` 显示为普通跟踪文件（`H`），并非稳定 skip-worktree，存在误提交风险 |
| CI 工具链 | `.github/workflows/build-hap.yml` | 使用第三方开源镜像 `ghcr.io/dalongzhuazi/harmonyos-ci`（MIT、源码公开、按 digest 固定、基于官方 CLT 打包）；不再使用未锁定的旧镜像 |
| 备份/导入 | `service/BackupManager.ets` | 备份 JSON 可能包含云密钥字段，导出后明文外泄 |

---

## 2. 目标

1. 云 SecretKey **不落明文**：使用系统安全存储（Asset Store Kit）。
2. 签名材料与仓库解耦，提交版本不含任何口令/本地路径。
3. CI 不再依赖不可信的第三方镜像，供应链可追溯。
4. 备份/导出默认**剔除**云密钥等敏感字段。
5. 兼容存量：已配置明文的用户无感迁移。

---

## 3. 云密钥安全方案

### 3.1 存储改造

推荐使用 **Asset Store Kit（`@kit.AssetStoreKit`）** 保存 `secretId` / `secretKey`：

```ts
import { asset } from '@kit.AssetStoreKit';

// 存入（别名 + 访问控制）
const attr: asset.AssetMap = new Map();
attr.set(asset.Tag.ALIAS, 'cos_credentials');
attr.set(asset.Tag.SECRET, ...);        // 加密后的 UTF-8 字节
attr.set(asset.Tag.ACCESSIBILITY, asset.Accessibility.DEVICE_FIRST_UNLOCKED);
await asset.add(attr);
```

- `UserConfigModel` 中**移除** `secretId`/`secretKey` 明文字段（或仅保留 `hasCredentials: boolean`）。
- `CosService` 签名前从 Asset 读取，内存中使用后不缓存到配置。
- 读取 UI（`CloudStoragePage`）时 SecretKey 只显示掩码，不回显明文。

### 3.2 存量迁移

1. 首次读取配置：若 Preferences 中存在明文 `secretId/secretKey` →
2. 写入 Asset Store →
3. 用空值覆写 Preferences 中对应字段 →
4. 标记 `cos_credentials_migrated = true`。

失败则保留明文并提示用户重新配置（不静默丢失）。

### 3.3 备份/导出

- `BackupManager` 导出前对配置做「脱敏投影」：剔除 `secretId/secretKey`。
- 导入时若备份含旧明文字段，走同一条迁移路径写入 Asset Store。

### 3.4 HMAC-SHA1

- COS V5 签名算法固定为 `sha1`，**保留**自实现（避免引入第三方加密库）。
- 增加 `HmacSha1` 单测（RFC 2202 测试向量），防止实现回归。
- 中期评估：改用 COS **STS 临时密钥**，缩短密钥生命周期；长期评估迁移到 `@kit.CryptoArchitectureKit` 的 HMAC（若支持 SHA1）。

---

## 4. 签名材料方案

- 仓库内 `build-profile.json5` 的 `signingConfigs` 改为**空/占位模板**，不提交证书路径与口令。
- 本地签名走已有机制：`release-config.local.json`（已 gitignore）+ `scripts/sign-hap.ps1`。
- CI 保持「移除 signingConfigs → 构建 unsigned」策略，但需确保模板本身无敏感信息，`sed` 仅作兜底。
- 清理历史：确认 `git log` 中曾提交的口令是否需要轮换（证书口令若曾入库，应重新生成调试证书）。
- **不要**把 `skip-worktree` 当作唯一防护（当前 `git ls-files -v` 显示为 `H`，已非 skip-worktree 状态）。

---

## 5. CI 供应链方案

| 方案 | 说明 | 推荐度 |
|---|---|---|
| A. 官方 Command Line Tools 直链下载 | workflow 内下载官方 CLI 包并校验 SHA256 | ✅ 首选 |
| B. 自建镜像并锁定 digest | 基于官方 CLI 构建，推私有 registry，`image@sha256:...` 固定 | ✅ 可选 |
| C. 继续第三方镜像 | 现状 | ❌ |

由于官方 CLT 安装包需要华为账号登录、CI 无法直接下载，最终采用**可审计的第三方镜像 + digest 锁定**：

- 镜像：`ghcr.io/dalongzhuazi/harmonyos-ci`
  - 仓库：https://github.com/DaLongZhuaZi/harmonyos-ci（MIT，Dockerfile 公开）
  - 基于 `ErBWs/ohos-sdk` 的官方 Command Line Tools 打包
  - GHCR 公共仓库，匿名可拉取
- workflow 用 `@sha256:07433d6...` 固定 digest，避免可变 tag 漂移；升级时同步更新 digest。
- 不再使用旧镜像 `zbwhandsome1937/harmonyos-command-line-tools`。
- 仍保留 `actions/cache` 缓存 hvigor/oh_modules，缩短构建时间。
- 残余风险：仍是第三方供应链；后续如能托管官方 CLT，再切回方案 A。

---

## 6. 实施步骤

1. 引入 Asset Store Kit 封装 `CosCredentialStore`（存/取/删/迁移）。
2. 改造 `UserConfigModel`、`CosService`、`CloudStoragePage`。
3. 备份/导出脱敏。
4. `build-profile.json5` 去敏为模板；验证本地签名脚本与 CI 构建。
5. ✅ CI 已切换可审计第三方镜像并锁定 digest（官方 CLT 直链方案因下载需登录暂缓）。
6. 轮换可能泄露的证书口令，更新 `docs/technical-reference.md`。

---

## 7. 风险

| 风险 | 等级 | 缓解 |
|---|---|---|
| Asset Store API 兼容/权限 | 中 | 查 `devecocli docs` 核对 API 22 用法 |
| 存量用户密钥迁移失败 | 高 | 失败保留明文 + 提示重配，不静默丢 |
| CI 切官方 CLI 构建差异 | 中 | 先在分支跑通再合并 |
| 备份脱敏导致导入不完整 | 中 | 仅剔除密钥字段，其余保持 |

---

## 8. 验收标准（DoD）

- [ ] Preferences/配置文件中不再出现明文 SecretKey。
- [ ] 旧配置用户首次启动自动迁移成功。
- [ ] SecretKey 输入框不明文回显。
- [ ] 备份文件不含云密钥字段。
- [ ] 仓库 `build-profile.json5` 无证书路径/口令。
- [ ] CI 使用固定 digest 的第三方镜像构建成功（PR #6 验证）。
- [ ] `devecocli build` 通过。
