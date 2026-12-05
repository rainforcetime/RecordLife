// 数字滚动动画组件：components/AnimatedNumber.ets
import { ThemeColors, ThemeConfig } from '../../config/ThemeConfig'

@ComponentV2
export struct AnimatedNumber {
  @Param themeColors: ThemeColors = ThemeConfig.getColors(false)
  
  // 当前显示的数字
  @Param number: number = 0
  
  // 字体大小
  @Param fontSize: number = 28
  
  // 字体颜色
  @Param fontColor: string = '#FF6B6B'
  
  // 字体粗细
  @Param fontWeight: FontWeight = FontWeight.Bold
  
  // 动画时长（毫秒）
  @Param animationDuration: number = 300
  
  // 上一次的数字（用于动画）
  @Local private previousNumber: number = 0
  
  // 是否需要动画
  @Local private needAnimation: boolean = false
  
  // 动画偏移量
  @Local private offsetY: number = 0
  
  // 透明度（重命名避免与内置属性冲突）
  @Local private opacityValue: number = 1
  
  aboutToAppear() {
    this.previousNumber = this.number
  }
  
  // 数字变化时触发动画
  @Monitor('number')
  private onNumberChange() {
    if (this.previousNumber !== this.number) {
      // 触发滚动动画
      this.needAnimation = true
      this.offsetY = -20  // 从上方滑入
      this.opacityValue = 0
    
      // 动画结束后更新
      setTimeout(() => {
        this.previousNumber = this.number
        this.offsetY = 0
        this.opacityValue = 1
        this.needAnimation = false
      }, this.animationDuration)
    }
  }
  
  build() {
    Text(this.number.toString())
      .fontSize(this.fontSize)
      .fontColor(this.fontColor)
      .fontWeight(this.fontWeight)
      .translate({ y: this.offsetY })
      .opacity(this.opacityValue)
      .animation(this.needAnimation ? {
        duration: this.animationDuration,
        curve: Curve.EaseOut,
        playMode: PlayMode.Normal
      } : undefined)
  }
}

// 带单位的时间卡片动画组件
@ComponentV2
export struct AnimatedTimeValue {
  @Param themeColors: ThemeColors = ThemeConfig.getColors(false)
  
  // 数值
  @Param value: number = 0
  
  // 单位标签
  @Param label: ResourceStr = ''
  
  // 描述文字
  @Param description: ResourceStr = ''
  
  // 卡片背景色
  @Param cardColor: string = '#FFE8E8'
  
  // 数值颜色
  @Param valueColor: string = '#FF6B6B'
  
  // 数值字体大小
  @Param valueFontSize: number = 28
  
  build() {
    Column() {
      // 数值和单位
      Row() {
        AnimatedNumber({
          number: this.value,
          fontSize: this.valueFontSize,
          fontColor: this.valueColor,
          fontWeight: FontWeight.Bold,
          animationDuration: 300,
          themeColors: this.themeColors
        })
        
        Text(this.label)
          .fontSize(16)
          .fontColor(this.valueColor)
          .fontWeight(FontWeight.Medium)
          .margin({ left: 4 })
      }
      .height(this.valueFontSize + 8)
      
      // 描述文字
      Text(this.description)
        .fontSize(12)
        .fontColor(this.themeColors.textSecondary)
        .margin({ top: 8 })
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
    }
    .width('100%')
    .padding({ top: 16, bottom: 16, left: 12, right: 12 })
    .backgroundColor(this.cardColor)
    .borderRadius(16)
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
  }
}
