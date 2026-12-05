# 03 · 路由与上下文 — 进度

> 方案见 [`03-routing.md`](./03-routing.md) · 状态：**未开始**

---

## 1. 状态总览

| 项 | 值 |
|---|---|
| 总体进度 | 0% |
| 已迁移二级页 | 0 / 6 |
| 全局 context 清理 | 未开始 |
| 目标版本 | 3.1.0 |

---

## 2. 页面迁移台账

| 页面 | 现跳转 | 根节点改 NavDestination | 路由注册 | 状态 |
|---|---|---|---|---|
| AboutPage | push/back | 待改 | 待注册 | 未开始 |
| DashboardPage | back | 待改 | 待注册 | 未开始 |
| TagManagementPage | back | 待改 | 待注册 | 未开始 |
| CloudStoragePage | back | 待改 | 待注册 | 未开始 |
| StorageImagePage | back | 待改 | 待注册 | 未开始 |
| MorePage | push/back | 待改 | 待注册 | 未开始 |
| GuidePage | replaceUrl | 保留独立入口 | — | 未开始 |
| Index | 主框架 | 接 Navigation | — | 未开始 |

---

## 3. 跳转调用清理

| 文件:行 | 方法 | 替换为 | 状态 |
|---|---|---|---|
| AccountPage.ets:392 | pushUrl | pushPathByName | 未开始 |
| AccountPage.ets:404 | pushUrl | pushPathByName | 未开始 |
| AccountPage.ets:416 | pushUrl | pushPathByName | 未开始 |
| AccountPage.ets:428 | pushUrl | pushPathByName | 未开始 |
| AccountPage.ets:440 | pushUrl | pushPathByName | 未开始 |
| MorePage.ets:448 | pushUrl | pushPathByName | 未开始 |
| MorePage.ets:471 | back | pop | 未开始 |
| 其余 back 调用 | back | pop | 未开始 |
| GuidePage.ets:138 | replaceUrl | replacePathByName / loadContent | 未开始 |

---

## 4. 上下文清理台账

| 位置 | 现状 | 目标 | 状态 |
|---|---|---|---|
| EntryAbility.ets:15 | AppStorage 存 uiContext | 删除 | 未开始 |
| NowViewModel.ets:827 | getContext 读 AppStorage | 显式注入 | 未开始 |
| AccountViewModel.ets:469 | 同上 | 显式注入 | 未开始 |
| BackupManager.ets:324 | 同上 | 显式注入 | 未开始 |

---

## 5. 验证记录

| 场景 | 结果 | 日期 |
|---|---|---|
| 二级页进入/返回 | 待执行 | |
| 卡片快速记录 | 待执行 | |
| 首装引导分流 | 待执行 | |
| 返回键行为 | 待执行 | |

---

## 6. 变更记录

| 日期 | 变更 | 作者 |
|---|---|---|
| 2026-12-05 | 建立方案与进度台账 | DevEco Code |
