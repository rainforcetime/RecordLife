// 时间卡片组件：components/TimeCard.ets
import { ThemeColors } from '../../config/ThemeConfig'
import { ThemeStateV2 } from '../../config/GlobalStateV2'

@ComponentV2
export struct TimeCard {
  @Local themeState: ThemeStateV2 = ThemeStateV2.getInstance()
  private get themeColors(): ThemeColors { return this.themeState.colors }
  
  @Param value: number = 0
  @Param label: ResourceStr = ''
  @Param description: ResourceStr = ''
  @Param cardColor: string = ''
  @Param valueColor: string = ''
  @Param labelColor: string = ''
  @Param valueFontSize: number = 36
  
  // 动画状态
  @Local private displayValue: number = 0
  @Local private scaleValue: number = 1
  @Local private opacityValue: number = 1
  
  aboutToAppear() {
    this.displayValue = this.value
  }
  
  // 值变化时触发动画
  @Monitor('value')
  private onValueChange() {
    if (this.displayValue !== this.value) {
      // 缩放动画效果
      this.scaleValue = 1.1
      this.opacityValue = 0.7
      
      setTimeout(() => {
        this.displayValue = this.value
        this.scaleValue = 1
        this.opacityValue = 1
      }, 150)
    }
  }
  
  build() {
    Column() {
      // 单位标签
      Text(this.label)
        .fontSize(14)
        .fontColor(this.labelColor || this.themeColors.textSecondary)
        .margin({ bottom: 6 })

      // 数值显示（带动画）
      Text(`${this.displayValue}`)
        .fontSize(this.valueFontSize)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.valueColor || this.themeColors.textPrimary)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .margin({ bottom: 4 })
        .scale({ x: this.scaleValue, y: this.scaleValue })
        .opacity(this.opacityValue)
        .animation({
          duration: 150,
          curve: Curve.EaseOut,
          playMode: PlayMode.Normal
        })

      // 描述文字
      Text(this.description)
        .fontSize(11)
        .fontColor(this.themeColors.textSecondary)
        .maxLines(1)
    }
    .width('100%')
    .constraintSize({ minHeight: 110 })
    .justifyContent(FlexAlign.Center)
    .backgroundColor(this.cardColor || this.themeColors.cardBackground)
    .borderRadius(16)
    .padding(12)
    .shadow({
      radius: 8,
      color: this.themeColors.shadow,
      offsetX: 0,
      offsetY: 2
    })
  }
}
