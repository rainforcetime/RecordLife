# 01 · 数据存储现代化方案（Preferences → RelationalStore）

> 优先级：P0 · 预估 3~4 人日 · 依赖：无
> 进度见 [`01-storage-progress.md`](./01-storage-progress.md)

---

## 1. 背景与现状

当前所有记录以**单个 JSON 字符串**存放在 Preferences：

- `entry/src/main/ets/repository/RecordRepository.ets:40-51`
  `saveRecords()` 每次 `JSON.stringify(records)` 后整串覆盖写入 `now_page_records / life_records`。
- `getRecords()`（同文件 `:22-34`）把整串 `JSON.parse` 成 `LifeRecord[]`。
- `LifeRecord`（`model/RecordModel.ets:5-23`）含正文、标签、心情、图片路径、云端 key、`comments[]` 等，随使用持续增长。
- 调用方分散在 15+ 处（`NowViewModel`、`AboutPage`、`AccountViewModel`、`StorageImagePage`、`BackupManager`、`MorePageConfigHandler`、`MorePageBackupHandler` 等，共 68 处引用）。

已核实（本机 SDK `@ohos.data.preferences.d.ts`）：当前 `MAX_VALUE_LENGTH = 16MB`、`MAX_KEY_LENGTH = 1024`。因此**短期不会因 8KB 旧限制崩溃**，但存在结构性问题：

| 问题 | 影响 |
|---|---|
| 全量读 / 全量写 | 记录越多，保存与启动越慢，写放大 |
| 无索引、无查询能力 | 搜索、按月统计需全量加载后在内存过滤 |
| 单值 16MB 上限 | 图片路径+评论累积到一定量会写失败，且 `catch` 后仅返回 false（静默丢数据） |
| 无 schema/迁移机制 | 字段兼容全靠 `?` 可选与 `as`，演进脆弱 |
| 内存常驻全量 | 大记录集下内存与 GC 压力 |

> 结论：不迁移会在「重度用户」场景下持续劣化，且 16MB 触顶是潜在数据丢失点。

---

## 2. 目标

1. 记录写入变为**增量/按行**，不受单 Value 上限约束。
2. 支持按时间范围、标签、心情、关键词的**索引查询**，冷启动只加载首屏。
3. 保持 `RecordRepository` **对外方法签名不变**，调用方零改动。
4. 提供**可回滚的一次性迁移**：旧 Preferences 数据自动迁移，失败回退旧源。
5. 保证「新装 / 升级 / 导入备份」三条路径数据一致。

---

## 3. 方案选型

| 方案 | 优点 | 缺点 | 结论 |
|---|---|---|---|
| A. 保持 Preferences | 零改动 | 全量读写、16MB 上限、无查询 | ❌ |
| B. 一条记录一个 JSON 文件 | 简单、天然增量 | 仍需自行建索引、遍历目录统计 | 备选 |
| C. **RelationalStore（SQLite）** | 行级增删改查、索引、事务、`@kit.ArkData` 原生 | 需设计表结构与迁移 | ✅ **推荐** |

选 C：`relationalStore` 已在 `@kit.ArkData` 中，无需新增依赖；且偏好页/看板所需的聚合统计可直接用 SQL。

---

## 4. 表结构设计

数据库：`recordlife.db` · `securityLevel: S1` · 版本号用 `store.version` 管理。

```sql
-- 记录主表
CREATE TABLE IF NOT EXISTS records (
  id TEXT PRIMARY KEY,
  timestamp INTEGER NOT NULL,          -- 创建时间（ms）
  updated_at INTEGER,                  -- 最后修改（ms，可空）
  content TEXT NOT NULL,
  mood TEXT,
  is_pinned INTEGER NOT NULL DEFAULT 0,
  tags_json TEXT NOT NULL DEFAULT '[]',        -- 标签 id 数组，JSON
  image_paths_json TEXT NOT NULL DEFAULT '[]', -- 本地图片路径
  image_cloud_keys_json TEXT NOT NULL DEFAULT '[]'
);
CREATE INDEX IF NOT EXISTS idx_records_ts ON records(timestamp DESC);
CREATE INDEX IF NOT EXISTS idx_records_updated ON records(updated_at DESC);

-- 追加想法（评论）子表
CREATE TABLE IF NOT EXISTS comments (
  id TEXT PRIMARY KEY,
  record_id TEXT NOT NULL,
  content TEXT NOT NULL,
  timestamp INTEGER NOT NULL,
  FOREIGN KEY(record_id) REFERENCES records(id) ON DELETE CASCADE
);
CREATE INDEX IF NOT EXISTS idx_comments_record ON comments(record_id, timestamp ASC);
```

> 标签/图片路径用 JSON 列而非关联表：当前无「按单图检索」需求，避免过度设计；后续若需要可按 `tags_json` 迁出 `record_tags` 关联表（版本升级）。

元数据键（沿用 Preferences 或并入 DB `meta` 表）：`sample_data_initialized`、`storage_schema_version`、`migrated_from_prefs`。

---

## 5. 接口与实现设计

保持 `RecordRepository` 静态方法签名不变，内部替换为 RDB：

```ts
// 现有调用方无需改动
static async getRecords(context: common.Context): Promise<LifeRecord[]>
static async saveRecords(context: common.Context, records: LifeRecord[]): Promise<boolean>
static async clearRecords(context: common.Context): Promise<boolean>
static async isSampleDataInitialized(context: common.Context): Promise<boolean>
static async markSampleDataInitialized(context: common.Context): Promise<void>
static async clearSampleDataFlag(context: common.Context): Promise<void>
```

内部新增：

```ts
private static async getStore(context: common.Context): Promise<relationalStore.RdbStore>
private static async migrateFromPreferences(context, store): Promise<void>  // 一次性
private static async upsertAll(store, records): Promise<void>               // 事务内批量
static async queryByRange(context, startMs, endMs): Promise<LifeRecord[]>   // 新增（可选）
static async search(context, keyword): Promise<LifeRecord[]>                // 新增（可选）
```

**关键点**

- `getStore` 单例缓存 `RdbStore`，首次创建表并检查 `store.version`。
- `saveRecords` 改为事务：对比新旧集合做 `insert / update / delete` 增量，而非全删全插（减少写放大）；数据量大时可先全量替换于事务中以保证一致性（首版可简单实现，后续优化）。
- `getRecords` 首版仍返回全量（保证调用方语义），但内部走 `query` + 组装 comments；后续提供分页接口供时间线使用。
- 评论用子表，读取时按 `record_id` 批量 `IN` 查询后内存拼装，避免 N+1。

---

## 6. 迁移与回滚

**迁移流程（首次启动、DB 为空且存在旧键时）**

1. 读取 Preferences `life_records`。
2. 解析为 `LifeRecord[]`；解析失败则记录日志、**不迁移**、回退读旧源。
3. 事务写入 DB，成功后置 `migrated_from_prefs = true` 与 `storage_schema_version = 1`。
4. 保留旧 Preferences 键，**不删除**（至少保留一个版本），供回滚。
5. 后续读取优先 DB；若 DB 打开失败且旧键存在，回退 Preferences 读取。

**回滚策略**：功能开关 `AppStorage/配置 storage_engine = 'rdb' | 'prefs'`；异常时切回 `prefs`，用户数据不受影响。回滚代码保留一个版本后移除。

**备份/导入兼容**

- `BackupManager`（`service/BackupManager.ets:80,291`）与导入路径继续通过 `getRecords/saveRecords`，天然兼容。
- 备份文件格式不变（仍导出 `LifeRecord[]` JSON），不引入数据库文件级备份，避免跨版本不可读。

---

## 7. 实施步骤

1. 新增 `RdbHelper`（建库/建表/版本迁移）与 `RecordDao`（SQL 封装），不改调用方。
2. 重写 `RecordRepository` 内部实现，加入 `saveRecords` 事务与迁移。
3. 在 `EntryAbility.onCreate` 或首次 `getRecords` 时触发迁移（幂等）。
4. 补齐 `isSampleDataInitialized` 等标记读写到 DB `meta` 表（或保留 Preferences）。
5. 增加可选查询接口，逐步把搜索/看板从「全量内存过滤」切到 SQL（独立小步）。
6. 压测：构造 1000 / 5000 条记录，验证启动、保存、搜索耗时。

---

## 8. 风险

| 风险 | 等级 | 缓解 |
|---|---|---|
| 迁移中断导致数据不一致 | 高 | 事务 + 旧键保留 + 失败回退 |
| 并发读写（定时器/上传回调） | 中 | RDB 事务串行；关键写加内存锁 |
| JSON 列与对象映射出错 | 中 | 统一 `toRow/fromRow`，补单测 |
| 旧版本回滚后 DB 数据丢失 | 中 | 保留 Preferences 键至下一版本 |

---

## 9. 验收标准（DoD）

- [ ] `devecocli build` 通过。
- [ ] 新装：无旧数据，DB 正常创建，示例数据写入 DB。
- [ ] 升级：旧 Preferences 数据 100% 迁移，记录数/内容/评论/图片路径一致。
- [ ] 导入备份：旧格式 JSON 导入后落 DB，字段完整。
- [ ] 1000 条记录下冷启动「此刻」页首屏不劣于迁移前。
- [ ] `clearRecords` 清空 DB 且重置示例标记。
- [ ] 回滚开关可切回 Preferences 读取。
