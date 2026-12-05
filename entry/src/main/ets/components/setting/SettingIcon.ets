// 设置项图标（emoji + 彩色圆角容器，我的页 UI 重构轮次1）
import { DesignTokens } from '../../config/DesignTokens'

@ComponentV2
export struct SettingIcon {
  @Param icon: string = ''  // emoji
  @Param iconBg: string = ''  // 容器底色（调用方传入固定色；空则默认浅灰）
  @Param isDark: boolean = false

  build() {
    if (this.icon.length > 0) {
      Text(this.icon)
        .fontSize(20)
        .maxFontScale(1.5)
        .width(40)
        .height(40)
        .textAlign(TextAlign.Center)
        .borderRadius(DesignTokens.RADIUS_CONTROL)
        .backgroundColor(this.iconBg.length > 0 ? this.iconBg : (this.isDark ? '#33FFFFFF' : '#F2F3F5'))
        .margin({ right: 12 })
    }
  }
}
