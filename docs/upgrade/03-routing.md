# 03 · 路由与上下文现代化方案（router → Navigation，去全局 context）

> 优先级：P1 · 预估 2~3 人日 · 依赖：可与主题 02 并行
> 进度见 [`03-routing-progress.md`](./03-routing-progress.md)

---

## 1. 背景与现状

**路由**：全站采用「多 `@Entry` 页面 + 页面路由」

- 页面注册：`resources/base/profile/main_pages.json` 共 8 个页面。
- 跳转：`this.getUIContext().getRouter().pushUrl/back/replaceUrl`，出现在
  `AccountPage.ets:392,404,416,428,440`、`MorePage.ets:448,471`、`GuidePage.ets:138`、`AboutPage.ets:104`、`CloudStoragePage.ets:165`、`DashboardPage.ets:72`、`StorageImagePage.ets:262`、`TagManagementPage.ets:38`。
- `@ohos.router` 的**全局 API 自 API 18 已 deprecated**（项目已改用 `UIContext.getRouter()` 止血，属正确方向，但整体仍是旧页面路由范式）。
- 参数通过 URL 字符串 + 全局 `AppStorage` 传递（如卡片快速记录标记 `cardQuickRecord`），类型不安全、返回栈管理较弱。

**全局上下文**：

- `EntryAbility.ets:15`：`AppStorage.setOrCreate('uiContext', this.context)`。
- 多个 ViewModel 通过 `AppStorage.get('uiContext')` 取 context。
- context 具有 Ability 生命周期；放入全局 AppStorage 存在热重启/多 ability 场景下的指针失效与泄漏风险。

---

## 2. 目标

1. 导航统一到 **`Navigation` + `NavPathStack` + `NavDestination`**，配合 `router_map.json` 系统路由表。
2. 每个页面**唯一 `@Entry`**（`Index` / `GuidePage` 这类独立入口除外），二级页改为 `NavDestination`。
3. 导航参数走 `NavPathStack` 的类型化参数，不依赖 AppStorage 传参。
4. 移除 `AppStorage['uiContext']`，改用 `this.getUIContext().getHostContext()` 或在构造时显式注入。
5. 保留能力：卡片跳转「快速记录」、引导页首装分流、二级页返回。

---

## 3. 路由方案设计

### 3.1 路由表（推荐系统路由表）

新增 `entry/src/main/resources/base/profile/router_map.json`：

```json
{
  "routerMap": [
    { "name": "MorePage",           "buildFunction": "MorePageBuilder",           "pageSourceFile": "src/main/ets/pages/MorePage.ets" },
    { "name": "DashboardPage",      "buildFunction": "DashboardPageBuilder",      "pageSourceFile": "src/main/ets/pages/DashboardPage.ets" },
    { "name": "TagManagementPage",  "buildFunction": "TagManagementPageBuilder",  "pageSourceFile": "src/main/ets/pages/TagManagementPage.ets" },
    { "name": "CloudStoragePage",   "buildFunction": "CloudStoragePageBuilder",   "pageSourceFile": "src/main/ets/pages/CloudStoragePage.ets" },
    { "name": "StorageImagePage",   "buildFunction": "StorageImagePageBuilder",   "pageSourceFile": "src/main/ets/pages/StorageImagePage.ets" },
    { "name": "AboutPage",          "buildFunction": "AboutPageBuilder",          "pageSourceFile": "src/main/ets/pages/AboutPage.ets" }
  ]
}
```

在 `entry/src/main/module.json5` 增加：`"routerMap": "$profile:router_map"`。

每个页面文件导出：

```ts
@Builder
export function DashboardPageBuilder(name: string, param: object) {
  DashboardPage()
}
```

### 3.2 页面根节点

二级 `NavDestination` 页的 `build()` 根节点必须是 `NavDestination`：

```ts
@Component
struct DashboardPage {
  build() {
    NavDestination() {
      // 页面内容
    }
    .title('数据看板')
  }
}
```

`Index.ets` 用 `Navigation(this.pathStack)` 包裹 Tabs，并以 `.navDestination(builder)`（或系统路由表）注册。

### 3.3 跳转替换

| 旧 | 新 |
|---|---|
| `getRouter().pushUrl({url:'pages/X'})` | `pathStack.pushPathByName('X', param)` |
| `getRouter().back()` | `pathStack.pop()` |
| `getRouter().replaceUrl(...)` | `pathStack.replacePathByName(...)` |

参数类型化（示例）：

```ts
export interface RecordDetailParam { recordId: string }
pathStack.pushPathByName('RecordDetail', { recordId } as RecordDetailParam)
```

> 注意：`router_map.json` 字段以当前 SDK 版本为准（`name` / `buildFunction` / `pageSourceFile`），落地前用 `devecocli docs` 核对一次。

---

## 4. 上下文方案设计

- **删除** `AppStorage.setOrCreate('uiContext', this.context)`（`EntryAbility.ets:15`）。
- 组件内：`const ctx = this.getUIContext().getHostContext() as common.UIAbilityContext`（项目已在 `DashboardPage.ets:40` 使用该写法）。
- 非 UI 层（Service/Repository）：**构造/方法显式传入 context**，不读 AppStorage。
- ViewModel 内已有 `getContext()` 封装（`NowViewModel.ets:827`、`AccountViewModel.ets:469`、`BackupManager.ets:324`），将其内部从 `AppStorage.get('uiContext')` 改为显式成员注入。
- 卡片/引导等跨进程入口：通过 `Want` 参数或 `AppStorage` 仅传**不可变业务标记**（如 `cardQuickRecord`），不传 context 对象。

---

## 5. 实施步骤

1. 建 `router_map.json`，`module.json5` 注册，先迁移 1 个二级页（如 `AboutPage`）试点。
2. 试点页改根节点为 `NavDestination` + 导出 Builder，`Index` 接 `Navigation`。
3. 逐个迁移其余 5 个二级页，替换全部 `pushUrl/back/replaceUrl`。
4. 引导页分流：保留 `GuidePage` 作为独立 `@Entry`（窗口首屏），完成后 `replacePathByName('Index')` 或 `loadContent` 切换。
5. 卡片快速记录：`EntryAbility` 写业务标记，`Index.onPageShow`/`NowPage` 消费，保持现有逻辑但不再依赖 context 传递。
6. 移除 `uiContext` 全局注入，清理各 ViewModel 的 AppStorage context 读取。
7. `main_pages.json` 仅保留真正独立入口（`Index`、`GuidePage`）。

> 红线：`Navigation.hideNavBar(true)` 在 Stack 模式会隐藏整个首页内容；隐藏标题用 `.hideTitleBar(true)`。若用 `.navDestination()` 而非路由表，**只能有一个** builder 覆盖所有 name 的映射，多次调用会互相覆盖。

---

## 6. 风险

| 风险 | 等级 | 缓解 |
|---|---|---|
| 二级页未以 `NavDestination` 为根 → 白屏 | 高 | 每页迁移后实机跳转验证 |
| 路由表字段/路径写错 | 中 | 先试点一页，核对 SDK 文档 |
| 返回栈行为差异 | 中 | 显式 `pop`，覆盖返回键 |
| 首装引导流程被打断 | 中 | 保留 GuidePage 独立入口并回归 |

---

## 7. 验收标准（DoD）

- [ ] 所有二级页为 `NavDestination` 根节点，跳转/返回正常。
- [ ] `router_map.json` 生效，`main_pages.json` 精简。
- [ ] `AppStorage` 中不再存 `uiContext`。
- [ ] 卡片「快速记录」跳转仍可用。
- [ ] 首装引导 → 主框架流程正常。
- [ ] `devecocli build` 通过。
