/**
 * V2 全局状态（@ObservedV2 + @Trace）
 * 用于 V2 组件读取主题与轻量 UI 状态；由 V1 写入方（ThemeManager/ConfigManager/Index/EntryAbility）同步写入。
 * 存量 V1 AppStorage 仍保留，保证未迁移组件不受影响。
 */
import { ThemeColors, ThemeConfig } from './ThemeConfig'

@ObservedV2
export class ThemeStateV2 {
  @Trace colors: ThemeColors = ThemeConfig.getColors(false)
  @Trace isDarkMode: boolean = false

  private static shared: ThemeStateV2 | null = null

  static getInstance(): ThemeStateV2 {
    if (ThemeStateV2.shared === null) {
      ThemeStateV2.shared = new ThemeStateV2()
    }
    return ThemeStateV2.shared
  }
}

@ObservedV2
export class UiStateV2 {
  @Trace privacyMode: boolean = false
  @Trace fontScale: number = 1
  @Trace homeVisible: boolean = true
  @Trace cardQuickRecord: boolean = false
  @Trace exportProgress: number = 0
  @Trace exportProgressMsg: string = ''

  private static shared: UiStateV2 | null = null

  static getInstance(): UiStateV2 {
    if (UiStateV2.shared === null) {
      UiStateV2.shared = new UiStateV2()
    }
    return UiStateV2.shared
  }
}
