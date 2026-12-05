# 05 · 主线程 IO 与性能方案（同步 fileIo → 异步 / TaskPool）

> 优先级：P2 · 预估 2~3 人日 · 依赖：建议在主题 01 之后
> 进度见 [`05-io-performance-progress.md`](./05-io-performance-progress.md)

---

## 1. 背景与现状

> 先澄清：项目使用的 `fileIo` 来自 `@kit.CoreFileKit`，其底层就是 **`@ohos.file.fs`**（非已废弃的 `@ohos.fileio`），API 选择正确。问题不在「用错 API」，而在**大量同步调用运行在 UI 线程**。

主要同步 IO 分布（均为 `*Sync`）：

| 文件 | 典型调用 | 场景 |
|---|---|---|
| `service/ImageFileService.ets:32,41-49,124-126,169-181,238-257,272-278` | `openSync/copyFileSync/readSync/writeSync/unlinkSync/listFileSync` | 图片压缩、复制、缓存清理 |
| `service/BackupManager.ets:75-76,105-107,196-200,305-316` | `openSync/readSync/writeSync/statSync/unlinkSync/rmdirSync` | 备份打包/恢复/清理 |
| `service/CosService.ets:39-43,74,100-102` | `openSync/readSync/writeSync` | 上传读取、下载落盘 |
| `service/ZipTransferService.ets:30-38,66-74` | `openSync/readSync/writeSync` | 导入导出 zip |
| `service/StorageService.ets:38-41,105-136` | `listFileSync/statSync/unlinkSync` | 存储统计/缓存清理 |
| `viewmodel/NowViewModel.ets:371,763,772,807-808` | `accessSync/unlinkSync` | 上传后清理 |
| `service/ImageBase64Utils.ets`、`common/handlers/*` | 读写/压缩 | 图片 Base64、配置导入导出 |

**影响**：一次性备份大量图片、清理缓存、批量上传时，同步 IO 会阻塞 UI，表现为转圈卡顿、掉帧、甚至 ANR 风险。

---

## 2. 目标

1. 所有**可能耗时**的文件操作移出 UI 线程。
2. 优先用 `fileIo` 的 **Promise 异步版本**（`fs.open/read/write/copyFile/unlink/...`）。
3. CPU 密集 + IO 混合任务（图片压缩、zip、Base64）用 **TaskPool**（`@Concurrent`）。
4. 批量操作串行/限流，提供进度回调，保持现有 UI 反馈。
5. 不改变业务语义与错误处理（失败仍要正确提示）。

---

## 3. 技术方案

### 3.1 异步 fileIo

将 `xxxSync` 替换为 Promise 版本，`await` 调用：

```ts
// before
const file = fileIo.openSync(path, fileIo.OpenMode.READ_ONLY);
const stat = fileIo.statSync(file.fd);
fileIo.readSync(file.fd, buffer);
fileIo.closeSync(file);

// after
const file = await fileIo.open(path, fileIo.OpenMode.READ_ONLY);
try {
  const stat = await fileIo.stat(file.fd);
  await fileIo.read(file.fd, buffer);
} finally {
  await fileIo.close(file);
}
```

> `try/finally` 确保句柄关闭，避免泄漏（当前同步版本已有部分 `finally`，迁移时保留）。

### 3.2 TaskPool 承载 CPU/IO 混合任务

- 图片压缩/生成缩略图、zip 打包/解包、Base64 编解码等放到 `@Concurrent` 函数，`taskpool.execute` 调用。
- 传入/返回 **可序列化数据**（路径字符串、number、ArrayBuffer、普通对象），不传 UI 对象/context。
- 大批量文件处理采用**分批 + 限流**（如每批 4 个并发），完成后回主线程更新进度。

```ts
@Concurrent
async function compressBatch(paths: string[], quality: number): Promise<string[]> { /* ... */ }

const results = await taskpool.execute(compressBatch, paths, 80);
```

### 3.3 缓存与去重

- 沿用现有「本地压缩图 + 云端原图」策略。
- 缓存清理、重复上传去重逻辑改为异步并加节流，避免每次进入页面全量 `listFileSync`。
- 必要时用内存缓存（`Map`）减少重复 `stat`。

### 3.4 进度与可取消

- 长时间任务（备份/上传/导入）提供进度回调与取消入口。
- 页面销毁时置取消标记，避免回调更新已销毁组件。

---

## 4. 实施顺序

1. 低风险：`StorageService`、`NowViewModel` 的清理/`access/unlink` 改异步。
2. 中风险：`CosService` 上传读取、`ZipTransferService` 导入导出改异步。
3. 高风险（重点）：`ImageFileService`、`BackupManager` 分批 + TaskPool。
4. 回归：大相册备份/恢复、批量上传、缓存清理。

---

## 5. 风险

| 风险 | 等级 | 缓解 |
|---|---|---|
| 异步化引入竞态（同时读写同一文件） | 中 | 串行队列 / 文件锁标记 |
| TaskPool 数据不可序列化 | 中 | 只传基础类型/ArrayBuffer |
| 进度回调更新已销毁组件 | 中 | 生命周期取消标记 |
| 句柄未关闭泄漏 | 中 | 统一 `try/finally` |

---

## 6. 验收标准（DoD）

- [ ] 备份/恢复、批量上传期间 UI 可交互、无明显掉帧。
- [ ] 缓存清理不再阻塞进入页面。
- [ ] 文件句柄无泄漏（反复操作无 fd 增长）。
- [ ] 失败路径提示与旧版一致。
- [ ] `devecocli build` 通过。
