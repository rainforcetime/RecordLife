# 03 · 路由与上下文 — 进度

> 方案见 [`03-routing.md`](./03-routing.md) · 状态：**进行中（路由迁移已完成，待人工 UI 验证）**
> 最近更新：2026-12-05

---

## 1. 状态总览

| 项 | 值 |
|---|---|
| 总体进度 | 85% |
| 系统路由表 | ✅ 完成 |
| 6 个二级页改 NavDestination | ✅ 完成 |
| Index 接 Navigation | ✅ 完成 |
| 跳转/返回替换 | ✅ 完成 |
| 构建 | ✅ BUILD SUCCESSFUL |
| 真机 UI 回归 | 🟡 待人工验证（用户手动执行） |
| 全局 context 清理 | 🟡 未开始（独立后续） |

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

---

## 5. 验证记录

| 场景 | 方法 | 结果 | 日期 |
|---|---|---|---|
| 构建 | `devecocli build` | BUILD SUCCESSFUL | 2026-12-05 |
| 静态检查 | `arkts_check`（8 页） | 本主题文件无错误（其余为 `$$` 解析误报） | 2026-12-05 |
| 二级页跳转/返回 | 真机人工 | 待执行 | |
| 卡片快速记录 | 真机人工 | 待执行 | |
| 首装引导分流 | 真机人工 | 待执行 | |

> UI 验证已约定由用户人工执行，节省 token。

---

## 6. 遗留

| 项 | 说明 |
|---|---|
| 全局 context | `AppStorage` 存 `uiContext` 尚未移除（独立后续） |
| 返回栈边界 | 需人工确认返回键/手势在子页正常 |

---

## 7. 变更记录

| 日期 | 变更 | 作者 |
|---|---|---|
| 2026-12-05 | 建立方案与进度台账 | DevEco Code |
| 2026-12-05 | 完成 router → Navigation + 系统路由表迁移，构建通过 | DevEco Code |
