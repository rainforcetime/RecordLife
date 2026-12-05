/**
 * 安全区工具（common/utils/SafeAreaUtils.ets）
 * 读取状态栏 / 导航条避让区高度（vp），替代 48/24 等固定魔法数。
 */
import { common } from '@kit.AbilityKit'
import { window, UIContext } from '@kit.ArkUI'
import { Logger } from './Logger'

export interface SafeAreaInsets {
  top: number
  bottom: number
}

export class SafeAreaUtils {
  static async get(context: common.UIAbilityContext, uiContext: UIContext): Promise<SafeAreaInsets> {
    try {
      const mainWindow = await window.getLastWindow(context)
      const system = mainWindow.getWindowAvoidArea(window.AvoidAreaType.TYPE_SYSTEM)
      const navigation = mainWindow.getWindowAvoidArea(window.AvoidAreaType.TYPE_NAVIGATION_INDICATOR)
      const top = uiContext.px2vp(system.topRect.height)
      const systemBottom = uiContext.px2vp(system.bottomRect.height)
      const navigationBottom = uiContext.px2vp(navigation.bottomRect.height)
      const bottom = systemBottom > navigationBottom ? systemBottom : navigationBottom
      return {
        top: top > 0 ? top : 24,
        bottom: bottom > 0 ? bottom : 16
      }
    } catch (error) {
      Logger.error('[SafeAreaUtils] 获取安全区失败: ' + JSON.stringify(error))
      return { top: 24, bottom: 16 }
    }
  }
}
