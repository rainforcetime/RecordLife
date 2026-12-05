# 07 · 界面显示优化 — 进度台账

> 方案见 [`07-ui-optimization.md`](./07-ui-optimization.md) · 状态：**UI-1（P0）已完成，UI-2/UI-3 待实施**
> 最近更新：2026-12-05

---

## 1. 状态总览

| 项 | 值 |
|---|---|
| 总体进度 | 40%（审计 + UI-1） |
| 源码 UI 审计 | ✅ 完成 |
| 问题清单（P0/P1/P2） | ✅ 完成（20 项） |
| 方案与批次划分 | ✅ 完成 |
| UI-1（P0） | ✅ 完成（构建通过；深色/大字体截图待复核） |
| UI-2（P1） | ⬜ 未开始 |
| UI-3（P2） | ⬜ 未开始 |
| 真机截图基线 | ⬜ 未采集 |
| 视觉矩阵验收 | ⬜ 未开始 |

> 基线：`devecocli build` 成功、Smoke PASS（功能可用；本主题只改显示层，不改业务逻辑）。

---

## 2. 问题台账

状态：`待修复` / `修复中` / `已修复` / `暂缓` / `非缺陷`

### P0

| ID | 问题 | 证据 | 状态 |
|---|---|---|---|
| UI-01 | 主题色/标签色上白字对比度不足（部分仅 1.1~2.5:1） | 新增 `ColorContrast`，已替换 TagSelector/FilterBar/HomePage/Guide/Now/AddRecord/EditRecord/Template/Mood/TagList/Calendar | ✅ 已修复 |
| UI-02 | 固定高度 + fp 字号，大字体裁切 | `TimeCard`/`CalendarMonthNavigator`/`CalendarDayItem` 已改 `constraintSize`/`maxFontScale`；Dashboard 110 环形文字余量充足 | ✅ 已修复 |
| UI-03 | 底部 TabBar 深色模式大概率残留浅色底 | `Index.ets` 已设 `barBackgroundColor(cardBackground)` | ✅ 已修复（待深色截图确认） |
| UI-04 | 弹窗宽度硬编码且规则不一 | Account/RecordCard 固定宽度改 `90%`；More 选项统一 `90%`；进度弹窗保留 `72%`（紧凑型、百分比安全） | ✅ 已修复 |
| UI-05 | 日历 8/9fp 极小字号 | 指示器 8→11fp、徽章 9→11fp，容器 14→16 | ✅ 已修复 |

### P1

| ID | 问题 | 证据 | 状态 |
|---|---|---|---|
| UI-06 | 多处触控目标 <44×44vp | `HomePage:547`、`NowPage:220-237`、`CalendarMonthNavigator:55,107,145`、`CalendarDayItem:90`、`TagManagementPage:130`、`GuidePage:117`、`FilterBar:59`、`TagSelector:119` | 待修复 |
| UI-07 | 应用内字体大小仅记录正文生效 | `RecordCard:231,234,240,246`；其余 Text 固定 fp | 待修复 |
| UI-08 | 安全区使用魔法数（48/24/90） | `ImageViewer:244,289,386`、`NowPage:483` | 待修复 |
| UI-09 | 单行文本缺少溢出保护（356 Text / 12 maxLines） | `SettingItemWithSelector:26`、`SettingItem*.ets`、`NowPage:190-255` | 待修复 |
| UI-10 | NowPage 头部信息密度过高 | `NowPage:190-255` | 待修复 |
| UI-11 | 首页标题 + 环形进度可能挤压 | `HomePage:452-484` | 待修复 |
| UI-12 | 页面底部留白不一致 | `HomePage:734`、`AccountPage:487`、`NowPage` FAB | 待修复 |

### P2

| ID | 问题 | 证据 | 状态 |
|---|---|---|---|
| UI-13 | emoji 与 SymbolGlyph 图标体系混用 | `AccountPage:529,547`、`NowPage:216,232` | 待修复 |
| UI-14 | 深色模式浅色硬编码图标底 | `AccountPage:529,547,563`、`SettingIcon:15`、`AboutPage:199-219` | 待修复 |
| UI-15 | 无障碍语义缺失（0 处 accessibility*） | 全工程 | 待修复 |
| UI-16 | 圆角/宽度/内边距不统一 | `AccountPage:516`、`StorageImagePage:341`、`HomePage:732` | 待修复 |
| UI-17 | 撤销条/Toast 固定深色 | `NowPage:470,475` | 待修复 |
| UI-18 | 冷启动系统栏颜色短暂跳变 | `EntryAbility:131-148` | 待修复 |
| UI-19 | 分享卡片固定配色 | `ShareHomeCard` / `ShareRecordCard` | 非缺陷 |
| UI-20 | 无响应式/大屏策略 | `deviceTypes=["phone"]` | 暂缓 |

---

## 3. 分批任务清单

### UI-1（P0）— ✅ 完成

- [x] `common/utils/ColorContrast.ets`：WCAG 亮度 + `getOnColor` / `readableText`
- [x] 替换彩色底白字：TagSelector / FilterBar / HomePage 模式切换 / GuidePage / NowPage FAB / AddRecord / EditRecord / Template / Mood / TagList / Calendar
- [x] 去固定高度：TimeCard（minHeight 110）、CalendarMonthNavigator（去除 18/28 文本高度，行 minHeight 64）、CalendarDayItem（maxFontScale + 指示器放大）
- [x] `Index.ets` TabBar 显式 `barBackgroundColor(cardBackground)`（分割线待视觉复核后决定）
- [x] 弹窗宽度统一：Account/RecordCard/More 选项 → `90%`；进度弹窗保留 `72%`
- [x] 日历 8/9fp 提升到 11fp

### UI-2（P1）

- [ ] `IconButton`（命中区 ≥44）
- [ ] `FontSize.of` + 全站文本迁移
- [ ] `SafeAreaUtils`（状态栏/导航条 insets）
- [ ] ImageViewer / 撤销条改用动态 insets
- [ ] 单行文本 `maxLines(1)+Ellipsis`
- [ ] NowPage / HomePage 头部响应式
- [ ] 底部留白统一

### UI-3（P2）

- [ ] 图标体系统一（二选一）
- [ ] 深色模式图标底派生色
- [ ] `accessibilityText/Group/Level`
- [ ] Token 收敛（圆角/间距/宽度）
- [ ] 撤销条/Toast 主题化
- [ ] 启动系统栏颜色与主题对齐
- [ ] 大屏断点预留（可选）

---

## 4. 验证记录

| 场景 | 方法 | 结果 | 日期 |
|---|---|---|---|
| 构建基线 | `devecocli build` | BUILD SUCCESSFUL | 2026-12-05 |
| 真机 Smoke | `devecocli run` | PASS（UI-1 前基线） | 2026-12-05 |
| 源码审计 | 颜色/尺寸/字号/安全区/无障碍扫描 | 完成，20 项问题 | 2026-12-05 |
| UI-1 构建 | `devecocli build` | BUILD SUCCESSFUL（含大字体/对比度改动） | 2026-12-05 |
| UI-1 真机 Smoke | `devecocli run` | 设备锁屏未能启动（错误 10106102），待解锁后复跑 | 2026-12-05 |
| UI-1 深色截图 | 底部 TabBar / 设置页 | 待执行 | |
| UI-1 大字体截图 | 系统字体超大 + 日历/首页 | 待执行 | |
| 截图基线 | 每页浅/深各一张 | 待采集 | |
| 视觉矩阵 | 2 主题 × 8 主色 × 4 字体 | 待执行 | |
| 触控清单 | 全可点元素 ≥44 | 待执行 | |
| 无障碍 | TalkBack 走查 | 待执行 | |

---

## 5. 变更记录

| 日期 | 变更 | 作者 |
|---|---|---|
| 2026-12-05 | 建立 UI 审计与进度台账（20 项问题、3 批计划） | DevEco Code |
| 2026-12-05 | 完成 UI-1（P0）：对比度工具与替换、去固定高度、TabBar 深色底、弹窗宽度统一、日历字号提升；构建通过 | DevEco Code |
