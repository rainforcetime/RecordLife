# docs 文档索引与维护规范

本目录维护项目**常驻增量文档**，避免为每个迭代新建零散文件、扰乱 git 历史。

## 常驻文档

| 文件 | 内容 | 更新方式 |
|---|---|---|
| `CHANGELOG.md` | 版本更新记录（功能/修复/优化/技术演进） | 每次发版在**顶部新增章节**，不新建文件 |
| `technical-reference.md` | 实现细节参考（工具/数据模型/构建） | 涉及实现变更时增量维护 |

## 进行中的规划

`upgrade/` 存放当前**技术升级计划**（进行中，增量更新）：

- `upgrade/README.md` — 升级总计划 + 主题索引 + 里程碑
- `upgrade/NN-*.md` — 各主题方案；`upgrade/NN-*-progress.md` — 对应进度台账

> 与 `archive/` 的区别：`upgrade/` 仍在使用并持续更新；完成后整体移入 `archive/` 并停止维护。

## 归档

`archive/` 存放已完成的**历史设计/规划文档**（不再更新）：

- `refactoring-plan.md` — 架构重构历程（v2.x）
- `update-plan.md` — 分期更新计划
- `account-page-redesign.md` / `theme-color-redesign.md` / `image-storage-redesign.md` — 页面/主题/存储设计稿
- `PR-3.0.80.md` — 3.0.80 发版 PR 说明（一次性，可作格式参考）

## 维护规范（为什么这样）

1. **不新建「一次性」文档**：PR 说明、代码复查结论等**过程性内容**不单独成文件——写入 `CHANGELOG.md` 或提交说明即可。
2. **版本更新只动 `CHANGELOG.md`**：每次版本迭代在文件顶部加章节（增量、追加），git 记录是「一个文件反复更新」，而非每次新增一个带版本号的文件。
3. **PR 描述永远不进仓库**：
   - GitHub 已配置 `.github/PULL_REQUEST_TEMPLATE.md`（自动模板），新建 PR 时正文自动带入，按结构填、变更明细从 CHANGELOG 顶部复制即可 → 仓库零变化；
   - 需要本地起草时用 `docs/PR-draft.md`（已在 `.gitignore`，永不提交）。
4. **README 不膨胀**：README（项目根）面向用户，只保留概述、快速开始、功能与链接；细节变更一律进 CHANGELOG。
5. 设计/方案类内容若要长期留存，先评估是否并入 `technical-reference.md`；确属历史归档的放入 `archive/` 并停止更新。

## 约定

- 版本号与 git 提交号同步（3.0.x，versionCode = 主×10000+次×1000+补丁）
- 中英文 UI 文案须资源化；文档以中文为主
