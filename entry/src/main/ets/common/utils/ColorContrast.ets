/**
 * 颜色对比度工具（common/utils/ColorContrast.ets）
 * 依据 WCAG 2.1 相对亮度计算前景/背景对比度，保证彩色底上的文字可读。
 * 用于主题色、标签色等用户可选颜色上的文字/图标取色。
 */
export class ColorContrast {
  private static readonly WHITE: string = '#FFFFFF'
  private static readonly BLACK: string = '#1A1A1A'
  private static readonly MIN_RATIO: number = 4.5

  // 在指定背景上选择对比度更高的前景色（白或近黑）
  static getOnColor(background: string): string {
    const bg = ColorContrast.hexToRgb(background)
    if (!bg) {
      return ColorContrast.WHITE
    }
    const bgLum = ColorContrast.luminance(bg)
    const whiteLum = 1
    const blackLum = ColorContrast.luminance([26, 26, 26])
    const whiteRatio = ColorContrast.contrast(bgLum, whiteLum)
    const blackRatio = ColorContrast.contrast(bgLum, blackLum)
    return whiteRatio >= blackRatio ? ColorContrast.WHITE : ColorContrast.BLACK
  }

  // 将指定颜色调整为在背景上达到可读对比度的文本色（不改变色相太多）
  static readableText(color: string, background: string): string {
    const bg = ColorContrast.hexToRgb(background)
    const fg = ColorContrast.hexToRgb(color)
    if (!bg || !fg) {
      return ColorContrast.getOnColor(background)
    }
    const bgLum = ColorContrast.luminance(bg)
    const useWhite = bgLum < 0.5
    const target: number[] = useWhite ? [255, 255, 255] : [0, 0, 0]
    let current: number[] = fg
    for (let i = 0; i < 12; i++) {
      const ratio = ColorContrast.contrast(ColorContrast.luminance(current), bgLum)
      if (ratio >= ColorContrast.MIN_RATIO) {
        return ColorContrast.toHex(current)
      }
      current = ColorContrast.blend(current, target, 0.18)
    }
    return useWhite ? ColorContrast.WHITE : ColorContrast.BLACK
  }

  private static hexToRgb(hex: string): number[] | null {
    let value = hex.trim()
    if (value.length === 9 && value.startsWith('#')) {
      value = '#' + value.substring(3)
    }
    if (value.length !== 7 || !value.startsWith('#')) {
      return null
    }
    const r = parseInt(value.substring(1, 3), 16)
    const g = parseInt(value.substring(3, 5), 16)
    const b = parseInt(value.substring(5, 7), 16)
    if (Number.isNaN(r) || Number.isNaN(g) || Number.isNaN(b)) {
      return null
    }
    return [r, g, b]
  }

  private static toHex(rgb: number[]): string {
    const r = ColorContrast.clamp(rgb[0]).toString(16).padStart(2, '0')
    const g = ColorContrast.clamp(rgb[1]).toString(16).padStart(2, '0')
    const b = ColorContrast.clamp(rgb[2]).toString(16).padStart(2, '0')
    return ('#' + r + g + b).toUpperCase()
  }

  private static clamp(value: number): number {
    if (value < 0) {
      return 0
    }
    if (value > 255) {
      return 255
    }
    return Math.round(value)
  }

  private static blend(from: number[], to: number[], amount: number): number[] {
    return [
      from[0] + (to[0] - from[0]) * amount,
      from[1] + (to[1] - from[1]) * amount,
      from[2] + (to[2] - from[2]) * amount
    ]
  }

  private static luminance(rgb: number[]): number {
    return 0.2126 * ColorContrast.channel(rgb[0]) +
      0.7152 * ColorContrast.channel(rgb[1]) +
      0.0722 * ColorContrast.channel(rgb[2])
  }

  private static channel(value: number): number {
    const s = value / 255
    return s <= 0.03928 ? s / 12.92 : Math.pow((s + 0.055) / 1.055, 2.4)
  }

  private static contrast(l1: number, l2: number): number {
    const lighter = l1 > l2 ? l1 : l2
    const darker = l1 > l2 ? l2 : l1
    return (lighter + 0.05) / (darker + 0.05)
  }
}
