# 04 · 安全与供应链 — 进度

> 方案见 [`04-security-ci.md`](./04-security-ci.md) · 状态：**云存储已移除（归档 `archive/cos`）；CI 已切官方 Command Line Tools；签名去敏暂缓**
> 最近更新：2026-12-05

---

## 1. 状态总览

| 项 | 值 |
|---|---|
| 总体进度 | 75% |
| 云密钥安全存储 | ✅ 完成（设备 save/load/clear 验证通过） |
| 存量明文迁移 | ✅ 完成（加载时自动） |
| 备份/导出脱敏 | ✅ 完成（代码级；UI 回归待人工） |
| 密钥 UI 不回显 | ✅ 完成 |
| 签名去敏 | 🟡 评估/暂缓（见 §4） |
| CI 供应链 | ✅ 已切官方 Command Line Tools（见 §4） |
| HmacSha1 设备侧测试 | ✅ 通过（标准黄金向量） |

---

## 2. 任务清单

| # | 任务 | 产出 | 状态 |
|---|---|---|---|
| 1 | 封装 `CosCredentialStore`（Asset Store Kit） | `service/CosCredentialStore.ets` | ✅ 完成 |
| 2 | 持久化配置抹除明文密钥 | `ConfigManager.saveConfig` | ✅ 完成 |
| 3 | 加载时迁移旧明文 / 从 Asset 回填 | `ConfigManager.adoptCosCredentials` | ✅ 完成 |
| 4 | 保存时写安全存储（含失败回退） | `ConfigManager.persistCosCredentials` | ✅ 完成 |
| 5 | 重置应用清除密钥 | `ConfigManager.resetToDefault` | ✅ 完成 |
| 6 | 备份/导出脱敏 | `ConfigTransferService.exportConfig` | ✅ 完成 |
| 7 | 密钥 UI 不回显、留空保持 | `CloudStoragePage` + 资源 | ✅ 完成 |
| 8 | `HmacSha1` 黄金向量测试 | `ohosTest/HmacSha1.test.ets` | ✅ 完成 |
| 8b | Asset Store 存取设备验证 | `ohosTest/CosCredentialStore.test.ets` | ✅ 完成 |
| 9 | `build-profile.json5` 去敏为模板 | 配置 | 🟡 暂缓 |
| 10 | CI 切官方 Command Line Tools | workflow + Secrets | ✅ 完成 |
| 11 | 证书口令轮换评估 | 结论 | 🟡 待定 |
| 12 | 更新 technical-reference | 文档 | ✅ 完成 |

---

## 3. 本次改动清单

| 文件 | 变更 |
|---|---|
| `entry/src/main/ets/service/CosCredentialStore.ets` | 新增：Asset Store Kit 存取 SecretId/SecretKey（`asset.add/query/remove`） |
| `entry/src/main/ets/config/ConfigManager.ets` | 保存时写安全存储并抹除明文；加载时迁移/回填；重置清除 |
| `entry/src/main/ets/service/ConfigTransferService.ets` | 导出配置前抹除 COS 密钥 |
| `entry/src/main/ets/pages/CloudStoragePage.ets` | SecretKey 不回显；已保存时留空保持；新增提示 |
| `resources/base|en_US/element/string.json` | 新增 `cloud_secret_saved_hint` |
| `entry/src/ohosTest/ets/test/HmacSha1.test.ets` | 新增：SHA1/HMAC-SHA1 标准向量设备用例 |
| `entry/src/ohosTest/ets/test/CosCredentialStore.test.ets` | 新增：Asset Store save/load/clear 设备用例（测试后恢复原凭据） |

---

## 4. 评估结论（暂缓项）

### 4.1 签名去敏
- 根 `build-profile.json5` 当前被本地格式化并有签名材料；直接清空会破坏本地签名。
- 仓库已有 `release-config.local.json` + `scripts/sign-hap.ps1` 机制，CI 构建前 `sed` 移除 signingConfigs。
- 本轮不冒险改根配置；建议后续把 `build-profile.json5` 模板化并配合 skip-worktree 规范单独处理。

### 4.2 CI 供应链（已完成）
- 已移除第三方 Docker 镜像，workflow 改为下载华为官方 Command Line Tools。
- 仓库 Secrets：
  - `HARMONY_CLT_URL`：官方 CLT Linux x64 `.tar.gz` 直链；
  - `HARMONY_CLT_SHA256`：压缩包 SHA256（可选但建议）。
- workflow 自动校验、解压并设置 `DEVECO_SDK_HOME` / `PATH`；`actions/cache` 缓存 `~/harmony-clt`。
- 升级 CLT 时更新缓存 key（`harmony-clt-linux-x64-vN`）。

### 4.3 HmacSha1 测试
- host 单测运行时 `util.TextEncoder` 返回空字节，无法验证；需设备 `ohosTest`。

### 4.4 证书口令轮换
- 需确认历史提交是否曾包含口令；若有，建议重新生成调试证书。

---

## 5. 验证记录

| 场景 | 结果 | 日期 |
|---|---|---|
| `arkts_check`（4 个改动文件） | 无错误 | 2026-12-05 |
| `devecocli build` | BUILD SUCCESSFUL | 2026-12-05 |
| HmacSha1/SHA1 向量 | 设备 ohosTest（`HmacSha1.test.ets`） | 通过：`sha1(abc)`、SHA1 长文本、RFC2202 Case2 | 2026-12-05 |
| Asset Store 存取 | 设备 ohosTest（`CosCredentialStore.test.ets`） | 通过：save→load 值一致→clear→load 为空 | 2026-12-05 |
| 新用户保存密钥（UI 路径） | 真机人工 | 待执行 | |
| 旧明文用户升级迁移 | 真机人工 | 待执行 | |
| 备份导出不含密钥 | 真机人工 | 待执行 | |

> 说明：Asset Store Kit 与真实配置文件读写需真机/模拟器验证，本轮仅完成编译级验证。

---

## 6. 遗留风险

| 风险 | 说明 | 建议 |
|---|---|---|
| Asset Store 不可用 | 保存失败时已回退保留明文（不丢凭据），但安全性未提升 | 真机确认 API 可用性；必要时提示用户 |
| 导出脱敏不可逆 | 备份不含密钥，换机导入需重新填写 | 文案/文档说明 |
| 签名 | 见 §4.1 | 单独专项 |

---

## 7. develop 分支移除云存储（2026-12-05）

产品决定不再提供腾讯云 COS，避免密钥配置与云端上传增加上架审核风险。完整旧实现保存在 git 分支 **`archive/cos`**，develop 上已：

- 删除 `CosService`、`CosCredentialStore`、`CloudStoragePage`、`HmacSha1` 及其 ohosTest。
- 移除 `CosConfig`/`cosConfig`、ConfigManager 密钥迁移与回填、导出脱敏逻辑。
- 移除 MorePage 云存储入口、路由注册、图片上传队列、`imageCloudKeys`、查看云端原图。
- 移除 `cos_*`/`cloud_*`/`view_original` 资源与 `ohos.permission.INTERNET`。
- 保留本地图片压缩；旧数据库中的 `image_cloud_keys_json` 列不再读写，无需迁移。

---

## 8. 变更记录

| 日期 | 变更 | 作者 |
|---|---|---|
| 2026-12-05 | 建立方案与进度台账 | DevEco Code |
| 2026-12-05 | 完成 COS 密钥 Asset Store 存储、明文迁移、导出脱敏、UI 不回显 | DevEco Code |
| 2026-12-05 | 补设备 ohosTest：HmacSha1 黄金向量 + Asset Store save/load/clear 验证通过 | DevEco Code |
| 2026-12-05 | develop 移除云存储功能，旧实现归档到 `archive/cos` | DevEco Code |
| 2026-12-05 | CI 移除第三方 Docker 镜像，切换官方 Command Line Tools（Secret 提供安装包） | DevEco Code |
