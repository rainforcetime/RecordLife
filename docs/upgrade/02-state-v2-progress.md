# 02 · 状态管理 V1 → V2 — 进度

> 方案见 [`02-state-v2.md`](./02-state-v2.md) · 状态：**未开始**

---

## 1. 状态总览

| 项 | 值 |
|---|---|
| 总体进度 | 0% |
| 当前批次 | 未开始 |
| 已完成组件 | 0 |
| 目标版本 | 3.1.0 起分批 |
| 依赖 | 主题 01 稳定（建议） |

---

## 2. 批次进度

| 批次 | 范围 | 状态 | PR/提交 | 备注 |
|---|---|---|---|---|
| 试点 | 2 个叶子组件评估 | 未开始 | | |
| B1 | `components/setting/*` | 未开始 | | |
| B2 | `components/common/*`、`components/calendar/*` | 未开始 | | |
| B3 | `components/record/*`、`components/home/*` | 未开始 | | |
| B4 | `pages/HomePage.ets` | 未开始 | | |
| B5 | `pages/NowPage.ets` | 未开始 | | |
| B6 | `pages/AccountPage.ets` + 二级页 | 未开始 | | |
| B7 | `pages/Index.ets` | 未开始 | | |

---

## 3. 全局状态迁移台账

| 状态 | 现载体 | 目标 | 状态 |
|---|---|---|---|
| `themeColors` | V1 AppStorage + `@StorageLink` | `@ObservedV2` 单例 / `AppStorageV2` | 未开始 |
| `privacyMode` | V1 AppStorage | V2 单例 | 未开始 |
| `homeVisible` | V1 AppStorage | V2 单例 / `@Monitor` | 未开始 |
| `isDarkMode` | V1 AppStorage | V2 单例 | 未开始 |
| `cardQuickRecord` | V1 AppStorage | V2 单例 / 事件 | 未开始 |

---

## 4. 验证记录

| 组件/页面 | 编译 | 手测刷新 | 截图对比 | 日期 |
|---|---|---|---|---|
| 试点组件 | 待执行 | | | |
| B1 | | | | |
| B4 HomePage | | | | |
| B5 NowPage | | | | |
| B6 AccountPage | | | | |

---

## 5. 风险登记

| 风险 | 状态 | 处理 |
|---|---|---|
| V1/V2 混用 | 未发生 | struct 整块切换 |
| 刷新时机差异 | 未发生 | 每批手测 |

---

## 6. 变更记录

| 日期 | 变更 | 作者 |
|---|---|---|
| 2026-12-05 | 建立方案与进度台账 | DevEco Code |
