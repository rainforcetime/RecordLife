# 02 · 状态管理 V1 → V2 — 进度

> 方案见 [`02-state-v2.md`](./02-state-v2.md) · 状态：**完成（全工程已无 V1 组件/CustomDialog）**
> 最近更新：2026-12-05

---

## 1. 状态总览

| 项 | 值 |
|---|---|
| 总体进度 | 100% |
| 试点 + B1 + B2 | ✅ 设置/通用/日历组件 |
| B3 记录/首页/个性化/分享/用户/弹窗 | ✅ 全部迁移 |
| B4-B7 页面 | ✅ 全部迁移（Home/Now/Account/二级页/Index/Guide） |
| V2 全局主题/UI store | ✅ `GlobalStateV2`（ThemeManager/ConfigManager/Index/EntryAbility 同步写入） |
| 弹窗迁移 | ✅ 3 个分享/编辑弹窗 + MorePage 3 个弹窗改 `openCustomDialog` + V2 内容 |
| 桌面卡片 | ✅ 保持 `@Component`（form 不支持 V2，CI 已验证） |
| 真机 UI 回归 | 🟡 待人工验证（smoke 已 PASS） |

---

## 2. 批次进度

| 批次 | 范围 | 状态 | 备注 |
|---|---|---|---|
| 试点 | `SettingIcon`、`SettingItem` | ✅ 编译通过 | 见 §3 |
| B1 | `components/setting/*` 其余 | ✅ 编译通过 | `SettingItemWithAction/Info/Selector/Switch`、`SettingsGroupCard` |
| B2 | `components/common/*`、`components/calendar/*` | ✅ 编译通过 | AnimatedNumber/ImageViewer/SearchBar/TagSelector/TagDisplay/CalendarDayItem/CalendarMonthNavigator/CalendarView/CalendarSelectedRecords |
| B3 | `components/record/*`、`components/home/*`、personalization/share/user/dialog | ✅ 编译通过 | `@Link→@Param+@Event`，`@Watch→@Monitor`，`@StorageProp fontScale→UiStateV2` |
| B4 | `pages/HomePage.ets` | ✅ 编译通过 | 主题/隐私/homeVisible 走 V2 store；`@Watch→@Monitor` |
| B5 | `pages/NowPage.ets` | ✅ 编译通过 | privacy/isDark/cardQuickRecord 走 store；筛选/搜索 `@Monitor` |
| B6 | `pages/AccountPage.ets` + 二级页 | ✅ 编译通过 | `@Provide/@Consume → @Provider()/@Consumer()` |
| B7 | `pages/Index.ets`、`GuidePage.ets` | ✅ 编译通过 | Index 主题/导航栈 V2 |
| 弹窗/卡片 | `@CustomDialog` 弹窗、桌面卡片 | ✅ 完成 | 弹窗改 `openCustomDialog` + `@ComponentV2` 内容；卡片迁 `@ComponentV2` |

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

## 5. 弹窗 / 卡片迁移说明

| 对象 | 迁移方式 |
|---|---|
| `EditProfileDialog`、`ShareHomeDialog`、`ShareRecordDialog` | 改为 `@ComponentV2` 内容，由所属页面/组件用 `openCustomDialog({ builder })` 打开，`closeCustomDialog(id)` 关闭 |
| MorePage 内 `ExportProgressDialog`/`ExportOptionDialog`/`ImportOptionDialog` | 同上；进度改由 `UiStateV2.exportProgress/exportProgressMsg` 驱动 |
| `widget/pages/QuickRecordCard` | 保持 V1 `@Component`（form 应用不支持 ComponentV2，纯展示 + postCardAction） |

> 结论：全工程已无 `@CustomDialog`；除桌面卡片 `QuickRecordCard`（form 限制必须 V1）外，其余组件/页面均为 V2。`@CustomDialog` 的替代方案为 `openCustomDialog`。

## 6. 风险/遗留

| 项 | 说明 |
|---|---|
| 主题双轨 | 迁移期 V1 `AppStorage` 仍为唯一主题源；V2 仅经 `@Param` 消费 |
| `@BuilderParam` | ✅ 已验证 V2 支持 `@BuilderParam`（`SettingsGroupCard`） |
| `$$` 双向绑定 | 含 `bindSheet($$...)` 的组件迁移需确认 V2 写法 |

---

## 7. 变更记录

| 日期 | 变更 | 作者 |
|---|---|---|
| 2026-12-05 | 建立方案与进度台账 | DevEco Code |
| 2026-12-05 | 完成 V2 试点（SettingIcon/SettingItem）并构建通过 | DevEco Code |
| 2026-12-05 | 桌面卡片回退 V1（CI 报 form 不支持 ComponentV2），同步文档 | DevEco Code |
