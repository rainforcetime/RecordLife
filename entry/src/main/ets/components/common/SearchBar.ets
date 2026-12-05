// 搜索栏组件：components/SearchBar.ets
import { ThemeColors, ThemeConfig } from '../../config/ThemeConfig'

@ComponentV2
export struct SearchBar {
  @Param themeColors: ThemeColors = ThemeConfig.getColors(false)

  // 搜索关键词（由父级持有，经事件回传）
  @Param searchText: string = ''
  // 是否显示搜索框
  @Param isSearching: boolean = false
  @Event onSearchTextChange: (value: string) => void = () => {}
  @Event onIsSearchingChange: (value: boolean) => void = () => {}

  // 占位符文本
  @Param placeholder: ResourceStr = $r('app.string.search_records')

  build() {
    Row() {
      if (this.isSearching) {
        // 搜索模式：显示输入框
        Row() {
          // 搜索图标
          SymbolGlyph($r('sys.symbol.magnifyingglass'))
            .fontSize(18)
            .fontColor([this.themeColors.textSecondary])
            .margin({ left: 12, right: 8 })

          // 输入框
          TextInput({ text: this.searchText, placeholder: this.placeholder })
            .id('search_input')
            .layoutWeight(1)
            .height(40)
            .backgroundColor('transparent')
            .placeholderColor(this.themeColors.textSecondary)
            .placeholderFont({ size: 14 })
            .fontColor(this.themeColors.textPrimary)
            .fontSize(14)
            .caretColor(this.themeColors.primary)
            .onChange((value: string) => {
              this.onSearchTextChange(value)
            })
            .onAppear(() => {
              // 输入框出现时自动请求焦点，弹出输入法
              focusControl.requestFocus('search_input')
            })
            .onBlur(() => {
              // 失去焦点时，如果搜索内容为空，则还原搜索框状态
              if (this.searchText.length === 0) {
                this.onIsSearchingChange(false)
              }
            })

          // 清除按钮
          if (this.searchText.length > 0) {
            SymbolGlyph($r('sys.symbol.xmark_circle_fill'))
              .fontSize(18)
              .fontColor([this.themeColors.textSecondary])
              .margin({ right: 8 })
              .onClick(() => {
                this.onSearchTextChange('')
              })
          }

          // 取消按钮
          Text($r('app.string.cancel'))
            .fontSize(14)
            .fontColor(this.themeColors.primary)
            .margin({ right: 12 })
            .onClick(() => {
              this.onSearchTextChange('')
              this.onIsSearchingChange(false)
            })
        }
        .width('100%')
        .height(44)
        .backgroundColor(this.themeColors.cardBackground)
        .borderRadius(22)
        .shadow({
          radius: 8,
          color: this.themeColors.shadow,
          offsetX: 0,
          offsetY: 2
        })
      } else {
        // 正常模式：显示搜索按钮
        Row() {
          SymbolGlyph($r('sys.symbol.magnifyingglass'))
            .fontSize(20)
            .fontColor([this.themeColors.primary])

          Text(this.placeholder)
            .fontSize(15)
            .fontColor(this.themeColors.textSecondary)
            .margin({ left: 8 })
        }
        .width('100%')
        .height(48)
        .justifyContent(FlexAlign.Center)
        .backgroundColor(this.themeColors.cardBackground)
        .borderRadius(24)
        .shadow({
          radius: 12,
          color: this.themeColors.shadow,
          offsetX: 0,
          offsetY: 4
        })
        .onClick(() => {
          this.onIsSearchingChange(true)
        })
      }
    }
    .width('100%')
  }
}
