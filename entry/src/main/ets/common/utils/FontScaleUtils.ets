/**
 * 应用内全局字体缩放（common/utils/FontScaleUtils.ets）
 * 使用 ApplicationContext.setFontSizeScale 让「设置 → 字体大小」对所有 fp 文本生效，
 * 避免逐组件手动乘 fontScale。必须在主线程调用。
 */
import { common } from '@kit.AbilityKit'
import { Logger } from './Logger'

export class FontScaleUtils {
  static apply(context: common.UIAbilityContext, userScale: number): void {
    const scale = userScale > 0 ? userScale : 1
    try {
      context.getApplicationContext().setFontSizeScale(scale)
    } catch (error) {
      Logger.error('[FontScaleUtils] 设置全局字体缩放失败: ' + JSON.stringify(error))
    }
  }
}
