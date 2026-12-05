// 带开关的设置项组件（隐私模式等，我的页 UI 重构轮次1）
import { ThemeColors, ThemeConfig } from '../../config/ThemeConfig'
import { SettingIcon } from './SettingIcon'

@ComponentV2
export struct SettingItemWithSwitch {
  @Param label: ResourceStr = ''
  @Param summary: ResourceStr = ''
  @Param icon: string = ''  // emoji
  @Param iconBg: string = ''  // 图标容器底色
  @Param isOn: boolean = false
  @Param themeColors: ThemeColors = ThemeConfig.getColors(false)
  @Event onChange: (isOn: boolean) => void = () => {}

  build() {
    Row() {
      SettingIcon({ icon: this.icon, iconBg: this.iconBg, isDark: this.themeColors.isDark })

      Column() {
        Text(this.label)
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.themeColors.textPrimary)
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

      Toggle({ type: ToggleType.Switch, isOn: this.isOn })
        .selectedColor(this.themeColors.primary)
        .onChange((isOn: boolean) => {
          this.onChange(isOn)
        })
    }
    .padding({ top: 16, bottom: 16, left: 16, right: 16 })
    .accessibilityGroup(true)
    .width('100%')
  }
}
