# 02 · 状态管理 V1 → V2 — 进度

> 方案见 [`02-state-v2.md`](./02-state-v2.md) · 状态：**进行中（试点完成，待人工回归）**
> 最近更新：2026-12-05

---

## 1. 状态总览

| 项 | 值 |
|---|---|
| 总体进度 | 55% |
| 试点组件 | ✅ `SettingIcon` / `SettingItem` |
| B1 设置类组件 | ✅ 全部迁移（5 个组件） |
| B2 通用/日历组件 | ✅ 全部迁移（8 文件） |
| 主题传递模式 | ✅ `@Param themeColors` + `@Event` 回调 |
| 真机 UI 回归 | 🟡 待人工验证 |

---

## 2. 批次进度

| 批次 | 范围 | 状态 | 备注 |
|---|---|---|---|
| 试点 | `SettingIcon`、`SettingItem` | ✅ 编译通过 | 见 §3 |
| B1 | `components/setting/*` 其余 | ✅ 编译通过 | `SettingItemWithAction/Info/Selector/Switch`、`SettingsGroupCard` |
| B2 | `components/common/*`、`components/calendar/*` | ✅ 编译通过 | AnimatedNumber/ImageViewer/SearchBar/TagSelector/TagDisplay/CalendarDayItem/CalendarMonthNavigator/CalendarView/CalendarSelectedRecords |
| B3 | `components/record/*`、`components/home/*` | 未开始 | |
| B4 | `pages/HomePage.ets` | 未开始 | |
| B5 | `pages/NowPage.ets` | 未开始 | |
| B6 | `pages/AccountPage.ets` + 二级页 | 未开始 | |
| B7 | `pages/Index.ets` | 未开始 | |

---

## 3. 试点改动

| 文件 | 变更 |
|---|---|
| `components/setting/SettingIcon.ets` | `@Component`→`@ComponentV2`；`icon/iconBg` 改 `@Param`；移除未使用的 `@StorageLink themeColors` |
| `components/setting/SettingItem.ets` | `@Component`→`@ComponentV2`；字段改 `@Param`；新增 `@Param themeColors` |
| `pages/AccountPage.ets` | 3 处 `SettingItem(...)` + 其余设置组件调用处增加 `themeColors` |
| `pages/MorePage.ets` | 6 处 `SettingItem(...)` + 其余设置组件调用处增加 `themeColors` |
| `SettingItemWithAction/Info/Selector/Switch` | `@Component→@ComponentV2`；字段 `@Param`；回调 `@Event`；`@StorageLink→@Param themeColors` |
| `SettingsGroupCard` | `@ComponentV2` + `@BuilderParam content` + `@Param themeColors` |
| `AnimatedNumber` / `AnimatedTimeValue` | `@ComponentV2`；`@Prop→@Param`；`@State→@Local`；`@Watch→@Monitor('number')` |
| `ImageViewer` | `@ComponentV2`；`@Prop→@Param`；`@State→@Local`；`onClose→@Event` |
| `CalendarSelectedRecords` | `@ComponentV2`；`@Prop→@Param`；回调 `@Event`（getter 在 V2 合法） |
| `RecordCard` / `StorageImagePage` | 调用 ImageViewer 时补传 `themeColors`；CalendarView 调用 CalendarSelectedRecords 补传 |
| `SearchBar` | `@Link→@Param + @Event`；去掉 `$$` 双向绑定，改 `onChange` 回调 |
| `TagSelector` / `TagDisplay` | `@Link→@Param + @Event`（`onSelectedTagIdsChange`）；`@State→@Local` |
| `CalendarDayItem` / `CalendarMonthNavigator` / `CalendarView` | `@Link→@Param + @Event`；`@Watch→@Monitor`；`@State→@Local` |
| `NowPage` / `EditRecordDialog` / `AddRecordSection` | SearchBar/TagSelector/CalendarView 调用处改为传值 + 回调 |

**关键约定（后续批次沿用）**

1. 一个 struct 整块 V1→V2，禁止混用装饰器。
2. V2 组件不直接读 V1 `@StorageLink`；主题等全局状态用 `@Param` 由父级传入。
3. V1 父组件在主题变化时会重建，从而更新 V2 子组件 `@Param`。
4. 逐组件迁移、逐批提交，可单批回退。

---

## 4. 验证记录

| 场景 | 方法 | 结果 | 日期 |
|---|---|---|---|
| 构建 | `devecocli build` | BUILD SUCCESSFUL | 2026-12-05 |
| 静态检查 | `arkts_check`（迁移文件） | 组件无错误；`$` 双向绑定语法为检查器误报，以构建为准 | 2026-12-05 |
| 设置项图标/文字显示 | 真机人工 | 待执行 | |
| 主题切换后设置项更新 | 真机人工 | 待执行 | |

---

## 5. 风险/遗留

| 项 | 说明 |
|---|---|
| 主题双轨 | 迁移期 V1 `AppStorage` 仍为唯一主题源；V2 仅经 `@Param` 消费 |
| `@BuilderParam` | ✅ 已验证 V2 支持 `@BuilderParam`（`SettingsGroupCard`） |
| `$$` 双向绑定 | 含 `bindSheet($$...)` 的组件迁移需确认 V2 写法 |

---

## 6. 变更记录

| 日期 | 变更 | 作者 |
|---|---|---|
| 2026-12-05 | 建立方案与进度台账 | DevEco Code |
| 2026-12-05 | 完成 V2 试点（SettingIcon/SettingItem）并构建通过 | DevEco Code |
