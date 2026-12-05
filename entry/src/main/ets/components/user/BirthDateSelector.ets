// 出生日期设置组件
import { BirthDateRow } from './BirthDateRow';
import { TargetAgeRow } from './TargetAgeRow';
import { ThemeColors, ThemeConfig } from '../../config/ThemeConfig';

@ComponentV2
export struct BirthDateSelector {
  @Param birthDate: Date = new Date();
  @Param targetAge: number = 80;

  // 主题颜色配置
  @Param themeColors: ThemeColors = ThemeConfig.getColors(false)

  @Event onBirthDateChange: (date: Date) => void = () => {}
  @Event onTargetAgeChange: (age: number) => void = () => {}

  build() {
    Column() {
      // 出生日期行
      BirthDateRow({
        birthDate: this.birthDate,
        themeColors: this.themeColors,
        onBirthDateChange: (date: Date) => {
          this.onBirthDateChange(date)
        }
      })

      // 目标年龄行
      TargetAgeRow({
        targetAge: this.targetAge,
        themeColors: this.themeColors,
        onTargetAgeChange: (age: number) => {
          this.onTargetAgeChange(age)
        }
      })
    }
    .width('100%')
  }
}
