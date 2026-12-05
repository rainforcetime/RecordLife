// 数据看板页：pages/DashboardPage.ets（更新计划五期：数据看板 / 生命进度）
import { ResourceUtils } from '../common/utils/ResourceUtils'
import { common } from '@kit.AbilityKit'
import { ThemeColors } from '../config/ThemeConfig'
import { ThemeStateV2 } from '../config/GlobalStateV2'
import { ConfigManager } from '../config/ConfigManager'
import { NowViewModel } from '../viewmodel/NowViewModel'
import { StatisticsUtils, LifeStatistics, LifeProgress, LifeBreakdown, LifeMilestone } from '../model/StatisticsModel'
import { TimeUtils } from '../common/utils/TimeUtils'
import { Logger } from '../common/utils/Logger'

@ComponentV2
export struct DashboardPage {
  pathStack: NavPathStack = new NavPathStack()
  @Local themeState: ThemeStateV2 = ThemeStateV2.getInstance()
  private get themeColors(): ThemeColors { return this.themeState.colors }

  // 统计结果
  @Local statistics: LifeStatistics = {
    totalRecords: 0,
    activeDays: 0,
    averagePerDay: 0,
    longestStreak: 0,
    totalCharacters: 0,
    firstRecordDate: '',
    lastRecordDate: ''
  }

  // 生命进度
  @Local lifeProgress: LifeProgress = { percent: 0, livedDays: 0, totalDays: 0 }

  // 目标年龄
  @Local targetAge: number = 80

  // 生命统计面板（更新计划五期）
  @Local breakdown: LifeBreakdown = { years: 0, months: 0, days: 0 }
  @Local milestones: LifeMilestone[] = []

  async aboutToAppear() {
    try {
      const context = this.getUIContext().getHostContext() as common.UIAbilityContext
      const configManager = await ConfigManager.getInstance(context)
      this.targetAge = configManager.getTargetAge()

      // 从 NowViewModel 取记录（与时间线一致的数据源，避免单独读持久化的时序问题）
      const viewModel = await NowViewModel.getInstance(context)
      const records = viewModel.getRecords()
      Logger.info('[DashboardPage] 加载记录: ' + records.length + ' 条')
      this.statistics = StatisticsUtils.calculateStatistics(records)
      this.lifeProgress = StatisticsUtils.getLifeProgress(configManager.getBirthDate(), this.targetAge, TimeUtils.now())
      this.breakdown = StatisticsUtils.getLifeBreakdown(configManager.getBirthDate(), TimeUtils.now())
      this.milestones = StatisticsUtils.getLifeMilestones(configManager.getBirthDate(), this.targetAge, TimeUtils.now())
      Logger.info('[DashboardPage] 统计完成: ' + this.statistics.totalRecords + ' 条 / ' + this.statistics.activeDays + ' 天')
    } catch (error) {
      Logger.error('[DashboardPage] 加载统计失败: ' + JSON.stringify(error))
    }
  }

  build() {
    NavDestination() {
      Column() {
      // 标题栏
      Row() {
        // 返回按钮（44×44 点击区 + 图标 24，与其他子页一致）
        Column() {
          SymbolGlyph($r('sys.symbol.chevron_left'))
            .fontSize(24)
            .fontColor([this.themeColors.iconColor])
        }
        .width(44)
        .height(44)
        .justifyContent(FlexAlign.Center)
        .accessibilityText($r('app.string.a11y_back'))
        .onClick(() => {
          this.pathStack.pop()
        })

        Text($r('app.string.dashboard_title'))
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.themeColors.textPrimary)
          .margin({ left: 10 })
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 16, bottom: 12 })

      Scroll() {
        Column() {
          // 生命进度卡片
          Column() {
            Text($r('app.string.life_progress'))
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .fontColor(this.themeColors.textPrimary)
              .width('100%')
              .margin({ bottom: 12 })

            Row() {
              // 环形进度
              Stack() {
                Progress({ value: this.lifeProgress.percent, total: 100, type: ProgressType.Ring })
                  .width(110)
                  .height(110)
                  .color(this.themeColors.primary)
                  .backgroundColor(this.themeColors.divider)
                  .style({ strokeWidth: 10 })

                Text(this.lifeProgress.percent.toFixed(1) + '%')
                  .fontSize(22)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(this.themeColors.primary)
              }
              .width(110)
              .height(110)

              Column() {
                Text(this.formatNumber(this.lifeProgress.livedDays))
                  .fontSize(28)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(this.themeColors.textPrimary)

                Text($r('app.string.stat_days'))
                  .fontSize(12)
                  .fontColor(this.themeColors.textSecondary)
                  .margin({ top: 2 })

                Text($r('app.string.life_progress_detail', this.targetAge))
                  .fontSize(13)
                  .fontColor(this.themeColors.textSecondary)
                  .margin({ top: 8 })
              }
              .alignItems(HorizontalAlign.Start)
              .margin({ left: 24 })
            }
            .width('100%')
            .justifyContent(FlexAlign.Center)
          }
          .width('100%')
          .padding(16)
          .backgroundColor(this.themeColors.cardBackground)
          .borderRadius(16)
          .margin({ bottom: 12 })

          // 数据统计卡片网格
          Row({ space: 10 }) {
            this.StatCard($r('app.string.stat_total_records'), this.formatNumber(this.statistics.totalRecords))
            this.StatCard($r('app.string.stat_active_days'), this.formatNumber(this.statistics.activeDays))
          }
          .width('100%')
          .margin({ bottom: 10 })

          Row({ space: 10 }) {
            this.StatCard($r('app.string.stat_avg_per_day'), this.statistics.averagePerDay.toFixed(1))
            this.StatCard($r('app.string.stat_longest_streak'), this.formatNumber(this.statistics.longestStreak))
          }
          .width('100%')
          .margin({ bottom: 10 })

          Row({ space: 10 }) {
            this.StatCard($r('app.string.stat_total_chars'), this.formatNumber(this.statistics.totalCharacters))
            this.StatCard($r('app.string.stat_first_date'), this.statistics.firstRecordDate.length > 0 ? this.statistics.firstRecordDate : '-', 16)
          }
          .width('100%')
          .margin({ bottom: 10 })

          Row({ space: 10 }) {
            this.StatCard($r('app.string.stat_last_date'), this.statistics.lastRecordDate.length > 0 ? this.statistics.lastRecordDate : '-', 16)
            this.StatCard($r('app.string.stat_target_age'), this.formatNumber(this.targetAge))
          }
          .width('100%')
          .margin({ bottom: 12 })

          // 生命统计面板（更新计划五期）
          Column() {
            // 已度过时间明细
            Text($r('app.string.life_breakdown'))
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .fontColor(this.themeColors.textPrimary)
              .width('100%')
              .margin({ bottom: 10 })

            Row() {
              Text($r('app.string.life_breakdown_format', this.breakdown.years, this.breakdown.months, this.breakdown.days))
                .fontSize(15)
                .fontColor(this.themeColors.textPrimary)

              Blank()

              Text(this.lifeProgress.percent.toFixed(1) + '%')
                .fontSize(15)
                .fontWeight(FontWeight.Bold)
                .fontColor(this.themeColors.primary)
            }
            .width('100%')
            .margin({ bottom: 16 })

            // 生命里程碑
            Text($r('app.string.milestone_title'))
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .fontColor(this.themeColors.textPrimary)
              .width('100%')
              .margin({ bottom: 8 })

            ForEach(this.milestones, (milestone: LifeMilestone) => {
              Row() {
                Text(milestone.reached ? '✅' : '⏳')
                  .fontSize(16)

                Column() {
                  Text(this.getMilestoneLabel(milestone.type))
                    .fontSize(14)
                    .fontColor(this.themeColors.textPrimary)
                    .fontWeight(FontWeight.Medium)

                  Text(milestone.reached ? $r('app.string.milestone_achieved') : $r('app.string.milestone_remaining', milestone.daysLeft))
                    .fontSize(12)
                    .fontColor(milestone.reached ? this.themeColors.success : this.themeColors.textSecondary)
                    .margin({ top: 2 })

                  // 未来里程碑进度条（当前已活天数占该里程碑比例）
                  if (!milestone.reached) {
                    Progress({ value: this.getMilestoneProgress(milestone.daysFromBirth), total: 100, type: ProgressType.Linear })
                      .width('100%')
                      .height(3)
                      .color(this.themeColors.primary)
                      .backgroundColor(this.themeColors.divider)
                      .margin({ top: 6 })
                  }
                }
                .layoutWeight(1)
                .alignItems(HorizontalAlign.Start)
                .margin({ left: 10 })

                Text(milestone.date)
                  .fontSize(12)
                  .fontColor(this.themeColors.textSecondary)
              }
              .width('100%')
              .padding({ top: 8, bottom: 8 })
              .alignItems(VerticalAlign.Center)
            }, (milestone: LifeMilestone) => milestone.type)
          }
          .width('100%')
          .padding(16)
          .backgroundColor(this.themeColors.cardBackground)
          .borderRadius(16)
        }
        .width('100%')
        .padding({ left: 16, right: 16, bottom: 24 })
      }
      .scrollBar(BarState.Off)
      .width('100%')
      .layoutWeight(1)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.themeColors.background)
    }
    .hideTitleBar(true)
    .onReady((context: NavDestinationContext) => {
      this.pathStack = context.pathStack
    })
  }

  // 数字格式化（ArkTS 兼容：不用 toLocaleString）
  private formatNumber(value: number): string {
    return value.toString()
  }

  // 里程碑 type → 资源文案
  private getMilestoneLabel(type: string): string {
    const rm = this.getUIContext().getHostContext()?.resourceManager
    if (!rm) {
      return type
    }
    switch (type) {
      case 'days_1000':
        return ResourceUtils.getString(rm, 'milestone_days_1000')
      case 'days_10000':
        return ResourceUtils.getString(rm, 'milestone_days_10000')
      case 'days_20000':
        return ResourceUtils.getString(rm, 'milestone_days_20000')
      case 'days_30000':
        return ResourceUtils.getString(rm, 'milestone_days_30000')
      case 'age_18':
        return ResourceUtils.getString(rm, 'milestone_age_18')
      case 'age_30':
        return ResourceUtils.getString(rm, 'milestone_age_30')
      case 'age_50':
        return ResourceUtils.getString(rm, 'milestone_age_50')
      case 'quarter_target':
        return ResourceUtils.getString(rm, 'milestone_quarter_target')
      case 'half_target':
        return ResourceUtils.getString(rm, 'milestone_half_target')
      case 'three_quarters_target':
        return ResourceUtils.getString(rm, 'milestone_three_quarters_target')
      case 'target':
      default:
        return ResourceUtils.getString(rm, 'milestone_target')
    }
  }

  // 未来里程碑当前进度（已活天数/该里程碑天数，0-100）
  private getMilestoneProgress(daysFromBirth: number): number {
    if (daysFromBirth <= 0) {
      return 100
    }
    const percent = Math.round(this.lifeProgress.livedDays / daysFromBirth * 100)
    return percent > 100 ? 100 : percent
  }

  // 统计卡片
  @Builder
  StatCard(label: ResourceStr, value: string, valueSize: number = 24) {
    Column() {
      Text(label)
        .fontSize(13)
        .fontColor(this.themeColors.textSecondary)
        .width('100%')

      Text(value)
        .fontSize(valueSize)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.themeColors.textPrimary)
        .width('100%')
        .margin({ top: 6 })
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
    }
    .layoutWeight(1)
    .padding(14)
    .alignItems(HorizontalAlign.Start)
    .backgroundColor(this.themeColors.cardBackground)
    .borderRadius(14)
  }
}

@Builder
export function DashboardPageBuilder() {
  DashboardPage()
}
