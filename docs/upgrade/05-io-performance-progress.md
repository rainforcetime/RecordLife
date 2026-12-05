# 05 · 主线程 IO 与性能 — 进度

> 方案见 [`05-io-performance.md`](./05-io-performance.md) · 状态：**未开始**

---

## 1. 状态总览

| 项 | 值 |
|---|---|
| 总体进度 | 0% |
| 已异步化文件 | 0 / 7 |
| TaskPool 接入 | 未开始 |
| 目标版本 | 3.1.x |

---

## 2. 文件迁移台账

| 文件 | 同步调用 | 策略 | 状态 |
|---|---|---|---|
| `service/StorageService.ets` | list/stat/unlink | 异步 | 未开始 |
| `viewmodel/NowViewModel.ets` | access/unlink | 异步 | 未开始 |
| `service/CosService.ets` | open/read/write | 异步 | 未开始 |
| `service/ZipTransferService.ets` | open/read/write | 异步 + TaskPool | 未开始 |
| `service/ImageFileService.ets` | open/copy/read/write | 异步 + TaskPool | 未开始 |
| `service/BackupManager.ets` | open/read/write/stat/unlink | 异步 + 分批 | 未开始 |
| `service/ImageBase64Utils.ets` / handlers | 读写/压缩 | 异步 + TaskPool | 未开始 |

---

## 3. 验证记录

| 场景 | 指标 | 结果 | 日期 |
|---|---|---|---|
| 大相册备份 | 是否卡顿 | 待执行 | |
| 备份恢复 | 是否卡顿 | 待执行 | |
| 批量上传 | 进度/交互 | 待执行 | |
| 缓存清理 | 进入页面耗时 | 待执行 | |
| 句柄泄漏 | fd 计数 | 待执行 | |

---

## 4. 风险登记

| 风险 | 状态 | 处理 |
|---|---|---|
| 异步竞态 | 未发生 | 串行队列 |
| 句柄泄漏 | 未发生 | try/finally |

---

## 5. 变更记录

| 日期 | 变更 | 作者 |
|---|---|---|
| 2026-12-05 | 建立方案与进度台账 | DevEco Code |
