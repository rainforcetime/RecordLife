/**
 * 设计 Token（config/DesignTokens.ets）
 * 统一间距、圆角、触控尺寸与内容宽度，新增/改动 UI 优先使用。
 */
export class DesignTokens {
  // 间距
  static readonly SPACE_XS: number = 4
  static readonly SPACE_S: number = 8
  static readonly SPACE_M: number = 12
  static readonly SPACE_MD: number = 16
  static readonly SPACE_L: number = 24
  static readonly SPACE_XL: number = 32

  // 圆角
  static readonly RADIUS_CONTROL: number = 12
  static readonly RADIUS_GROUP: number = 14
  static readonly RADIUS_CARD: number = 16

  // 触控
  static readonly TOUCH_MIN: number = 44

  // 页面内容宽度
  static readonly CONTENT_WIDTH: string = '90%'
}
