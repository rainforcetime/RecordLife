// 带信息的设置项组件（emoji 彩色圆角图标）
import { ThemeColors, ThemeConfig } from '../../config/ThemeConfig'
import { SettingIcon } from './SettingIcon'

@ComponentV2
export struct SettingItemWithInfo {
  @Param label: ResourceStr = ''
  @Param info: ResourceStr = ''
  @Param icon: string = ''  // emoji 图标（可选，更新计划五期）
  @Param iconBg: string = ''  // 图标容器底色（我的页 UI 重构轮次1）
  @Param themeColors: ThemeColors = ThemeConfig.getColors(false)

  build() {
    Row() {
      SettingIcon({ icon: this.icon, iconBg: this.iconBg, isDark: this.themeColors.isDark })

      Text(this.label)
        .fontSize(16)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.themeColors.textPrimary)
        .layoutWeight(1)

      Text(this.info)
        .fontSize(14)
        .fontColor(this.themeColors.textSecondary)
    }
    .padding(15)
    .accessibilityGroup(true)
    .width('100%')
  }
}
