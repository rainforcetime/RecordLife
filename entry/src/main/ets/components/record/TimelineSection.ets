// 时间线区域组件：components/TimelineSection.ets
import { TimelineData, TimelineYear, TimelineMonth, TimelineDay, LifeRecord, Tag } from '../../common/types'
import { ResourceUtils } from '../../common/utils/ResourceUtils'
import { getDisplayTagName } from '../../common/utils/TagDisplayUtils'
import { ThemeColors } from '../../config/ThemeConfig'
import { ThemeStateV2 } from '../../config/GlobalStateV2'
import { RecordCard } from './RecordCard'
import { ColorUtils } from '../../common/ColorUtils'
import { TagService } from '../../service/TagService'
import { common } from '@kit.AbilityKit'
import { Logger } from '../../common/utils/Logger'

// 日期分组数据结构
interface DateGroup {
  year: number
  month: number
  day: number
  dateStr: string      // 格式化后的日期字符串（如"今天"、"昨天"、"5月20日"）
  records: LifeRecord[]
}

@ComponentV2
export struct TimelineSection {
  @Param timelineData: TimelineData = { years: [] }
  @Local themeState: ThemeStateV2 = ThemeStateV2.getInstance()
  private get themeColors(): ThemeColors { return this.themeState.colors }
  
  // 搜索关键词（用于过滤和高亮）
  @Param searchKeyword: string = ''
  // 搜索关键词版本号（用于强制刷新）
  @Param searchKeywordVersion: number = 0
  
  // 标签筛选
  @Param filterTagIds: string[] = []
  @Param filterTagIdsVersion: number = 0
  
  // 心情筛选（更新计划二期；'' = 全部）
  @Param filterMood: string = ''
  @Param filterMoodVersion: number = 0

  // 回调函数
  @Event onEditRecord: (record: LifeRecord) => void = () => {}
  @Event onDeleteRecord: (record: LifeRecord) => void = () => {}
  @Event onTogglePin: (record: LifeRecord) => void = () => {}
  @Event onComment: (record: LifeRecord) => void = () => {}

  // 监听 timelineData 变化
  @Param timelineDataVersion: number = 0
  
  // 扁平化的日期分组数据
  @Local private dateGroups: DateGroup[] = []

  // 收藏的记录
  @Local private pinnedRecords: LifeRecord[] = []

  // 自定义标签（用于标签名称查找）
  @Local private customTags: Tag[] = []

  // TagService
  private tagService: TagService | null = null
  
  async aboutToAppear() {
    try {
      this.tagService = await TagService.getInstance(this.getUIContext().getHostContext() as common.UIAbilityContext)
      this.customTags = this.tagService.getCustomTags()
    } catch (error) {
      Logger.error('[TimelineSection] 初始化失败: ' + JSON.stringify(error))
    }
    this.buildDateGroups()
  }
  
  // 当 timelineData 改变时重新构建数据
  @Monitor('timelineDataVersion')
  private onTimelineDataChange() {
    Logger.info('[TimelineSection] timelineDataVersion 改变: ' + this.timelineDataVersion)
    this.buildDateGroups()
  }
  
  // 当搜索关键词改变时重新构建数据
  @Monitor('searchKeywordVersion')
  private onSearchKeywordChange() {
    Logger.info('[TimelineSection] searchKeyword 改变: ' + this.searchKeyword)
    this.buildDateGroups()
  }

  // 当标签筛选改变时重新构建数据
  @Monitor('filterTagIdsVersion')
  private onFilterTagIdsChange() {
    Logger.info('[TimelineSection] filterTagIds 改变: ' + JSON.stringify(this.filterTagIds))
    this.buildDateGroups()
  }

  // 当心情筛选改变时重新构建数据（更新计划二期）
  @Monitor('filterMoodVersion')
  private onFilterMoodChange() {
    Logger.info('[TimelineSection] filterMood 改变: ' + this.filterMood)
    this.buildDateGroups()
  }
  
  // 匹配记录（搜索内容和标签）
  private matchRecord(record: LifeRecord, keyword: string): boolean {
    const lowerKeyword = keyword.toLowerCase()
    
    // 1. 搜索文字内容
    if (record.content.toLowerCase().includes(lowerKeyword)) {
      return true
    }
    
    // 2. 搜索标签名称
    if (record.tags && record.tags.length > 0) {
      for (const tagId of record.tags) {
        // 根据标签ID获取标签名称（支持自定义标签）
        const tagName = getDisplayTagName(tagId, this.customTags, this.getUIContext().getHostContext()?.resourceManager ?? null)
        if (tagName && tagName.toLowerCase().includes(lowerKeyword)) {
          return true
        }
      }
    }
    
    return false
  }

  // 判断记录是否匹配任一筛选标签
  private matchesAnyFilterTag(record: LifeRecord): boolean {
    if (!record.tags || record.tags.length === 0) {
      return false
    }
    for (const tagId of record.tags) {
      if (this.filterTagIds.includes(tagId)) {
        return true
      }
    }
    return false
  }

  // 读取格式化字符串资源（国际化；占位符 %d/%s 由参数填充）
  private getString(name: string, ...args: Array<string | number>): string {
    const rm = this.getUIContext().getHostContext()?.resourceManager
    return ResourceUtils.getString(rm, name, ...args)
  }

  // 构建扁平化的日期分组数据
  private buildDateGroups() {
    const groups: DateGroup[] = []
    const pinned: LifeRecord[] = []
    const now = new Date()
    const today = new Date(now.getFullYear(), now.getMonth(), now.getDate())

    // 遍历所有年月日，收集记录
    for (const yearNode of this.timelineData.years) {
      for (const monthNode of yearNode.months) {
        for (const dayNode of monthNode.days) {
          // 过滤记录（搜索关键词）
          let filteredRecords = dayNode.records
          if (this.searchKeyword.length > 0) {
            filteredRecords = dayNode.records.filter(record =>
              this.matchRecord(record, this.searchKeyword)
            )
          }

          // 过滤记录（标签筛选）
          if (this.filterTagIds.length > 0) {
            filteredRecords = filteredRecords.filter(record =>
              this.matchesAnyFilterTag(record)
            )
          }

          // 过滤记录（心情筛选，更新计划二期）
          if (this.filterMood.length > 0) {
            filteredRecords = filteredRecords.filter(record =>
              record.mood === this.filterMood
            )
          }

          // 分离收藏记录
          if (this.searchKeyword.length === 0) {
            for (const record of filteredRecords) {
              if (record.isPinned) {
                pinned.push(record)
              }
            }
          }

          // 从常规时间线中排除收藏记录
          const nonPinnedRecords = filteredRecords.filter(r => !r.isPinned)

          if (nonPinnedRecords.length > 0) {
            // 计算日期描述
            const recordDate = new Date(yearNode.year, monthNode.month - 1, dayNode.day)
            const diffDays = Math.floor((today.getTime() - recordDate.getTime()) / (1000 * 60 * 60 * 24))

            let dateStr = ''
            if (diffDays === 0) {
              dateStr = this.getString('today')
            } else if (diffDays === 1) {
              dateStr = this.getString('yesterday')
            } else if (diffDays === 2) {
              dateStr = this.getString('day_before_yesterday')
            } else if (diffDays < 7) {
              dateStr = this.getString('days_ago', diffDays)
            } else {
              // 非本年显示年份，本年只显示月日
              if (yearNode.year !== now.getFullYear()) {
                dateStr = this.getString('date_ymd_full', yearNode.year, monthNode.month, dayNode.day)
              } else {
                dateStr = this.getString('date_md', monthNode.month, dayNode.day)
              }
            }

            groups.push({
              year: yearNode.year,
              month: monthNode.month,
              day: dayNode.day,
              dateStr: dateStr,
              records: nonPinnedRecords
            })
          }
        }
      }
    }

    // 按日期倒序排列（最新的在前）
    groups.sort((a, b) => {
      const dateA = new Date(a.year, a.month - 1, a.day)
      const dateB = new Date(b.year, b.month - 1, b.day)
      return dateB.getTime() - dateA.getTime()
    })

    // 收藏记录也按时间倒序排列
    pinned.sort((a, b) => b.timestamp - a.timestamp)

    this.dateGroups = groups
    this.pinnedRecords = pinned
    Logger.info('[TimelineSection] 构建日期分组完成，共 ' + groups.length + ' 个日期组，收藏记录: ' + pinned.length)
  }
  
  build() {
    Column() {
      // 收藏记录专区
      if (this.pinnedRecords.length > 0) {
        this.PinnedSection()
      }

      if (this.dateGroups.length === 0) {
        // 只有没有任何记录（含收藏）才显示空状态
        if (this.pinnedRecords.length === 0) {
          this.EmptyState()
        }
      } else {
        // 时间线内容
        ForEach(this.dateGroups, (group: DateGroup, groupIndex: number) => {
          this.DateGroupBuilder(group, groupIndex)
        }, (group: DateGroup) => `${this.timelineDataVersion}-${group.year}-${group.month}-${group.day}`)
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .justifyContent(FlexAlign.Start)
  }
  
  // 空状态
  @Builder
  EmptyState() {
    Column() {
      // 图标背景
      Column() {
        Text(this.searchKeyword.length > 0 ? '🔍' : '📝')
          .fontSize(48)
      }
      .width(100)
      .height(100)
      .borderRadius(50)
      .backgroundColor(ColorUtils.primaryUltraLight(this.themeColors.primary))
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center)
      .margin({ bottom: 24 })
      
      if (this.searchKeyword.length > 0) {
        // 搜索无结果
        Text($r('app.string.no_matching_records'))
          .fontSize(20)
          .fontColor(this.themeColors.textPrimary)
          .fontWeight(FontWeight.Medium)
          .margin({ bottom: 8 })
        
        Text($r('app.string.no_matching_records_detail', this.searchKeyword))
          .fontSize(14)
          .fontColor(this.themeColors.textSecondary)
          .textAlign(TextAlign.Center)
          .lineHeight(22)
      } else {
        // 无记录
        Text($r('app.string.no_records'))
          .fontSize(20)
          .fontColor(this.themeColors.textPrimary)
          .fontWeight(FontWeight.Medium)
          .margin({ bottom: 8 })
        
        Text($r('app.string.no_records_hint'))
          .fontSize(14)
          .fontColor(this.themeColors.textSecondary)
          .textAlign(TextAlign.Center)
          .lineHeight(22)
      }
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
    .padding({ left: 40, right: 40 })
  }
  
  // 收藏记录专区
  @Builder
  PinnedSection() {
    Column() {
      // 收藏专区标题
      Row({ space: 6 }) {
        SymbolGlyph($r('sys.symbol.pin_fill'))
          .fontSize(18)
          .fontColor([this.themeColors.primary])
        Text($r('app.string.favorites'))
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.themeColors.primary)

        // 收藏数量
        Row() {
          Text(`${this.pinnedRecords.length}`)
            .fontSize(12)
            .fontColor(this.themeColors.primary)
            .fontWeight(FontWeight.Medium)
        }
        .padding({ left: 8, right: 8, top: 2, bottom: 2 })
        .backgroundColor(ColorUtils.primaryExtraLight(this.themeColors.primary))
        .borderRadius(10)
      }
      .width('100%')
      .margin({ bottom: 12 })

      // 收藏记录卡片（每张独立，无日期分隔线）
      ForEach(this.pinnedRecords, (record: LifeRecord, index: number) => {
        RecordCard({
          record: record,
          showDate: true,  // 收藏区显示完整日期
          searchKeyword: this.searchKeyword,
          onEdit: this.onEditRecord,
          onDelete: this.onDeleteRecord,
          onTogglePin: this.onTogglePin,
          onComment: this.onComment
        })
        .margin({ top: index > 0 ? 12 : 0 })
      }, (record: LifeRecord) => `pinned-${this.timelineDataVersion}-${record.id}`)
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding({ top: 4, bottom: 16 })
  }

  // 日期分组构建器
  @Builder
  DateGroupBuilder(group: DateGroup, groupIndex: number) {
    Column() {
      // 日期分隔线
      this.DateDividerBuilder(group)
      
      // 该日期下的所有记录
      ForEach(group.records, (record: LifeRecord, recordIndex: number) => {
        RecordCard({
          record: record,
          showDate: false,  // 不显示日期，因为已经在分隔线显示了
          searchKeyword: this.searchKeyword,  // 传递搜索关键词
          onEdit: this.onEditRecord,
          onDelete: this.onDeleteRecord,
          onTogglePin: this.onTogglePin,
          onComment: this.onComment
        })
        .margin({ top: recordIndex > 0 ? 12 : 8 })
      }, (record: LifeRecord) => `${this.timelineDataVersion}-${record.id}`)
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .margin({ top: groupIndex > 0 ? 20 : 0 })
    .id(`date-${group.year}-${group.month}-${group.day}`)  // 添加 id 用于滚动定位
  }
  
  // 日期分隔线
  @Builder
  DateDividerBuilder(group: DateGroup) {
    Row() {
      // 左侧装饰线
      Column()
        .width(3)
        .height(20)
        .linearGradient({
          angle: 90,
          colors: [[this.themeColors.primary, 0], [this.themeColors.primaryLight, 1]]
        })
        .borderRadius(1.5)
      
      // 日期文字
      Text(group.dateStr)
        .fontSize(16)
        .fontColor(this.themeColors.textPrimary)
        .fontWeight(FontWeight.Medium)
        .margin({ left: 10 })
      
      // 完整日期（小字）
      Text($r('app.string.date_md_prefixed', group.month, group.day))
        .fontSize(14)
        .fontColor(this.themeColors.textSecondary)
        .margin({ left: 6 })
      
      Blank()
      
      // 记录数量徽章
      if (group.records.length > 1) {
        Row() {
          Text($r('app.string.record_count_simple', group.records.length))
            .fontSize(12)
            .fontColor(this.themeColors.primary)
            .fontWeight(FontWeight.Medium)
        }
        .padding({ left: 10, right: 10, top: 4, bottom: 4 })
        .backgroundColor(ColorUtils.primaryExtraLight(this.themeColors.primary))
        .borderRadius(12)
      }
    }
    .width('100%')
    .height(32)
    .alignItems(VerticalAlign.Center)
  }
}
