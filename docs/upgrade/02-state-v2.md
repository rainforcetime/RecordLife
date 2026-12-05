# 02 · 状态管理 V1 → V2 渐进迁移方案

> 优先级：P0 · 预估 5~8 人日（分批）· 依赖：建议在主题 01 稳定后启动
> 进度见 [`02-state-v2-progress.md`](./02-state-v2-progress.md)

---

## 1. 背景与现状

全站使用 **V1 状态管理**（`@Component` + `@State`）：

- 页面：`pages/HomePage.ets`、`NowPage.ets`、`AccountPage.ets`、`DashboardPage.ets` 等大量 `@State`。
- 跨组件/跨页：`@StorageLink('themeColors')`、`@StorageLink('privacyMode')`、`@StorageLink('homeVisible')`、`@Watch`（`Index.ets:11`、`NowPage.ets:22-25,110`、`HomePage.ets:26-40`）。
- 父子传值：`@Prop` 深拷贝 + 「必须替换整个对象才能触发更新」的注释（`AccountPage.ets:183,226,349,374`）。
- 全局单例：`AppStorage` + 静态 ViewModel。

**V1 不是错误，而是「非新代码推荐」**：V2 提供更细粒度、更易推理的观测模型。当前痛点：

1. `@Prop` 深拷贝导致大对象频繁复制，且对嵌套字段变更不敏感，靠整体替换对象规避。
2. 状态散落在 `@State` + `AppStorage` + 静态单例三处，数据流不直观。
3. 新页面继续用 V1 会持续加深迁移成本。

---

## 2. 目标

1. 新页面/新组件**一律使用 V2**（`@ComponentV2`）。
2. 存量**按页面批量迁移**，单页可独立回退，不做一次性全量替换。
3. 消除「必须整体替换对象」的 `@Prop` 深拷贝用法。
4. 迁移后行为与视觉**零回归**，`devecocli build` 通过。

---

## 3. V1 → V2 映射表

| V1 | V2 | 说明 |
|---|---|---|
| `@Component` | `@ComponentV2` | 整个 struct 切换，**不可混用** |
| `@State` | `@Local` | 组件内部可变状态 |
| `@Prop` | `@Param`（只读）/ `@Once` | 父传子；需要本地可改且接受一次初始值用 `@Once` |
| `@Link` / `$$` | `@Param` + `@Event` 回调 / `!!` 双向 | V2 用事件回传替代双向绑定 |
| `@Provide` / `@Consume` | `@Provider` / `@Consumer` | |
| `@StorageLink` / `@StorageProp` | `AppStorageV2` + `@Local`/`@Param`；持久化用 `PersistenceV2` | V2 不再直接观察 V1 AppStorage |
| `@Watch` | `@Monitor` | 监听字段变化 |
| `@Observed` + `@ObjectLink` | `@ObservedV2` + `@Trace` | 类级/属性级观测 |
| 计算属性（方法） | `@Computed` | 派生值缓存 |

**禁用组合（迁移红线）**

- 一个 struct 内 V1 与 V2 装饰器混用 → 编译报错。
- V1 `@State` 持有 `@ObservedV2` 实例 → 不触发观测。
- `AppStorage.setOrCreate` 存 `@ObservedV2` 实例 → 不观测；V2 对象放 `AppStorageV2`/`PersistenceV2`。
- `@Component`（V1）内定义 getter → ArkTS 转换会丢弃，运行期崩溃；V2 不受影响，但迁移时统一改普通方法/`@Computed`。

---

## 4. 迁移策略

**逐文件、按依赖顺序**

1. **叶子组件优先**：`components/setting/*`、`components/common/*`、`components/calendar/*`。
2. **记录/首页组件**：`components/record/*`、`components/home/*`。
3. **页面**：`HomePage` → `NowPage` → `AccountPage` → 其余二级页。
4. **入口**：`Index.ets` 最后迁移（依赖子组件先就绪）。

**每页迁移步骤**

1. 改 `@Component` → `@ComponentV2`。
2. `@State` → `@Local`；仅父传子的改 `@Param`。
3. 双向绑定改 `@Param` + `@Event`；`$$` 改 `!!`（仅 V2 双向属性）。
4. `@Prop` 整体替换写法改为 `@Param` 引用 + `@Monitor` 局部更新。
5. `@StorageLink` 改为 `AppStorageV2` 单例 + `@Local` 引用，或用 `PersistenceV2` 持久化。
6. 编译 + 手测该页，提交独立 PR。
7. 更新对应进度表。

**全局主题/隐私状态的特殊处理**

当前 `themeColors`、`privacyMode`、`homeVisible` 通过 V1 `AppStorage` 广播。迁移时应：

- 新建 V2 全局状态类（`@ObservedV2` + `@Trace`），用 `AppStorageV2.connect()` 获取单例；
- 或保留 V1 `AppStorage` 仅在**未迁移的 V1 页面**使用，待全部迁移后再移除；
- 过渡期禁止让 V2 组件依赖 V1 `@StorageLink`。

---

## 5. 分批计划与回退

| 批次 | 范围 | 可回退单位 |
|---|---|---|
| B1 | 设置类叶子组件 | 文件夹级 |
| B2 | 通用/日历组件 | 文件夹级 |
| B3 | 记录/首页组件 | 文件夹级 |
| B4 | HomePage | 单页 |
| B5 | NowPage | 单页 |
| B6 | AccountPage + 二级页 | 单页 |
| B7 | Index 入口 | 单页 |

每批独立提交，失败直接 revert 该批，不影响其他页面。

---

## 6. 风险

| 风险 | 等级 | 缓解 |
|---|---|---|
| V1/V2 混用编译错误 | 高 | 按 struct 整块切换，禁止逐个装饰器改 |
| 行为差异（刷新时机/深拷贝语义） | 高 | 每批手测 + 关键页截图对比 |
| 全局状态双轨期不一致 | 中 | 明确「V2 组件不读 V1 AppStorage」边界 |
| 工作量被低估 | 中 | 先做 2 个组件试点评估真实成本 |

---

## 7. 验收标准（DoD）

- [ ] 试点组件（2 个）完成 V2 迁移且无回归。
- [ ] 每批 `devecocli build` 通过。
- [ ] 迁移页面状态刷新正确（编辑/删除/筛选/主题切换）。
- [ ] 全站无 V1/V2 装饰器混用的 struct。
- [ ] 新代码规范写入 `docs/technical-reference.md`：新页面必须 V2。
