// 分享首页卡片组件：components/share/ShareHomeCard.ets
// 专门用于生成首页分享图片的组件
import { TimeData } from '../../common/types'
import { ThemeColors } from '../../config/ThemeConfig'
import { ThemeStateV2 } from '../../config/GlobalStateV2'

@ComponentV2
export struct ShareHomeCard {
  @Local themeState: ThemeStateV2 = ThemeStateV2.getInstance()
  private get themeColors(): ThemeColors { return this.themeState.colors }
  @Param birthDate: Date = new Date('1990-01-01T00:00:00Z')
  @Param targetAge: number = 80
  @Param timeData: TimeData = {
    years: 0,
    months: 0,
    days: 0,
    hours: 0,
    minutes: 0,
    seconds: 0
  }
  @Param isRemainingMode: boolean = false
  @Param isAccumulatedMode: boolean = true
  
  // 计算数值的显示权重（基于数值位数）
  private getValueWeight(value: number): number {
    const digitCount = value.toString().length;
    // 基硈权重1.0，每增加一位增加0.15权重
    return 1.0 + (digitCount - 1) * 0.15;
  }
  
  build() {
    Column() {
      // 顶部标题栏
      Row() {
        // App Logo 和名称
        Row({ space: 8 }) {
          Text('⏱️')
            .fontSize(20)
          
          Column() {
            Text($r('app.string.living'))
              .fontSize(14)
              .fontWeight(FontWeight.Bold)
              .fontColor('#333333')
            
            Text(this.formatDateTime(new Date()))
              .fontSize(11)
              .fontColor('#999999')
          }
          .alignItems(HorizontalAlign.Start)
        }
        
        Blank()
        
        // 水印
        Text('RecordLife')
          .fontSize(10)
          .fontColor('#CCCCCC')
      }
      .width('100%')
      .padding({ left: 20, right: 20, top: 16, bottom: 12 })
      
      // 分隔线
      Divider()
        .color('#EEEEEE')
        .margin({ left: 20, right: 20 })
      
      // 内容区域
      Column() {
        // 目标年龄
        Row({ space: 8 }) {
          Text('🎯')
            .fontSize(14)
          
          Text($r('app.string.target_age_label', this.targetAge))
            .fontSize(13)
            .fontColor('#666666')
        }
        .width('100%')
        .margin({ bottom: 16 })
        
        // 模式标签
        Row({ space: 8 }) {
          Text(this.isRemainingMode ? $r('app.string.remaining_time') : $r('app.string.alive_time'))
            .fontSize(12)
            .fontColor('#FFFFFF')
            .backgroundColor(this.isRemainingMode ? '#4CAF50' : '#F44336')
            .padding({ left: 10, right: 10, top: 4, bottom: 4 })
            .borderRadius(12)
          
          Text(this.isAccumulatedMode ? $r('app.string.accumulated_mode') : $r('app.string.non_accumulated'))
            .fontSize(12)
            .fontColor('#FFFFFF')
            .backgroundColor('#2196F3')
            .padding({ left: 10, right: 10, top: 4, bottom: 4 })
            .borderRadius(12)
        }
        .width('100%')
        .margin({ bottom: 16 })
        
        // 时间数据展示
        Column() {
          // 第一行：年月日（根据数值长度自适应宽度）
          Row() {
            Column() {
              this.TimeItem(this.timeData.years, $r('app.string.years'), this.isRemainingMode ? '#4CAF50' : '#F44336')
            }
            .layoutWeight(this.getValueWeight(this.timeData.years))
            .margin({ right: 8 })

            Column() {
              this.TimeItem(this.timeData.months, $r('app.string.months'), '#FFA726')
            }
            .layoutWeight(this.getValueWeight(this.timeData.months))
            .margin({ right: 8 })

            Column() {
              this.TimeItem(this.timeData.days, $r('app.string.days'), '#66BB6A')
            }
            .layoutWeight(this.getValueWeight(this.timeData.days))
          }
          .width('100%')
          .margin({ bottom: 8 })
          
          // 第二行：时
          Row({ space: 8 }) {
            this.TimeItem(this.timeData.hours, $r('app.string.hours'), '#42A5F5')
          }
          .width('100%')
          .margin({ bottom: 8 })
          // 第三行：分
          Row({ space: 8 }) {
            this.TimeItem(this.timeData.minutes, $r('app.string.minutes'), '#AB47BC')
          }
          .width('100%')
          .margin({ bottom: 8 })
          // 第四行：秒
          Row({ space: 8 }) {
            this.TimeItem(this.timeData.seconds, $r('app.string.seconds'), '#FFEE58')
          }
          .width('100%')
        }
        .width('100%')
      }
      .width('100%')
      .padding(20)
      .alignItems(HorizontalAlign.Start)
      
      // 底部水印
      Row() {
        Blank()
        
        Row({ space: 4 }) {
          Text($r('app.string.from_prefix'))
            .fontSize(10)
            .fontColor('#CCCCCC')
          
          Text('RecordLife')
            .fontSize(10)
            .fontColor(this.themeColors.primary)
            .fontWeight(FontWeight.Medium)
        }
      }
      .width('100%')
      .padding({ left: 20, right: 20, bottom: 16 })
    }
    .width(340)
    .backgroundColor('#FFFFFF')
    .borderRadius(4)
    .shadow({
      radius: 20,
      color: 'rgba(0, 0, 0, 0.15)',
      offsetX: 0,
      offsetY: 4
    })
  }
  
  // 时间项组件
  @Builder
  TimeItem(value: number, label: ResourceStr, color: string) {
    Column() {
      Text(value.toString())
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .fontColor(color)
      
      Text(label)
        .fontSize(12)
        .fontColor('#999999')
        .margin({ top: 4 })
    }
    .width('100%')
    .height(80)
    .justifyContent(FlexAlign.Center)
    .padding(12)
    .backgroundColor('#F5F5F5')
    .borderRadius(8)
  }
  
  // 格式化出生日期
  private formatBirthDate(date: Date): string {
    const year = date.getFullYear()
    const month = (date.getMonth() + 1).toString().padStart(2, '0')
    const day = date.getDate().toString().padStart(2, '0')
    return `${year}-${month}-${day}`
  }
  
  // 格式化日期时间
  private formatDateTime(date: Date): string {
    const year = date.getFullYear()
    const month = (date.getMonth() + 1).toString().padStart(2, '0')
    const day = date.getDate().toString().padStart(2, '0')
    const hours = date.getHours().toString().padStart(2, '0')
    const minutes = date.getMinutes().toString().padStart(2, '0')
    
    return `${year}-${month}-${day} ${hours}:${minutes}`
  }
}
