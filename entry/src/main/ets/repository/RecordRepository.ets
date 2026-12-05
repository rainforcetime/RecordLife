/**
 * 记录数据仓库层
 * 持久化：RelationalStore（SQLite）为主，Preferences 作为一次性迁移来源与失败回退。
 *
 * 对外方法签名保持不变，调用方（viewmodel / handler / manager）零改动。
 * 表结构：records（主表）+ comments（追加想法子表）。
 */

import { relationalStore, preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { LifeRecord, CommentItem } from '../model/RecordModel';
import { Logger } from '../common/utils/Logger'

const DB_NAME: string = 'recordlife.db';
const TABLE_RECORDS: string = 'records';
const TABLE_COMMENTS: string = 'comments';

const SQL_CREATE_RECORDS: string =
  'CREATE TABLE IF NOT EXISTS records (' +
  'id TEXT PRIMARY KEY, ' +
  'timestamp INTEGER NOT NULL, ' +
  'updated_at INTEGER, ' +
  'content TEXT NOT NULL, ' +
  'mood TEXT, ' +
  'is_pinned INTEGER NOT NULL DEFAULT 0, ' +
  'tags_json TEXT NOT NULL DEFAULT \'[]\', ' +
  'image_paths_json TEXT NOT NULL DEFAULT \'[]\')';

const SQL_CREATE_COMMENTS: string =
  'CREATE TABLE IF NOT EXISTS comments (' +
  'id TEXT PRIMARY KEY, ' +
  'record_id TEXT NOT NULL, ' +
  'content TEXT NOT NULL, ' +
  'timestamp INTEGER NOT NULL)';

const SQL_INDEX_RECORDS_TS: string = 'CREATE INDEX IF NOT EXISTS idx_records_ts ON records(timestamp DESC)';
const SQL_INDEX_RECORDS_UPDATED: string = 'CREATE INDEX IF NOT EXISTS idx_records_updated ON records(updated_at DESC)';
const SQL_INDEX_COMMENTS_RECORD: string = 'CREATE INDEX IF NOT EXISTS idx_comments_record ON comments(record_id, timestamp ASC)';

export class RecordRepository {
  private static readonly STORE_NAME = 'now_page_records';
  private static readonly RECORDS_KEY = 'life_records';
  private static readonly SAMPLE_FLAG_KEY = 'sample_data_initialized';
  private static readonly MIGRATED_KEY = 'rdb_migrated_v1';

  private static storePromise: Promise<relationalStore.RdbStore> | null = null;
  // RDB 不可用时的运行期回退开关：读取/写入回退到 Preferences
  private static forcePrefs: boolean = false;

  // ==================== 记录读写（对外接口不变） ====================

  /**
   * 从存储加载全部记录（已反序列化）
   */
  static async getRecords(context: common.Context): Promise<LifeRecord[]> {
    if (RecordRepository.forcePrefs) {
      return RecordRepository.readFromPreferences(context);
    }
    try {
      const store = await RecordRepository.getStore(context);
      return await RecordRepository.readAll(store);
    } catch (error) {
      Logger.error('[RecordRepository] RDB 读取失败，回退 Preferences: ' + JSON.stringify(error));
      RecordRepository.forcePrefs = true;
      return RecordRepository.readFromPreferences(context);
    }
  }

  /**
   * 保存记录列表（事务内全量替换，保证一致性）
   */
  static async saveRecords(context: common.Context, records: LifeRecord[]): Promise<boolean> {
    if (RecordRepository.forcePrefs) {
      return RecordRepository.saveToPreferences(context, records);
    }
    try {
      const store = await RecordRepository.getStore(context);
      return await RecordRepository.replaceAll(store, records);
    } catch (error) {
      Logger.error('[RecordRepository] RDB 保存失败，回退 Preferences: ' + JSON.stringify(error));
      RecordRepository.forcePrefs = true;
      return RecordRepository.saveToPreferences(context, records);
    }
  }

  /**
   * 清空全部记录（DB + 旧 Preferences 键），并标记迁移已完成，避免旧数据被再次迁入
   */
  static async clearRecords(context: common.Context): Promise<boolean> {
    let cleared = false;
    if (!RecordRepository.forcePrefs) {
      try {
        const store = await RecordRepository.getStore(context);
        const tx = await store.createTransaction();
        try {
          await tx.delete(new relationalStore.RdbPredicates(TABLE_COMMENTS));
          await tx.delete(new relationalStore.RdbPredicates(TABLE_RECORDS));
          await tx.commit();
          cleared = true;
        } catch (error) {
          try {
            await tx.rollback();
          } catch (rollbackError) {
            Logger.error('[RecordRepository] 清空记录回滚失败: ' + JSON.stringify(rollbackError));
          }
          Logger.error('[RecordRepository] 清空记录事务失败: ' + JSON.stringify(error));
        }
      } catch (error) {
        Logger.error('[RecordRepository] 清空记录失败: ' + JSON.stringify(error));
      }
    }
    // 无论 DB 是否成功，都清理旧键并置迁移标记，防止旧数据回流
    try {
      const prefs = await preferences.getPreferences(context, RecordRepository.STORE_NAME);
      await prefs.put(RecordRepository.RECORDS_KEY, '');
      await prefs.put(RecordRepository.MIGRATED_KEY, true);
      await prefs.flush();
    } catch (error) {
      Logger.error('[RecordRepository] 清理 Preferences 记录失败: ' + JSON.stringify(error));
    }
    return cleared;
  }

  // ==================== 示例数据初始化标记（沿用 Preferences，小数据） ====================

  static async isSampleDataInitialized(context: common.Context): Promise<boolean> {
    try {
      const prefs = await preferences.getPreferences(context, RecordRepository.STORE_NAME);
      return await prefs.get(RecordRepository.SAMPLE_FLAG_KEY, false) as boolean;
    } catch (error) {
      Logger.error('[RecordRepository] 读取示例标记失败: ' + JSON.stringify(error));
      return false;
    }
  }

  static async markSampleDataInitialized(context: common.Context): Promise<void> {
    try {
      const prefs = await preferences.getPreferences(context, RecordRepository.STORE_NAME);
      await prefs.put(RecordRepository.SAMPLE_FLAG_KEY, true);
      await prefs.flush();
    } catch (error) {
      Logger.error('[RecordRepository] 写入示例标记失败: ' + JSON.stringify(error));
    }
  }

  static async clearSampleDataFlag(context: common.Context): Promise<void> {
    try {
      const prefs = await preferences.getPreferences(context, RecordRepository.STORE_NAME);
      await prefs.put(RecordRepository.SAMPLE_FLAG_KEY, false);
      await prefs.flush();
    } catch (error) {
      Logger.error('[RecordRepository] 清除示例标记失败: ' + JSON.stringify(error));
    }
  }

  // ==================== RDB 内部实现 ====================

  private static async getStore(context: common.Context): Promise<relationalStore.RdbStore> {
    if (!RecordRepository.storePromise) {
      RecordRepository.storePromise = RecordRepository.openStore(context);
    }
    try {
      return await RecordRepository.storePromise;
    } catch (error) {
      RecordRepository.storePromise = null;
      throw new Error('RecordRepository openStore failed: ' + JSON.stringify(error));
    }
  }

  private static async openStore(context: common.Context): Promise<relationalStore.RdbStore> {
    try {
      const config: relationalStore.StoreConfig = {
        name: DB_NAME,
        securityLevel: relationalStore.SecurityLevel.S1
      };
      const store = await relationalStore.getRdbStore(context, config);
      await store.executeSql(SQL_CREATE_RECORDS);
      await store.executeSql(SQL_CREATE_COMMENTS);
      await store.executeSql(SQL_INDEX_RECORDS_TS);
      await store.executeSql(SQL_INDEX_RECORDS_UPDATED);
      await store.executeSql(SQL_INDEX_COMMENTS_RECORD);
      store.version = 1;
      await RecordRepository.migrateFromPreferences(context, store);
      return store;
    } catch (error) {
      Logger.error('[RecordRepository] 打开数据库失败: ' + JSON.stringify(error));
      throw new Error('RecordRepository.openStore failed');
    }
  }

  // 首次使用：把旧 Preferences 中的记录一次性迁入 DB（幂等）
  private static async migrateFromPreferences(context: common.Context, store: relationalStore.RdbStore): Promise<void> {
    try {
    const prefs = await preferences.getPreferences(context, RecordRepository.STORE_NAME);
    const migrated = await prefs.get(RecordRepository.MIGRATED_KEY, false) as boolean;
    if (migrated) {
      return;
    }

    // DB 已有数据则直接标记，避免覆盖
    const count = await RecordRepository.countRecords(store);
    if (count > 0) {
      await prefs.put(RecordRepository.MIGRATED_KEY, true);
      await prefs.flush();
      return;
    }

    const recordsStr = await prefs.get(RecordRepository.RECORDS_KEY, '') as string;
    if (!recordsStr) {
      await prefs.put(RecordRepository.MIGRATED_KEY, true);
      await prefs.flush();
      return;
    }

    let legacyRecords: LifeRecord[] = [];
    try {
      legacyRecords = JSON.parse(recordsStr) as LifeRecord[];
    } catch (error) {
      Logger.error('[RecordRepository] 旧记录解析失败，暂不迁移: ' + JSON.stringify(error));
      return;
    }
    if (legacyRecords.length === 0) {
      await prefs.put(RecordRepository.MIGRATED_KEY, true);
      await prefs.flush();
      return;
    }

    const ok = await RecordRepository.replaceAll(store, legacyRecords);
    if (ok) {
      await prefs.put(RecordRepository.MIGRATED_KEY, true);
      await prefs.flush();
      Logger.info('[RecordRepository] Preferences → RDB 迁移完成，数量: ' + legacyRecords.length);
    }
    } catch (error) {
      Logger.error('[RecordRepository] Preferences 迁移失败: ' + JSON.stringify(error));
    }
  }

  private static async countRecords(store: relationalStore.RdbStore): Promise<number> {
    let rs: relationalStore.ResultSet | null = null;
    try {
      rs = await store.querySql('SELECT COUNT(*) AS cnt FROM records');
      if (rs.goToNextRow()) {
        return rs.getLong(rs.getColumnIndex('cnt'));
      }
      return 0;
    } catch (error) {
      Logger.error('[RecordRepository] 统计记录数失败: ' + JSON.stringify(error));
      throw new Error('RecordRepository.countRecords failed');
    } finally {
      if (rs) {
        try {
          rs.close();
        } catch (closeError) {
          Logger.error('[RecordRepository] 关闭计数结果集失败: ' + JSON.stringify(closeError));
        }
      }
    }
  }

  private static async readAll(store: relationalStore.RdbStore): Promise<LifeRecord[]> {
    const records: LifeRecord[] = [];
    let rs: relationalStore.ResultSet | null = null;
    try {
      rs = await store.querySql('SELECT * FROM records ORDER BY timestamp DESC');
      while (rs.goToNextRow()) {
        records.push(RecordRepository.fromRow(rs));
      }
    } catch (error) {
      Logger.error('[RecordRepository] 读取记录失败: ' + JSON.stringify(error));
      throw new Error('RecordRepository.readAll records failed');
    } finally {
      if (rs) {
        try {
          rs.close();
        } catch (closeError) {
          Logger.error('[RecordRepository] 关闭记录结果集失败: ' + JSON.stringify(closeError));
        }
      }
    }

    // 一次性取出全部评论，按 record_id 分组后内存拼装（避免 N+1）
    const commentsByRecord = new Map<string, CommentItem[]>();
    let crs: relationalStore.ResultSet | null = null;
    try {
      crs = await store.querySql('SELECT * FROM comments ORDER BY timestamp ASC');
      while (crs.goToNextRow()) {
        try {
          const item: CommentItem = {
            id: crs.getString(crs.getColumnIndex('id')),
            content: crs.getString(crs.getColumnIndex('content')),
            timestamp: crs.getLong(crs.getColumnIndex('timestamp'))
          };
          const recordId = crs.getString(crs.getColumnIndex('record_id'));
          const list = commentsByRecord.get(recordId);
          if (list) {
            list.push(item);
          } else {
            commentsByRecord.set(recordId, [item]);
          }
        } catch (rowError) {
          Logger.error('[RecordRepository] 读取评论行失败: ' + JSON.stringify(rowError));
        }
      }
    } catch (error) {
      Logger.error('[RecordRepository] 读取评论失败: ' + JSON.stringify(error));
      throw new Error('RecordRepository.readAll comments failed');
    } finally {
      if (crs) {
        try {
          crs.close();
        } catch (closeError) {
          Logger.error('[RecordRepository] 关闭评论结果集失败: ' + JSON.stringify(closeError));
        }
      }
    }

    for (const record of records) {
      const comments = commentsByRecord.get(record.id);
      if (comments && comments.length > 0) {
        record.comments = comments;
      }
    }
    return records;
  }

  private static fromRow(rs: relationalStore.ResultSet): LifeRecord {
    try {
      const updatedIdx = rs.getColumnIndex('updated_at');
      const moodIdx = rs.getColumnIndex('mood');
      const record: LifeRecord = {
        id: rs.getString(rs.getColumnIndex('id')),
        timestamp: rs.getLong(rs.getColumnIndex('timestamp')),
        content: rs.getString(rs.getColumnIndex('content')),
        updatedAt: rs.isColumnNull(updatedIdx) ? undefined : rs.getLong(updatedIdx),
        mood: rs.isColumnNull(moodIdx) ? undefined : rs.getString(moodIdx),
        isPinned: rs.getLong(rs.getColumnIndex('is_pinned')) === 1,
        tags: RecordRepository.parseArray(rs.getString(rs.getColumnIndex('tags_json'))),
        imagePaths: RecordRepository.parseArray(rs.getString(rs.getColumnIndex('image_paths_json')))
      };
      return record;
    } catch (error) {
      Logger.error('[RecordRepository] 读取行失败: ' + JSON.stringify(error));
      throw new Error('RecordRepository.fromRow failed');
    }
  }

  private static parseArray(json: string): string[] | undefined {
    try {
      const arr = JSON.parse(json) as string[];
      return arr.length > 0 ? arr : undefined;
    } catch (error) {
      return undefined;
    }
  }

  private static toRecordBucket(record: LifeRecord): relationalStore.ValuesBucket {
    const bucket: relationalStore.ValuesBucket = {
      'id': record.id,
      'timestamp': record.timestamp,
      'updated_at': record.updatedAt === undefined ? null : record.updatedAt,
      'content': record.content,
      'mood': record.mood === undefined ? null : record.mood,
      'is_pinned': record.isPinned === true ? 1 : 0,
      'tags_json': JSON.stringify(record.tags ? record.tags : []),
      'image_paths_json': JSON.stringify(record.imagePaths ? record.imagePaths : [])
    };
    return bucket;
  }

  private static toCommentBucket(recordId: string, comment: CommentItem): relationalStore.ValuesBucket {
    const bucket: relationalStore.ValuesBucket = {
      'id': comment.id,
      'record_id': recordId,
      'content': comment.content,
      'timestamp': comment.timestamp
    };
    return bucket;
  }

  // 事务内全量替换（首版实现，语义等价于原 Preferences 全量写入，但无单值大小上限）
  private static async replaceAll(store: relationalStore.RdbStore, records: LifeRecord[]): Promise<boolean> {
    let tx: relationalStore.Transaction | null = null;
    try {
      tx = await store.createTransaction();
      await tx.delete(new relationalStore.RdbPredicates(TABLE_COMMENTS));
      await tx.delete(new relationalStore.RdbPredicates(TABLE_RECORDS));
      for (const record of records) {
        await tx.insert(TABLE_RECORDS, RecordRepository.toRecordBucket(record),
          relationalStore.ConflictResolution.ON_CONFLICT_REPLACE);
        const comments = record.comments;
        if (comments) {
          for (const comment of comments) {
            await tx.insert(TABLE_COMMENTS, RecordRepository.toCommentBucket(record.id, comment),
              relationalStore.ConflictResolution.ON_CONFLICT_REPLACE);
          }
        }
      }
      await tx.commit();
      return true;
    } catch (error) {
      if (tx) {
        try {
          await tx.rollback();
        } catch (rollbackError) {
          Logger.error('[RecordRepository] RDB 回滚失败: ' + JSON.stringify(rollbackError));
        }
      }
      Logger.error('[RecordRepository] RDB 事务写入失败: ' + JSON.stringify(error));
      return false;
    }
  }

  // ==================== Preferences 回退实现 ====================

  private static async readFromPreferences(context: common.Context): Promise<LifeRecord[]> {
    try {
      const prefs = await preferences.getPreferences(context, RecordRepository.STORE_NAME);
      const recordsStr = await prefs.get(RecordRepository.RECORDS_KEY, '') as string;
      if (recordsStr) {
        return JSON.parse(recordsStr) as LifeRecord[];
      }
      return [];
    } catch (error) {
      Logger.error('[RecordRepository] Preferences 读取失败: ' + JSON.stringify(error));
      return [];
    }
  }

  private static async saveToPreferences(context: common.Context, records: LifeRecord[]): Promise<boolean> {
    try {
      const prefs = await preferences.getPreferences(context, RecordRepository.STORE_NAME);
      await prefs.put(RecordRepository.RECORDS_KEY, JSON.stringify(records));
      await prefs.flush();
      return true;
    } catch (error) {
      Logger.error('[RecordRepository] Preferences 保存失败: ' + JSON.stringify(error));
      return false;
    }
  }
}
