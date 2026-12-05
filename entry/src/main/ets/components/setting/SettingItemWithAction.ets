// 带操作的设置项组件（emoji 彩色圆角图标，更多页 UI 统一）
import { ThemeColors, ThemeConfig } from '../../config/ThemeConfig'
import { SettingIcon } from './SettingIcon'

@ComponentV2
export struct SettingItemWithAction {
  @Param label: ResourceStr = ''
  @Param summary: ResourceStr = ''
  @Param isDestructive: boolean = false
  @Param icon: string = ''  // emoji 图标（可选）
  @Param iconBg: string = ''  // 图标容器底色
  @Param themeColors: ThemeColors = ThemeConfig.getColors(false)
  @Event onAction: () => void = () => {}

  build() {
    Row() {
      SettingIcon({ icon: this.icon, iconBg: this.iconBg, isDark: this.themeColors.isDark })

      Column() {
        Text(this.label)
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.isDestructive ? '#FF3B30' : this.themeColors.textPrimary)
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        if (this.summary) {
          Text(this.summary)
            .fontSize(12)
            .fontColor(this.themeColors.textSecondary)
            .maxLines(2)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .margin({ top: 3 })
        }
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)

      SymbolGlyph($r('sys.symbol.chevron_right'))
        .fontSize(20)
        .fontColor([this.themeColors.iconColor])
    }
    .padding({ top: 16, bottom: 16, left: 16, right: 16 })
    .accessibilityGroup(true)
    .width('100%')
    .onClick(() => {
      this.onAction()
    })
  }
}
