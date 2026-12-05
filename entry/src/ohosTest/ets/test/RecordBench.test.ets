import { describe, it, expect } from '@ohos/hypium';
import { relationalStore } from '@kit.ArkData';
import { abilityDelegatorRegistry } from '@kit.TestKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { LifeRecord } from '../../../main/ets/model/RecordModel';

const BENCH_DB: string = 'recordlife_bench.db';

const SQL_CREATE_RECORDS: string =
  'CREATE TABLE IF NOT EXISTS records (' +
  'id TEXT PRIMARY KEY, ' +
  'timestamp INTEGER NOT NULL, ' +
  'updated_at INTEGER, ' +
  'content TEXT NOT NULL, ' +
  'mood TEXT, ' +
  'is_pinned INTEGER NOT NULL DEFAULT 0, ' +
  'tags_json TEXT NOT NULL DEFAULT \'[]\', ' +
  'image_paths_json TEXT NOT NULL DEFAULT \'[]\', ' +
  'image_cloud_keys_json TEXT NOT NULL DEFAULT \'[]\')';

function buildRecords(count: number): LifeRecord[] {
  const records: LifeRecord[] = [];
  const base = 1700000000000;
  for (let i = 0; i < count; i++) {
    const record: LifeRecord = {
      id: 'bench_' + i,
      timestamp: base + i * 1000,
      content: 'bench content ' + i + ' 今天记录了生活',
      mood: i % 2 === 0 ? 'happy' : 'calm',
      isPinned: i % 100 === 0,
      tags: ['tag_a', 'tag_b'],
      imagePaths: i % 10 === 0 ? ['/data/bench/' + i + '.jpg'] : [],
      comments: i % 5 === 0
        ? [{ id: 'c_' + i, content: 'comment ' + i, timestamp: base + i * 1000 + 1 }]
        : []
    };
    records.push(record);
  }
  return records;
}

function toBucket(record: LifeRecord): relationalStore.ValuesBucket {
  const bucket: relationalStore.ValuesBucket = {
    'id': record.id,
    'timestamp': record.timestamp,
    'updated_at': record.updatedAt === undefined ? null : record.updatedAt,
    'content': record.content,
    'mood': record.mood === undefined ? null : record.mood,
    'is_pinned': record.isPinned === true ? 1 : 0,
    'tags_json': JSON.stringify(record.tags ? record.tags : []),
    'image_paths_json': JSON.stringify(record.imagePaths ? record.imagePaths : []),
    'image_cloud_keys_json': JSON.stringify(record.imageCloudKeys ? record.imageCloudKeys : [])
  };
  return bucket;
}

async function runBench(count: number): Promise<void> {
  const appContext = abilityDelegatorRegistry.getAbilityDelegator().getAppContext();
  const context = appContext.createModuleContext('entry');
  try {
    await relationalStore.deleteRdbStore(context, BENCH_DB);
  } catch (error) {
    hilog.info(0x0000, 'RecordBench', '%{public}s', 'bench db not exist, skip delete');
  }

  const config: relationalStore.StoreConfig = {
    name: BENCH_DB,
    securityLevel: relationalStore.SecurityLevel.S1
  };
  const store = await relationalStore.getRdbStore(context, config);
  await store.executeSql(SQL_CREATE_RECORDS);

  const records = buildRecords(count);
  const writeStart = Date.now();
  const tx = await store.createTransaction();
  try {
    await tx.delete(new relationalStore.RdbPredicates('records'));
    for (const record of records) {
      await tx.insert('records', toBucket(record), relationalStore.ConflictResolution.ON_CONFLICT_REPLACE);
    }
    await tx.commit();
  } catch (error) {
    await tx.rollback();
    hilog.error(0x0000, 'RecordBench', '%{public}s', 'bench write failed: ' + JSON.stringify(error));
    throw new Error('RecordBench write failed');
  }
  const writeMs = Date.now() - writeStart;

  const readStart = Date.now();
  const rs = await store.querySql('SELECT * FROM records ORDER BY timestamp DESC');
  let rowCount = 0;
  try {
    while (rs.goToNextRow()) {
      rowCount++;
    }
  } finally {
    rs.close();
  }
  const readMs = Date.now() - readStart;

  hilog.info(0x0000, 'RecordBench', '%{public}s',
    'n=' + count + ' write=' + writeMs + 'ms read=' + readMs + 'ms rows=' + rowCount);

  expect(rowCount).assertEqual(count);

  try {
    await relationalStore.deleteRdbStore(context, BENCH_DB);
  } catch (error) {
    hilog.info(0x0000, 'RecordBench', '%{public}s', 'bench db delete failed after run');
  }
}

export default function recordBenchTest() {
  describe('RecordBench', () => {
    it('writeRead1000', 0, async () => {
      await runBench(1000);
    });

    it('writeRead5000', 0, async () => {
      await runBench(5000);
    });
  });
}
