// 目标年龄选择组件
import { ConfigManager } from '../../config/ConfigManager';
import { ThemeColors, ThemeConfig } from '../../config/ThemeConfig';
import { common } from '@kit.AbilityKit';

@ComponentV2
export struct TargetAgeRow {
  @Param targetAge: number = 80;
  @Local showAgePicker: boolean = false;
  
  // 主题颜色配置
  @Param themeColors: ThemeColors = ThemeConfig.getColors(false)
  @Event onTargetAgeChange: (age: number) => void = () => {}

  private configManager: ConfigManager | null = null;

  aboutToAppear() {
    ConfigManager.getInstance(this.getUIContext().getHostContext() as common.UIAbilityContext).then((manager: ConfigManager) => {
      this.configManager = manager;
    });
  }

  build() {
    Row() {
      Text($r('app.string.target_age'))
        .fontSize(16)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.themeColors.textPrimary)

      Blank()

      // 目标年龄显示
      Text($r('app.string.age_years', this.targetAge))
        .fontSize(15)
        .fontColor(this.themeColors.success)
        .margin({ right: 12 })

      // 编辑按钮
      Button({ type: ButtonType.Circle }) {
        Text('✏️')
          .fontSize(16)
      }
      .width(36)
      .height(36)
      .backgroundColor(this.themeColors.background)
      .onClick(() => {
        this.showAgePicker = true;
      })
    }
    .width('100%')
    .height(56)
    .padding({ left: 20, right: 20 })
    .backgroundColor(this.themeColors.cardBackground)
    .borderRadius(16)
    .margin({ top: 12 })
    .shadow({
      radius: 8,
      color: this.themeColors.shadow,
      offsetX: 0,
      offsetY: 2
    })
    .bindSheet(this.showAgePicker, this.AgePickerSheet(), {
      height: 350,
      backgroundColor: this.themeColors.cardBackground,
      dragBar: true
    })
  }

  // 年龄选择器弹窗
  @Builder
  AgePickerSheet() {
    Column() {
      Text($r('app.string.set_target_age'))
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.themeColors.textPrimary)
        .margin({ top: 20, bottom: 20 })

      Row() {
        Button('-')
          .width(50)
          .height(50)
          .fontSize(24)
          .backgroundColor(this.themeColors.background)
          .fontColor(this.themeColors.textPrimary)
          .onClick(() => {
            if (this.targetAge > 1) {
              this.onTargetAgeChange(this.targetAge - 1);
            }
          })

        Text(`${this.targetAge}`)
          .fontSize(48)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.themeColors.success)
          .margin({ left: 30, right: 30 })

        Button('+')
          .width(50)
          .height(50)
          .fontSize(24)
          .backgroundColor(this.themeColors.background)
          .fontColor(this.themeColors.textPrimary)
          .onClick(() => {
            if (this.targetAge < 150) {
              this.onTargetAgeChange(this.targetAge + 1);
            }
          })
      }
      .margin({ bottom: 20 })

      Text($r('app.string.age_unit'))
        .fontSize(16)
        .fontColor(this.themeColors.textSecondary)

      Button($r('app.string.confirm'))
        .width('80%')
        .height(44)
        .backgroundColor(this.themeColors.success)
        .fontColor(Color.White)
        .margin({ top: 20 })
        .onClick(() => {
          // 保存到配置
          if (this.configManager) {
            this.configManager.setTargetAge(this.targetAge);
          }
          this.showAgePicker = false;
        })
    }
    .width('100%')
    .padding(16)
  }
}
