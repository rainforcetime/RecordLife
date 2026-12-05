# 03 · 路由与上下文 — 进度

> 方案见 [`03-routing.md`](./03-routing.md) · 状态：**完成（路由迁移 + 全局 context 清理，UI 已人工验证）**
> 最近更新：2026-12-05

---

## 1. 状态总览

| 项 | 值 |
|---|---|
| 总体进度 | 100% |
| 系统路由表 | ✅ 完成 |
| 6 个二级页改 NavDestination | ✅ 完成 |
| Index 接 Navigation | ✅ 完成 |
| 跳转/返回替换 | ✅ 完成 |
| 构建 | ✅ BUILD SUCCESSFUL |
| 真机 UI 回归 | ✅ 通过（用户人工验证二级页跳转/返回、卡片快速记录、首装引导） |
| 全局 context 清理 | ✅ 完成（移除 `AppStorage` `uiContext`/`context`，一律显式注入） |

---

## 2. 页面迁移台账

| 页面 | 根节点 NavDestination | 路由注册 | Builder 导出 | 返回 | 状态 |
|---|---|---|---|---|---|
| AboutPage | ✅ | ✅ | ✅ | `pathStack.pop()` | ✅ |
| DashboardPage | ✅ | ✅ | ✅ | `pathStack.pop()` | ✅ |
| TagManagementPage | ✅ | ✅ | ✅ | `pathStack.pop()` | ✅ |
| CloudStoragePage | ✅ | ✅ | ✅ | `pathStack.pop()` | ✅ |
| StorageImagePage | ✅ | ✅ | ✅ | `pathStack.pop()` | ✅ |
| MorePage | ✅ | ✅ | ✅ | `pathStack.pop()` | ✅ |
| GuidePage | 保留独立入口 | — | — | `replaceUrl('pages/Index')` | ✅ 不变 |
| Index | Navigation 根 | — | — | — | ✅ |

---

## 3. 跳转替换台账

| 位置 | 旧 | 新 | 状态 |
|---|---|---|---|
| AccountPage ×5 | `getRouter().pushUrl({url})` | `appPathStack.pushPathByName(name, null)` | ✅ |
| MorePage → CloudStorage | `pushUrl` | `pathStack.pushPathByName('CloudStoragePage', null)` | ✅ |
| 各子页返回 | `getRouter().back()` | `pathStack.pop()` | ✅ |

---

## 4. 本次改动清单

| 文件 | 变更 |
|---|---|
| `resources/base/profile/router_map.json` | 新增 6 个 NavDestination 路由 |
| `resources/base/profile/main_pages.json` | 精简为 Index / GuidePage |
| `module.json5` | 增加 `routerMap` |
| `pages/Index.ets` | Navigation 包裹 Tabs，`@Provide('appPathStack')` |
| `pages/AccountPage.ets` | `@Consume` + `pushPathByName` |
| 6 个二级页 | 去 `@Entry`、`export struct`、NavDestination 根 + Builder |
| `pages/DashboardPage.ets` | 移除未使用的 `router` import |
| `entryability/EntryAbility.ets` | 移除 `AppStorage.setOrCreate('uiContext', ...)` |
| `config/ConfigManager.ets` | 移除 AppStorage 回退；新增 `getContext()` 供 service 复用 |
| `config/ThemeManager.ets` | 系统栏颜色改用 `configManager.getContext()` |
| `service/BackupManager.ets` | 移除 AppStorage 回退，必须显式注入 context |
| `viewmodel/NowViewModel.ets` | 移除 AppStorage 回退与等待重试 |
| `service/ConfigTransferService.ets` | 头像导入改用 `configManager.getContext()` |

---

## 5. 验证记录

| 场景 | 方法 | 结果 | 日期 |
|---|---|---|---|
| 构建 | `devecocli build` | BUILD SUCCESSFUL | 2026-12-05 |
| 静态检查 | `arkts_check`（8 页） | 本主题文件无错误（其余为 `$$` 解析误报） | 2026-12-05 |
| 二级页跳转/返回 | 真机人工 | 通过 | 2026-12-05 |
| 卡片快速记录 | 真机人工 | 通过 | 2026-12-05 |
| 首装引导分流 | 真机人工 | 通过 | 2026-12-05 |
| 全局 context 清理后启动/主题 | 真机 + `devecocli build` | 通过（Smoke PASS） | 2026-12-05 |

> UI 验证已约定由用户人工执行，节省 token。

---

## 6. 遗留

无。全局 context 已清理完毕，路由与上下文均符合 API 22 推荐实践。

---

## 7. 变更记录

| 日期 | 变更 | 作者 |
|---|---|---|
| 2026-12-05 | 建立方案与进度台账 | DevEco Code |
| 2026-12-05 | 完成 router → Navigation + 系统路由表迁移，构建通过 | DevEco Code |
| 2026-12-05 | 真机 UI 回归通过；移除全局 `AppStorage` context，改为显式注入，构建通过 | DevEco Code |
