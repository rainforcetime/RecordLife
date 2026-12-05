// 设置分组卡片容器（统一悬浮卡片样式，消除 AccountPage 重复代码，我的页 UI 重构轮次1）
import { ThemeColors, ThemeConfig } from '../../config/ThemeConfig'
import { DesignTokens } from '../../config/DesignTokens'

@ComponentV2
export struct SettingsGroupCard {
  @BuilderParam content: () => void
  @Param themeColors: ThemeColors = ThemeConfig.getColors(false)

  build() {
    Column() {
      this.content()
    }
    .width(DesignTokens.CONTENT_WIDTH)
    .backgroundColor(this.themeColors.cardBackground)
    .borderRadius(DesignTokens.RADIUS_GROUP)
    .margin({ bottom: 6 })
    .padding(DesignTokens.SPACE_M)
    .shadow({
      radius: 12,
      color: this.themeColors.shadow,
      offsetX: 0,
      offsetY: 4
    })
  }
}
