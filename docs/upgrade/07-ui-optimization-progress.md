# 07 · 界面显示优化 — 进度台账

> 方案见 [`07-ui-optimization.md`](./07-ui-optimization.md) · 状态：**UI-1/UI-2/UI-3 已完成（响应式暂缓）**
> 最近更新：2026-12-05

---

## 1. 状态总览

| 项 | 值 |
|---|---|
| 总体进度 | 95%（审计 + UI-1 + UI-2 + UI-3；响应式暂缓） |
| 源码 UI 审计 | ✅ 完成 |
| 问题清单（P0/P1/P2） | ✅ 完成（20 项） |
| 方案与批次划分 | ✅ 完成 |
| UI-1（P0） | ✅ 完成（构建通过；深色/大字体截图待复核） |
| UI-2（P1） | ✅ 完成（触控/全局字体/安全区/溢出/头部/留白） |
| UI-3（P2） | ✅ 完成（图标体系/深色图标底/无障碍/Token/Toast/启动系统栏） |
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
| UI-06 | 多处触控目标 <44×44vp | 分享/视图切换/日历导航/标签页 Tab/引导跳过/筛选 chip 均扩大到 44；标签选择 44（紧凑 36）；日历日期本身整格可点 | ✅ 已修复 |
| UI-07 | 应用内字体大小仅记录正文生效 | 新增 `FontScaleUtils`（`ApplicationContext.setFontSizeScale`）全站生效；移除 RecordCard 手动乘 fontScale | ✅ 已修复 |
| UI-08 | 安全区使用魔法数（48/24/90） | 新增 `SafeAreaUtils`，ImageViewer 顶部/底部改用动态 insets；撤销条位于非全屏内容区，保留相对坐标 | ✅ 已修复 |
| UI-09 | 单行文本缺少溢出保护（356 Text / 12 maxLines） | 设置项标签/摘要、NowPage 标题与记录数、HomePage 标题/描述补 `maxLines + Ellipsis` | ✅ 已修复（关键面） |
| UI-10 | NowPage 头部信息密度过高 | 标题单行省略、记录数最大宽度 28% 省略 | ✅ 已修复 |
| UI-11 | 首页标题 + 环形进度可能挤压 | 标题单行省略、描述 2 行省略 | ✅ 已修复 |
| UI-12 | 页面底部留白不一致 | HomePage 底部统一 24vp（与 Account 一致） | ✅ 已修复 |

### P2

| ID | 问题 | 证据 | 状态 |
|---|---|---|---|
| UI-13 | emoji 与 SymbolGlyph 图标体系混用 | 规则：设置类装饰图标统一 emoji + `SettingIcon`；导航/操作统一 `SymbolGlyph` | ✅ 已规范 |
| UI-14 | 深色模式浅色硬编码图标底 | 新增 `ColorUtils.iconBackground`，Account/More/About/SettingIcon 全部深色自适应 | ✅ 已修复 |
| UI-15 | 无障碍语义缺失（0 处 accessibility*） | 图标按钮（分享/新增/关闭/返回/上下月/视图切换）与设置行补充 accessibilityText/Group | ✅ 关键路径完成 |
| UI-16 | 圆角/宽度/内边距不统一 | 新增 `DesignTokens`；设置分组卡/图标/存储页宽度收敛，存量渐进 | ✅ 基建完成 |
| UI-17 | 撤销条/Toast 固定深色 | 撤销条改为主题反色（textPrimary 底 + background 字），进度条同步 | ✅ 已修复 |
| UI-18 | 冷启动系统栏颜色短暂跳变 | `onWindowStageCreate` 在 loadContent 前完成主题初始化与系统栏设置 | ✅ 已修复 |
| UI-19 | 分享卡片固定配色 | `ShareHomeCard` / `ShareRecordCard` | 非缺陷 |
| UI-20 | 无响应式/大屏策略 | `deviceTypes=["phone"]` | ⏸ 暂缓 |

---

## 3. 分批任务清单

### UI-1（P0）— ✅ 完成

- [x] `common/utils/ColorContrast.ets`：WCAG 亮度 + `getOnColor` / `readableText`
- [x] 替换彩色底白字：TagSelector / FilterBar / HomePage 模式切换 / GuidePage / NowPage FAB / AddRecord / EditRecord / Template / Mood / TagList / Calendar
- [x] 去固定高度：TimeCard（minHeight 110）、CalendarMonthNavigator（去除 18/28 文本高度，行 minHeight 64）、CalendarDayItem（maxFontScale + 指示器放大）
- [x] `Index.ets` TabBar 显式 `barBackgroundColor(cardBackground)`（分割线待视觉复核后决定）
- [x] 弹窗宽度统一：Account/RecordCard/More 选项 → `90%`；进度弹窗保留 `72%`
- [x] 日历 8/9fp 提升到 11fp

### UI-2（P1）— ✅ 完成

- [x] 触控命中区 ≥44：首页分享、Now 视图切换、日历导航/今天、标签页 Tab、引导跳过、筛选 chip、标签 chip
- [x] 全局字体：`FontScaleUtils` + `ApplicationContext.setFontSizeScale`，设置页调整即时全站生效；RecordCard 去除手动缩放
- [x] `SafeAreaUtils`：ImageViewer 顶部/底部动态避让
- [x] 单行文本 `maxLines + Ellipsis`：设置项、Now/Home 头部
- [x] NowPage / HomePage 头部响应式
- [x] 底部留白统一 24vp

> 说明：当前应用未配置 `fontSizeScale: followSystem`，字体档位由应用内设置控制；后续 UI-3 可评估接入系统字体跟随（1.75 倍上限）。

### UI-3（P2）— ✅ 完成（UI-20 暂缓）

- [x] 图标体系规则化：设置类 emoji + SettingIcon；导航/操作用 SymbolGlyph
- [x] 深色模式图标底派生色（`ColorUtils.iconBackground`）
- [x] `accessibilityText` / `accessibilityGroup`（关键路径）
- [x] 新增 `DesignTokens` 并收敛设置分组卡/图标/存储页
- [x] 撤销条主题反色
- [x] 启动系统栏颜色与主题对齐（loadContent 前设置）
- [ ] 大屏断点预留（UI-20，暂缓）

---

## 4. 验证记录

| 场景 | 方法 | 结果 | 日期 |
|---|---|---|---|
| 构建基线 | `devecocli build` | BUILD SUCCESSFUL | 2026-12-05 |
| 真机 Smoke | `devecocli run` | PASS（UI-1 前基线） | 2026-12-05 |
| 源码审计 | 颜色/尺寸/字号/安全区/无障碍扫描 | 完成，20 项问题 | 2026-12-05 |
| UI-1 构建 | `devecocli build` | BUILD SUCCESSFUL（含大字体/对比度改动） | 2026-12-05 |
| UI-1 真机 Smoke | `devecocli run` | PASS（解锁后复跑，无崩溃） | 2026-12-05 |
| UI-2 构建 | `devecocli build` | BUILD SUCCESSFUL | 2026-12-05 |
| UI-2 真机 Smoke | `devecocli run` | PASS（解锁后复跑，无崩溃） | 2026-12-05 |
| UI-3 构建 | `devecocli build` | BUILD SUCCESSFUL | 2026-12-05 |
| UI-3 真机 Smoke | `devecocli run` | 设备锁屏未启动（10106102），待解锁复跑 | 2026-12-05 |
| UI-3 深色图标底 | 深色模式下设置/关于页 | 待人工确认 | |
| UI-3 无障碍 | TalkBack 抽查图标按钮与设置行 | 待人工确认 | |
| UI-2 字体档位 | 设置页切换 小/中/大 | 待真机确认全站字号变化 | |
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
| 2026-12-05 | 完成 UI-2（P1）：44vp 触控、全局字体缩放、安全区工具、文本溢出、头部响应式、底部留白 | DevEco Code |
| 2026-12-05 | 完成 UI-3（P2）：深色图标底、无障碍标签、DesignTokens、撤销条主题化、启动系统栏对齐 | DevEco Code |
