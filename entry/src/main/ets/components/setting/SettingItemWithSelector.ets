// 带选择器的设置项组件（emoji 彩色圆角图标）
import { ThemeColors, ThemeConfig } from '../../config/ThemeConfig'
import { SettingIcon } from './SettingIcon'

@ComponentV2
export struct SettingItemWithSelector {
  @Param label: ResourceStr = ''
  @Param currentValue: string = ''
  @Param options: string[] = []
  @Param icon: string = ''  // emoji 图标（可选，我的页 UI 重构轮次1）
  @Param iconBg: string = ''  // 图标容器底色
  @Param themeColors: ThemeColors = ThemeConfig.getColors(false)
  @Event onSelect: (value: string) => void = () => {}

  build() {
    Row() {
      SettingIcon({ icon: this.icon, iconBg: this.iconBg, isDark: this.themeColors.isDark })

      Text(this.label)
        .fontSize(16)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.themeColors.textPrimary)
        .maxLines(2)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .layoutWeight(1)

      Row() {
        Text(this.currentValue)
          .fontSize(14)
          .fontColor(this.themeColors.textSecondary)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .constraintSize({ maxWidth: 150 })
        SymbolGlyph($r('sys.symbol.chevron_right'))
          .fontSize(20)
          .fontColor([this.themeColors.iconColor])
          .margin({ left: 5 })
      }
      .onClick(() => {
        // 显示选择器
        this.showSelector()
      })
    }
    .padding({ top: 16, bottom: 16, left: 16, right: 16 })
    .accessibilityGroup(true)
    .width('100%')
  }

  private showSelector() {
    // 使用UIContext.showTextPickerDialog替代已废弃的TextPickerDialog.show
    const uiContext = this.getUIContext()
    uiContext.showTextPickerDialog({
      range: this.options,
      selected: this.options.indexOf(this.currentValue),
      onAccept: (value: TextPickerResult) => {
        const index = value.index as number
        this.onSelect(this.options[index])
      }
    })
  }
}
