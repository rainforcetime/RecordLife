# 07 · 界面显示优化 — 问题分析与优化方案

> 状态：**UI-1（P0）/ UI-2（P1）/ UI-3（P2）已完成；UI-20 响应式暂缓**
> 最近更新：2026-12-05
> 范围：`entry/src/main/ets/pages` 全部页面 + `components` 全部可见组件
> 方法：源码审计（颜色/尺寸/字号/安全区/溢出/无障碍静态检查）+ 后续真机截图复核

---

## 1. 背景与目标

功能与架构升级（存储、状态 V2、路由、IO）已基本收口，界面层仍累积了多年迭代留下的**显示一致性与可用性问题**：固定高度裁切、用户主题色上的白字对比度不足、深色模式局部未适配、触控目标过小、字体设置只对局部生效等。

**目标**

1. **可读**：任何主题色、深/浅色、系统大字体下文字不裁切、不低对比。
2. **可点**：所有可交互元素触控区 ≥ 44×44vp。
3. **一致**：间距、圆角、字号、弹窗宽度、图标体系统一。
4. **适配**：安全区（状态栏/手势条/三键导航）正确避让。
5. **无障碍**：图标按钮有语义标签，读屏可理解。
6. **可回归**：每批改动可用截图 + 构建 + 真机清单验收，可回滚。

---

## 2. 审计范围与基线数据

| 项 | 数据 |
|---|---|
| 页面 | 10 个（Index / Home / Now / Account / Dashboard / More / About / StorageImage / TagManagement / Guide） |
| 组件目录 | 9 组（calendar / common / dialog / home / personalization / record / setting / share / user） |
| `Text(` 出现次数 | **356** |
| `maxLines` 使用 | **12** |
| `textOverflow` 使用 | **11** |
| 无障碍属性（accessibility*） | **0** |
| `expandSafeArea` 使用 | **1**（仅 ImageViewer） |
| 硬编码颜色最多的文件 | TagListSection 31、HomePage 25、ShareHomeCard 22、AccountPage 21、FilterBar 13、TagSelector 11 |

> 说明：分享卡片（ShareHomeCard/ShareRecordCard）为导出图片，固定配色属设计预期，不计为缺陷。

---

## 3. 问题分级总览

| 级别 | 定义 | 数量 |
|---|---|---|
| **P0** | 明显裁切/不可读、深色模式失效、对比度严重不足 | 5 |
| **P1** | 触控过小、字体设置不一致、安全区错误、文本溢出 | 7 |
| **P2** | 视觉一致性、图标体系、无障碍、响应式 | 8 |

---

## 4. 详细问题清单（含代码证据）

### 4.1 P0 — 必须优先修复

**UI-01 用户主题色/标签色上的白字对比度不足**
- 证据：`components/common/TagSelector.ets:115`、`components/record/FilterBar.ets:55,60`、`pages/HomePage.ets:562,580`、`pages/GuidePage.ets:106`、`pages/NowPage.ets:413`、`widget/pages/QuickRecordCard.ets:71`、`components/home/AccumulatedModeToggle.ets:30,44`。
- 说明：主题预设含绿 `#07C160`、橙 `#FF8C00`、青 `#00B8A9`，白字对比度约 **2.3~2.5:1**；标签色含黄 `#FFEB3B`，白字约 **1.1:1**。均低于 WCAG AA 正文 4.5:1。
- 影响：浅色主题/黄色标签下文字几乎不可读。

**UI-02 固定高度 + fp 字号导致大字体裁切**
- 证据：`components/record/TimeCard.ets:74`（`.height(110)`，内含 14fp 标签 + 28fp 数值 + 11fp 描述 + 24 padding）；`components/calendar/CalendarMonthNavigator.ets:86,92`（标题区固定 18/28vp，字号 14/24fp）；`components/calendar/CalendarDayItem.ets:90-91`（32×32 内 16fp）；`pages/DashboardPage.ets:102,113`（110×110 环形内 22fp）。
- 说明：数值 `fontSize` 是 **fp**（随系统字体缩放），`height` 是 **vp**（不缩放）。系统字体放大 1.5~2 倍后，内容高度超过容器。
- 影响：系统大字体/无障碍大字号用户看到文字被截断。

**UI-03 底部 TabBar 深色模式大概率残留浅色底**
- 证据：`pages/Index.ets:64-88`，`Tabs` 与 `Navigation` 均未设置 `barBackgroundColor` / 背景色。
- 说明：自定义 `TabBarBuilder` 只设了图标和文字颜色（`:21-27`），未设 Tab 栏背景；默认栏底色不保证跟随主题。
- 影响：深色模式下底部可能出现浅色条，图标文字与背景对比异常。
- 处置：需截图确认后，显式设置 `barBackgroundColor(this.themeColors.cardBackground)` 与顶部分割线。

**UI-04 弹窗宽度硬编码且不一致**
- 证据：`pages/AccountPage.ets:336`（320）、`components/record/RecordCard.ets:71`（360）、`pages/HomePage.ets:266`（90%）、`pages/MorePage.ets:257,277`（82%）、`MorePage.ets:297`（72%）。
- 说明：360vp 固定宽度在 360vp 窄屏 + 系统边距下会顶满/溢出；同类弹窗用了 72%/82%/90%/固定值四套规则。
- 影响：窄屏或折叠屏上弹窗贴边、内容被挤压。

**UI-05 极小字号（8/9fp）**
- 证据：`components/calendar/CalendarDayItem.ets:162,178`（8fp）、`:210`（9fp）。
- 说明：低于移动端可读下限（建议 ≥11fp），且会随系统字体缩放进一步失真。
- 影响：日历上的图片/标签指示器几乎不可辨。

### 4.2 P1 — 本轮应修复

**UI-06 触控目标小于 44×44vp**
- 证据：`pages/HomePage.ets:547-548`（分享按钮 32×32）、`pages/NowPage.ets:220-237`（视图切换 36×36）、`components/calendar/CalendarMonthNavigator.ets:55,107,145`（36×36）、`components/calendar/CalendarDayItem.ets:90-91`（32×32）、`pages/TagManagementPage.ets:130`（32 高）、`pages/GuidePage.ets:117`（跳过文字上下 padding 10）、`components/record/FilterBar.ets:59`（上下 padding 5）、`components/common/TagSelector.ets:119-124`（上下 padding 4/6）。
- 影响：误触/难点，尤其日历、筛选 chip、返回/视图切换。

**UI-07 应用内「字体大小」设置只对记录正文生效**
- 证据：仅 `components/record/RecordCard.ets:231,234,240,246` 使用 `fontScale`；其余 350+ 处 `Text` 均为固定 fp。配置写入见 `config/ConfigManager.ets:291-292`。
- 影响：用户在设置里调大字体，除记录卡片外几乎无变化，预期与结果不一致；同时系统字体缩放会与设置叠加。
- 方案：二选一——A. 全站统一 `FontSize.of(base)` 读取 `UiStateV2.fontScale`；B. 移除应用内字体设置，仅依赖系统字体。推荐 A（保留产品能力）。

**UI-08 安全区避让使用魔法数**
- 证据：`components/common/ImageViewer.ets:289` 使用 `expandSafeArea`，但 `:244` 顶部固定 `margin({ top: 48 })`、`:386` 底部固定 `padding({ bottom: 24 })`；`pages/NowPage.ets:483` 撤销条固定 `padding({ top: 90 })`。
- 影响：不同状态栏高度、手势条/三键导航下错位；折叠屏/平板更明显。
- 方案：统一 `window.getLastWindow(context).getWindowAvoidArea(AvoidAreaType.TYPE_SYSTEM / TYPE_NAVIGATION_INDICATOR)` 计算 insets。

**UI-09 单行文本缺少溢出保护**
- 证据：356 处 `Text` 仅 12 处 `maxLines`；`components/setting/SettingItemWithSelector.ets:26-28`（右侧当前值无 ellipsis）、`components/setting/SettingItem*.ets` 标签无溢出策略、`pages/NowPage.ets:190-255` 头部行元素多且固定。
- 影响：英文/长文案、大字体下换行挤压或截断。
- 方案：单行值统一 `maxLines(1)+TextOverflow.Ellipsis`；标题允许 maxLines(2)。

**UI-10 NowPage 头部信息密度过高**
- 证据：`pages/NowPage.ets:190-255` 同一 Row 内放标题（28fp）+ FilterBar + 两个 36×36 按钮 + 记录数文本，无伸缩/换行策略。
- 影响：窄屏或大字体下标题被压缩、记录数被挤出。

**UI-11 首页标题区与环形进度挤压**
- 证据：`pages/HomePage.ets:452-484`，32fp 标题 + 64×64 环形同一行，左侧 `layoutWeight(1)`，语言切换为英文或大字体时标题可能换行/压缩。
- 影响：标题与环形贴边或换行后错位。

**UI-12 页面底部留白不一致**
- 证据：`pages/HomePage.ets:734`（bottom 16 + 最后卡片 margin 12）、`pages/AccountPage.ets:487`（bottom 24）、`pages/NowPage.ets` FAB `margin bottom 24`、`MorePage` 分组间距不同。
- 影响：切换 Tab 时页面视觉节奏不一致。

### 4.3 P2 — 一致性 / 无障碍 / 响应式

**UI-13 图标体系混用 emoji 与 SymbolGlyph**
- 证据：设置页大量 emoji（`pages/AccountPage.ets:529,547` 等），导航/操作使用 `SymbolGlyph`（`pages/NowPage.ets:216,232`）。
- 影响：跨设备 emoji 字形不一致、风格割裂、无法通过 `fontColor` 统一着色。

**UI-14 深色模式使用浅色硬编码图标底**
- 证据：`pages/AccountPage.ets:529,547,563`、`components/setting/SettingIcon.ets:15`（默认 `#F2F3F5`）、`pages/AboutPage.ets:199-219`。
- 影响：深色界面出现一排高亮浅色圆角块，刺眼且不协调。

**UI-15 无障碍语义缺失**
- 证据：全工程 `accessibilityText/accessibilityLevel/accessibilityGroup` 0 处；emoji-only 按钮如 `HomePage:543-545` 分享、`NowPage:409-420` 加号、`FilterBar` 图标。
- 影响：读屏把 emoji 读成无意义内容或读不到功能名。

**UI-16 视觉规范不统一**
- 证据：卡片圆角 12/14/16 混用；页面内容宽度 90%/95%/100% 混用（`AccountPage:516`、`StorageImagePage:341`、`HomePage:732`）；卡片内边距 12/16/20 混用。
- 影响：页面之间"不像同一套设计"。

**UI-17 撤销条/Toast 使用固定深色**
- 证据：`pages/NowPage.ets:470,475`（`#40FFFFFF`、`#E6202020`）。
- 说明：深色 toast 本身可接受，但与主题 token 脱节，浅色主题下也可统一为 `inverseSurface` 语义色。

**UI-18 启动瞬间系统栏颜色与用户主题不一致**
- 证据：`entryability/EntryAbility.ets:131-148` 启动时按默认主题设置系统栏，随后 `ThemeManager` 再更新。
- 影响：冷启动可见短暂颜色跳变。

**UI-19 分享卡片固定配色**
- 证据：`components/share/ShareHomeCard.ets`、`ShareRecordCard.ets` 多处固定色。
- 说明：导出图片可控配色，**保持现状**，仅记录为"非缺陷"。

**UI-20 无响应式/大屏策略**
- 说明：当前 `deviceTypes: ["phone"]`；折叠屏展开、平板、分屏下内容仍按单列铺满。短期可不做，方案中预留断点与 `maxWidth` 约束。

---

## 5. 优化方案

### 5.1 建立最小设计 Token（`config/DesignTokens.ets`）

- 间距：4 / 8 / 12 / 16 / 24 / 32。
- 圆角：卡片 16、分组 14、按钮/输入 12、胶囊 999。
- 字号：11（辅助）/ 12（次要）/ 14（正文）/ 16（强调）/ 20（页面标题）/ 28（主数值）。
- 触控：**最小 44×44vp**。
- 内容宽度：页面主内容 90%，列表卡片 100% 于容器内。
- 弹窗：宽度 `min(90%, 360vp)`，统一居中、圆角 16、透明弹窗容器。

> 不追求一次性替换全部魔法数；新增/改动处必须使用 token，存量按批次收敛。

### 5.2 对比度工具（`common/utils/ColorContrast.ets`）

- 新增 `getOnColor(background: string): string`：按 WCAG 相对亮度返回 `#FFFFFF` 或 `#1A1A1A`。
- 所有"彩色底 + 文字/图标"位置改用该函数：标签选中、筛选 chip、主题色按钮、模式切换、FAB、引导按钮。
- 目标：正文对比度 ≥ 4.5:1，大字 ≥ 3:1。

### 5.3 字体与裁切

- 新增 `FontSize.of(base: number): number`，统一读取 `UiStateV2.fontScale`；全站文本逐步替换固定 fp。
- 固定 `height` 改为 `constraintSize({ minHeight })` 或去掉高度，用 padding 撑开；**含文本的容器不再写死高度**。
- 单行文本统一 `maxLines(1)` + `TextOverflow.Ellipsis`；标题允许 2 行。
- 验收矩阵：系统字体 小/标准/大/超大 × 应用字体 小/中/大。

### 5.4 触控与交互

- 抽出 `IconButton` 组件：视觉尺寸可变，命中区固定 ≥44×44。
- 日历单元格保持视觉 32，外层命中区扩到 44（重叠区域用 `responseRegion` 精确控制）。
- chip 类控件高度 ≥32，外层行距 ≥8，避免误触相邻项。

### 5.5 安全区

- 新增 `common/utils/SafeAreaUtils.ets`：读取 `AvoidAreaType.TYPE_SYSTEM` 与 `TYPE_NAVIGATION_INDICATOR`，返回 top/bottom vp。
- 全屏覆盖层（ImageViewer）与浮层（撤销条）使用动态 insets 替代 48/24/90 魔法数。
- TabBar 使用 `cardBackground` 背景 + 顶部 0.5vp 分割线，并确认底部安全区。

### 5.6 弹窗统一

- 抽出 `DialogWidth` 策略：`width: '90%'` + `constraintSize({ maxWidth: 360 })`；所有 `openCustomDialog` 走同一工具。
- 小屏（<360vp）自动降为 88%，大屏保持 360 上限。

### 5.7 深色模式

- 所有图标底、Emoji 底、次级容器改为主题 token 派生色（如 `primary` 12% 透明），禁止浅色硬编码。
- `isDarkMode()` 判定改为读取 `ThemeConfig`/`ThemeStateV2` 明确标志，不再比较 `textPrimary === '#FFFFFF'`。

### 5.8 无障碍

- 图标按钮：`accessibilityText` 使用资源文案。
- 设置行/记录卡片：`accessibilityGroup(true)` + 合并描述。
- 装饰性 emoji：`accessibilityLevel('no')`，避免读屏噪音。

### 5.9 一致性收敛

- 页面主内容统一 90% 宽；分组卡片圆角 14、内容卡片 16。
- 设置项图标统一为"SymbolGlyph + 主题派生底"或统一 emoji + 统一底色，二选一。
- 底部留白统一 24vp（Tab 页面再加系统安全区）。

---

## 6. 分批实施计划

| 批次 | 内容 | 主要改动 | 完成定义 |
|---|---|---|---|
| **UI-1 P0** | 对比度、裁切、深色 Tab、弹窗宽度、极小字号 | ColorContrast、TimeCard/Calendar/Navigator、Index Tabs、DialogWidth | 8 种主题色 + 深色 + 大字体无裁切/低对比 |
| **UI-2 P1** | 触控 44、字体统一、安全区、溢出 | IconButton、FontSize、SafeAreaUtils、Setting/Now 头部 | 触控清单全通过，字体设置全站生效 |
| **UI-3 P2** | 图标、深色细节、无障碍、一致性、响应式 | SettingIcon/emoji、a11y、token 收敛 | 读屏可用、页面风格统一 |

每批独立提交、独立真机回归，出问题可单独回退。

---

## 7. 验收标准

1. `arkts_check` 无错误，`devecocli build` 成功，真机 Smoke PASS。
2. **视觉矩阵**：浅色/深色 × 8 种主题色 × 系统字体 小/标准/大/超大，逐页截图无裁切、无低对比。
3. **触控清单**：所有可点元素命中区 ≥44×44vp。
4. **安全区**：状态栏、手势条、三键导航三种模式下无遮挡。
5. **无障碍**：TalkBack 能读出所有图标按钮用途。
6. 无功能回归（记录增删改查、日历、筛选、弹窗、分享、导入导出）。

---

## 8. 风险与回滚

| 风险 | 说明 | 缓解 |
|---|---|---|
| 全站字体缩放改动面大 | 可能引入布局溢出 | 先抽工具 + 逐页迁移，每页截图验收；保留批次回滚 |
| 对比度函数改变配色观感 | 部分用户习惯原白字 | 仅在对比不足时切换深色字，符合可读性优先 |
| 安全区动态计算 | 取值异常导致留白过大 | 提供 fallback（top 24 / bottom 16），异常时回退 |
| 弹窗宽度调整 | 影响已完成弹窗回归 | 统一工具后一次性回归 5 个弹窗 |

---

## 9. 变更记录

| 日期 | 变更 | 作者 |
|---|---|---|
| 2026-12-05 | 建立 UI 审计、问题清单与三批优化方案 | DevEco Code |
| 2026-12-05 | 完成 UI-1（P0）：ColorContrast、去固定高度、TabBar 深色底、弹窗宽度统一、日历字号提升 | DevEco Code |
| 2026-12-05 | 完成 UI-2（P1）：44vp 触控、FontScaleUtils 全局字体、SafeAreaUtils、文本溢出、头部响应式、底部留白 | DevEco Code |
| 2026-12-05 | 完成 UI-3（P2）：深色图标底、无障碍、DesignTokens、撤销条主题化、启动系统栏对齐 | DevEco Code |
