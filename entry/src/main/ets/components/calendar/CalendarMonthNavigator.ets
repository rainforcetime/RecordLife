// 月份导航组件：components/calendar/CalendarMonthNavigator.ets
import { ThemeColors, ThemeConfig } from '../../config/ThemeConfig'
import { ColorUtils } from '../../common/ColorUtils'

/**
 * 月份导航组件
 * 用于切换月份和快速跳转到今天
 */
@ComponentV2
export struct CalendarMonthNavigator {
  @Param themeColors: ThemeColors = ThemeConfig.getColors(false)

  // 当前年份和月份（父级持有）
  @Param currentYear: number = 0
  @Param currentMonth: number = 0

  // 选中的日期（父级持有，用于"今天"按钮）
  @Param selectedYear: number = 0
  @Param selectedMonth: number = 0
  @Param selectedDay: number = 0

  // 年月变化回调
  @Event onMonthChange: () => void = () => {}
  @Event onCurrentYearMonthChange: (year: number, month: number) => void = () => {}
  @Event onSelectedDateChange: (year: number, month: number, day: number) => void = () => {}

  build() {
    Row() {
      // 上一月按钮
      this.PrevMonthButton()

      // 当前年月显示
      this.CurrentYearMonth()

      // 下一月按钮
      this.NextMonthButton()

      // 今天按钮
      this.TodayButton()
    }
    .width('100%')
    .constraintSize({ minHeight: 64 })
    .padding({ left: 16, right: 16 })
  }

  // 上一月按钮
  @Builder
  PrevMonthButton() {
    Row() {
      SymbolGlyph($r('sys.symbol.chevron_left'))
        .fontSize(18)
        .fontColor([this.themeColors.textSecondary])
    }
    .width(44)
    .height(44)
    .justifyContent(FlexAlign.Center)
    .backgroundColor(this.themeColors.cardBackground)
    .borderRadius(18)
    .shadow({
      radius: 4,
      color: this.themeColors.shadow,
      offsetX: 0,
      offsetY: 1
    })
    .accessibilityText($r('app.string.a11y_previous_month'))
    .onClick(() => {
      let year = this.currentYear
      let month = this.currentMonth
      if (month === 1) {
        month = 12
        year--
      } else {
        month--
      }
      this.onCurrentYearMonthChange(year, month)
      this.onMonthChange()
    })
  }

  // 当前年月显示
  @Builder
  CurrentYearMonth() {
    Column() {
      Text($r('app.string.year_value', this.currentYear))
        .fontSize(14)
        .fontColor(this.themeColors.textSecondary)

      Text($r('app.string.month_value', this.currentMonth))
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.themeColors.textPrimary)
    }
    .layoutWeight(1)
    .alignItems(HorizontalAlign.Center)
  }

  // 下一月按钮
  @Builder
  NextMonthButton() {
    Row() {
      SymbolGlyph($r('sys.symbol.chevron_right'))
        .fontSize(18)
        .fontColor([this.themeColors.textSecondary])
    }
    .width(44)
    .height(44)
    .justifyContent(FlexAlign.Center)
    .backgroundColor(this.themeColors.cardBackground)
    .borderRadius(18)
    .shadow({
      radius: 4,
      color: this.themeColors.shadow,
      offsetX: 0,
      offsetY: 1
    })
    .accessibilityText($r('app.string.a11y_next_month'))
    .onClick(() => {
      let year = this.currentYear
      let month = this.currentMonth
      if (month === 12) {
        month = 1
        year++
      } else {
        month++
      }
      this.onCurrentYearMonthChange(year, month)
      this.onMonthChange()
    })
  }

  // 今天按钮
  @Builder
  TodayButton() {
    Row() {
      SymbolGlyph($r('sys.symbol.calendar'))
        .fontSize(16)
        .fontColor([this.themeColors.primary])
        .margin({ right: 4 })

      Text($r('app.string.today'))
        .fontSize(14)
        .fontColor(this.themeColors.primary)
        .fontWeight(FontWeight.Medium)
    }
    .height(44)
    .padding({ left: 14, right: 14 })
    .backgroundColor(ColorUtils.primaryUltraLight(this.themeColors.primary))
    .borderRadius(22)
    .margin({ left: 12 })
    .accessibilityText($r('app.string.today'))
    .onClick(() => {
      const now = new Date()
      const year = now.getFullYear()
      const month = now.getMonth() + 1
      this.onCurrentYearMonthChange(year, month)
      this.onSelectedDateChange(year, month, now.getDate())
      this.onMonthChange()
    })
  }
}
