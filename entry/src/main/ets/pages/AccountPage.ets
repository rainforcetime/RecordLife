// 账号设置页面：pages/AccountPage.ets
import { common } from '@kit.AbilityKit'
import { ResourceUtils } from '../common/utils/ResourceUtils'
import { promptAction, PromptAction } from '@kit.ArkUI'
import { ThemeColors, ThemeConfig } from '../config/ThemeConfig'
import { ThemeStateV2 } from '../config/GlobalStateV2'
import { BusinessError } from '@kit.BasicServicesKit'
import { SettingItem } from '../components/setting/SettingItem'
import { SettingIcon } from '../components/setting/SettingIcon'
import { SettingItemWithSelector } from '../components/setting/SettingItemWithSelector'
import { ThemeManager } from '../config/ThemeManager'
import { DEFAULT_THEME_COLOR } from '../config/ThemeConfig'
import { SettingItemWithInfo } from '../components/setting/SettingItemWithInfo'
import { SettingItemWithSwitch } from '../components/setting/SettingItemWithSwitch'
import { SettingsGroupCard } from '../components/setting/SettingsGroupCard'
import { EditProfileDialog } from '../components/dialog/EditProfileDialog'
import { UserInfoSection, UserInfo } from '../components/user/UserInfoSection'
import { AccountViewModel, AccountDataStatistics } from '../viewmodel/AccountViewModel'
import { AccountUtils } from '../common/utils/AccountUtils'
import { AppInfo } from '../config/UserConfig'
import { RefreshManager } from '../common/managers/RefreshManager'
import { Logger } from '../common/utils/Logger'
import { ColorUtils } from '../common/ColorUtils'

// 主题配色预设（主题配色功能：主色 → 名称资源 key）
interface ThemeColorPreset {
  color: string
  nameKey: string
}

const THEME_COLOR_PRESETS: ThemeColorPreset[] = [
  { color: '#007DFF', nameKey: 'theme_color_default' },
  { color: '#07C160', nameKey: 'theme_color_green' },
  { color: '#8E44AD', nameKey: 'theme_color_purple' },
  { color: '#FF6B6B', nameKey: 'theme_color_red' },
  { color: '#FF8C00', nameKey: 'theme_color_orange' },
  { color: '#FF4D88', nameKey: 'theme_color_pink' },
  { color: '#00B8A9', nameKey: 'theme_color_teal' },
  { color: '#4A4DE0', nameKey: 'theme_color_indigo' }
]

@ComponentV2
export struct AccountPage {
  // 主题颜色配置（响应式）
  @Local themeState: ThemeStateV2 = ThemeStateV2.getInstance()
  private get themeColors(): ThemeColors { return this.themeState.colors }
  @Consumer() appPathStack: NavPathStack = new NavPathStack()
  
  // 用户信息状态
  @Local userInfo: UserInfo = {
    userName: '',
    userBirthday: '1990-01-15',
    userGender: '',
    userAvatar: '',
    hasCustomAvatar: false,
    userSignature: ''
  }
  
  // 设置项状态
  @Local currentTheme: string = ''
  @Local currentFontSize: string = 'medium'  // 字体大小（更新计划一期）
  @Local privacyMode: boolean = false  // 隐私模式（更新计划三期）
  @Local themeColor: string = DEFAULT_THEME_COLOR  // 主题主色（主题配色功能）
  @Local themeColorName: string = ''  // 主题主色名称（@State 缓存，选色实时更新）
  @Local showThemeColorPicker: boolean = false  // 主题配色色板展开
  
  // 数据统计
  @Local statisticsInfo: AccountDataStatistics = {
    usageDays: 0,
    dataVersion: 'v0.0.1',  // 初始值，会在loadAppInfo时更新为实际版本
    lastActiveTime: '',
    storageSize: ''
  }
  
  // 应用信息
  @Local appInfo: AppInfo = {
    appName: '',
    appVersion: '0.0.1',
    buildNumber: '20260521',
    developer: 'rainforcetime',
    website: 'https://github.com/rainforcetime/RecordLife',
    description: ''
  }
  
  // 业务逻辑
  private viewModel: AccountViewModel = new AccountViewModel()
  private context: common.UIAbilityContext | null = null
  private promptAction: PromptAction = this.getUIContext().getPromptAction()
  private themeManager: ThemeManager | null = null  // 主题管理器（主题配色）
  
  // 标记是否首次显示（避免 aboutToAppear 和 onPageShow 双重加载）
  private isFirstShow: boolean = true
  
  // 标记后台是否已通过 RefreshManager 刷新过数据
  private hasBackgroundRefresh: boolean = false
  
  // 编辑资料弹窗 ID（openCustomDialog）
  @Local editProfileDialogId: number = -1
  
  // 页面初始化
  async aboutToAppear() {
    try {
      // 获取应用上下文
      this.context = this.getUIContext().getHostContext() as common.UIAbilityContext
      
      // 初始化业务逻辑
      await this.viewModel.initialize(this.context)
      
      // 初始化主题管理器（主题配色）
      this.themeManager = await ThemeManager.getInstance(this.context)
      this.themeColor = this.themeManager ? this.themeManager.getThemeColor() : DEFAULT_THEME_COLOR
      this.themeColorName = this.resolveThemeColorName(this.themeColor)
      
      // 加载用户资料
      await this.loadUserProfile()
      
      // 加载主题设置
      await this.loadThemeSettings()
      
      // 加载字体大小设置（更新计划一期：内部值 → 显示文本）
      const rm = this.getUIContext().getHostContext()?.resourceManager ?? null
      this.currentFontSize = AccountUtils.fontSizeToDisplay(this.viewModel.getFontSize(), rm)
      
      // 加载隐私模式（更新计划三期）
      this.privacyMode = this.viewModel.getPrivacyMode()
      
      // 加载应用信息
      await this.loadAppInfo()
      
      // 加载保存的头像
      await this.loadSavedAvatar()
      
      // 加载数据统计信息
      await this.loadDataStatistics()
      
      // 注册全局刷新回调
      RefreshManager.getInstance().register('AccountPage', () => {
        Logger.info('[AccountPage] 收到全局刷新通知')
        this.hasBackgroundRefresh = true
        this.loadDataStatistics()
      })
    } catch (error) {
      Logger.error('AccountPage 初始化失败: ' + JSON.stringify(error))
    }
  }
  
  // 页面销毁时注销回调
  aboutToDisappear() {
    Logger.info('[AccountPage] aboutToDisappear')
    // 注销刷新回调
    RefreshManager.getInstance().unregister('AccountPage')
  }
  
  // 页面显示时刷新数据（跳过首次，避免与 aboutToAppear 重复加载；
  // 跳过已在后台通过 RefreshManager 刷新过的情况）
  onPageShow() {
    if (this.isFirstShow) {
      this.isFirstShow = false
      Logger.info('[AccountPage] onPageShow 跳过首次加载（已在 aboutToAppear 中完成）')
      return
    }
    if (this.hasBackgroundRefresh) {
      this.hasBackgroundRefresh = false
      Logger.info('[AccountPage] onPageShow 跳过加载（已在后台通过 RefreshManager 刷新）')
      return
    }
    Logger.info('[AccountPage] onPageShow 刷新统计数据')
    this.loadDataStatistics()
  }
  
  // 加载用户资料
  private async loadUserProfile() {
    const profile = await this.viewModel.loadUserProfile()
    // 必须替换整个对象才能触发子组件 @Prop 更新
    this.userInfo = {
      userName: profile.name,
      userBirthday: profile.birthday,
      userGender: profile.gender,
      userAvatar: this.userInfo.userAvatar,
      hasCustomAvatar: this.userInfo.hasCustomAvatar,
      userSignature: profile.signature
    }
  }
  
  // 加载主题设置
  private async loadThemeSettings() {
    const themeSettings = await this.viewModel.loadThemeSettings()
    this.currentTheme = themeSettings.currentTheme
  }
  
  // 加载应用信息
  private async loadAppInfo() {
    this.appInfo = await this.viewModel.loadAppInfo()
    this.statisticsInfo.dataVersion = `v${this.appInfo.appVersion}`
  }

  // 加载数据统计信息
  private async loadDataStatistics() {
    Logger.info('[AccountPage] 开始加载数据统计')
    const statistics = await this.viewModel.loadDataStatistics()
    Logger.info('[AccountPage] 获取到统计数据: ' + JSON.stringify(statistics))
    
    // 必须重新赋值整个对象才能触发UI更新
    this.statisticsInfo = {
      usageDays: statistics.usageDays,
      dataVersion: statistics.dataVersion,
      lastActiveTime: statistics.lastActiveTime,
      storageSize: statistics.storageSize
    }
    
    Logger.info('[AccountPage] statisticsInfo已更新: ' + JSON.stringify(this.statisticsInfo))
  }
  
  // 加载保存的头像
  private async loadSavedAvatar() {
    const avatarInfo = await this.viewModel.loadSavedAvatar()
    // 必须替换整个对象才能触发子组件 @Prop 更新
    this.userInfo = {
      userName: this.userInfo.userName,
      userBirthday: this.userInfo.userBirthday,
      userGender: this.userInfo.userGender,
      userAvatar: avatarInfo.avatar,
      hasCustomAvatar: avatarInfo.hasCustomAvatar,
      userSignature: this.userInfo.userSignature
    }
  }
  
  // 主题选项（国际化：读资源）
  private getThemeOptions(): string[] {
    const rm = this.getUIContext().getHostContext()?.resourceManager
    if (!rm) {
      return []
    }
    return [ResourceUtils.getString(rm, 'follow_system'), ResourceUtils.getString(rm, 'light_mode'), ResourceUtils.getString(rm, 'dark_mode')]
  }

  // 主题切换处理
  private async onThemeChange(value: string) {
    this.currentTheme = value
    const success = await this.viewModel.onThemeChange(value)
    
    if (success) {
      AccountUtils.showToastSafely(this.promptAction, $r('app.string.theme_settings_saved'))
    } else {
      AccountUtils.showToastSafely(this.promptAction, $r('app.string.theme_settings_save_failed'))
    }
  }

  // 字体大小选项（国际化：读资源）
  private getFontSizeOptions(): string[] {
    const rm = this.getUIContext().getHostContext()?.resourceManager
    if (!rm) {
      return []
    }
    return [ResourceUtils.getString(rm, 'font_size_small'), ResourceUtils.getString(rm, 'font_size_medium'), ResourceUtils.getString(rm, 'font_size_large')]
  }

  // 字体大小切换处理（选择器回传的是显示文本，需转内部值后保存）
  private async onFontSizeChange(value: string) {
    this.currentFontSize = value
    // 显示文本 → 内部值（'small' | 'medium' | 'large'）
    const fontSize = AccountUtils.displayToFontSize(value, this.getUIContext().getHostContext()?.resourceManager ?? null)
    const success = await this.viewModel.setFontSize(fontSize)
    if (success) {
      AccountUtils.showToastSafely(this.promptAction, $r('app.string.font_size_saved'))
      // 通知其他页面刷新（时间线字体缩放）
      RefreshManager.getInstance().refresh()
    } else {
      AccountUtils.showToastSafely(this.promptAction, $r('app.string.font_size_save_failed'))
    }
  }

  // 隐私模式切换处理（更新计划三期）
  private async onPrivacyModeChange(enabled: boolean) {
    this.privacyMode = enabled
    const success = await this.viewModel.setPrivacyMode(enabled)
    if (success) {
      AccountUtils.showToastSafely(this.promptAction, $r('app.string.privacy_mode_saved'))
      // 通知其他页面刷新（首页隐私遮罩）
      RefreshManager.getInstance().refresh()
    } else {
      AccountUtils.showToastSafely(this.promptAction, $r('app.string.operation_failed'))
    }
  }

  // 主题配色选择（保存 + 全局广播，主题配色功能）
  private async onThemeColorSelect(color: string) {
    if (this.themeColor === color) {
      // 重复选择收起色板
      this.showThemeColorPicker = false
      return
    }
    this.themeColor = color
    this.themeColorName = this.resolveThemeColorName(color)  // 同步刷新名称（@State 驱动实时更新）
    if (this.themeManager) {
      await this.themeManager.updateThemeColor(color)
      AccountUtils.showToastSafely(this.promptAction, $r('app.string.theme_settings_saved'))
    }
    this.showThemeColorPicker = false
  }

  // 获取主色对应的名称资源 key（默认蓝）
  private getThemeColorNameKey(color: string): string {
    for (const item of THEME_COLOR_PRESETS) {
      if (item.color === color) {
        return item.nameKey
      }
    }
    return 'theme_color_default'
  }

  // 获取主色名称文本（运行时解析资源；渲染期不依赖 getUIContext）
  private resolveThemeColorName(color: string): string {
    if (!this.context) {
      return ''
    }
    return ResourceUtils.getString(this.context.resourceManager, this.getThemeColorNameKey(color))
  }

  // 将十六进制颜色转换为 rgba 格式
  private hexToRgba(hex: string, alpha: number): string {
    const r = parseInt(hex.slice(1, 3), 16)
    const g = parseInt(hex.slice(3, 5), 16)
    const b = parseInt(hex.slice(5, 7), 16)
    return `rgba(${r}, ${g}, ${b}, ${alpha})`
  }

  // 编辑资料处理
  private onEditProfile() {
    Logger.info('编辑资料')
    this.getUIContext().getPromptAction().openCustomDialog({
      builder: () => {
        this.EditProfileDialogBuilder()
      },
      autoCancel: true,
      alignment: DialogAlignment.Center,
      width: '90%'
    }).then((id: number) => {
      this.editProfileDialogId = id
    }).catch((error: BusinessError) => {
      Logger.error('[AccountPage] 打开编辑资料弹窗失败: ' + JSON.stringify(error))
    })
  }

  private closeEditProfileDialog() {
    try {
      if (this.editProfileDialogId >= 0) {
        this.getUIContext().getPromptAction().closeCustomDialog(this.editProfileDialogId)
      }
    } catch (error) {
      Logger.error('[AccountPage] 关闭编辑资料弹窗失败: ' + JSON.stringify(error))
    } finally {
      this.editProfileDialogId = -1
    }
  }

  @Builder
  EditProfileDialogBuilder() {
    EditProfileDialog({
      userName: this.userInfo.userName,
      userBirthday: this.userInfo.userBirthday,
      userGender: this.userInfo.userGender,
      userSignature: this.userInfo.userSignature,
      themeColors: this.themeColors,
      onSave: (name: string, birthday: string, gender: string, signature: string) => {
        this.onSaveProfile(name, birthday, gender, signature)
      },
      onClose: () => {
        this.closeEditProfileDialog()
      }
    })
  }
  
  // 保存用户资料
  private async onSaveProfile(name: string, birthday: string, gender: string, signature: string) {
    const avatarPath = this.userInfo.hasCustomAvatar ? this.userInfo.userAvatar : ''
    const success = await this.viewModel.saveProfile(name, birthday, gender, avatarPath, signature)
    
    if (success) {
      // 必须替换整个对象才能触发子组件 @Prop 更新
      this.userInfo = {
        userName: name,
        userBirthday: birthday,
        userGender: gender,
        userAvatar: this.userInfo.userAvatar,
        hasCustomAvatar: this.userInfo.hasCustomAvatar,
        userSignature: signature
      }
      
      Logger.info('用户资料保存成功')
      AccountUtils.showToastSafely(this.promptAction, $r('app.string.save_success'))
      
      // 通知其他页面刷新（如 HomePage 的出生日期显示）
      RefreshManager.getInstance().refresh()
    } else {
      Logger.error('用户资料保存失败')
      AccountUtils.showToastSafely(this.promptAction, $r('app.string.save_failed'))
    }
  }
  
  // 头像更换处理
  private async onChangeAvatar() {
    const avatarUri = await this.viewModel.onChangeAvatar()
    if (avatarUri) {
      // 必须替换整个对象才能触发子组件 @Prop 更新
      this.userInfo = {
        userName: this.userInfo.userName,
        userBirthday: this.userInfo.userBirthday,
        userGender: this.userInfo.userGender,
        userAvatar: avatarUri,
        hasCustomAvatar: true,
        userSignature: this.userInfo.userSignature
      }
      // 更新存储空间显示
      await this.loadDataStatistics()
    }
  }
  
  // 关于应用处理（完整页面）
  private onAboutApp() {
    Logger.info('关于应用')
    try {
      this.appPathStack.pushPathByName('AboutPage', null)
    } catch (error) {
      Logger.error('打开关于页失败: ' + JSON.stringify(error))
    }
  }
  
  // 个性化管理处理（页面化替代弹窗，个性化管理 UI 优化）
  private onPersonalizationClick() {
    Logger.info('个性化管理')
    try {
      this.appPathStack.pushPathByName('TagManagementPage', null)
    } catch (error) {
      Logger.error('页面跳转失败: ' + JSON.stringify(error))
    }
  }

  // 更多设置处理
  private onMoreSettings() {
    Logger.info('更多设置')
    try {
      this.appPathStack.pushPathByName('MorePage', null)
    } catch (error) {
      Logger.error('页面跳转失败: ' + JSON.stringify(error))
    }
  }
  
  // 数据看板处理（更新计划五期）
  private onDashboardClick() {
    Logger.info('数据看板')
    try {
      this.appPathStack.pushPathByName('DashboardPage', null)
    } catch (error) {
      Logger.error('页面跳转失败: ' + JSON.stringify(error))
    }
  }
  
  // 存储空间点击处理
  private onStorageClick() {
    Logger.info('存储空间')
    try {
      this.appPathStack.pushPathByName('StorageImagePage', null)
    } catch (error) {
      Logger.error('页面跳转失败: ' + JSON.stringify(error))
    }
  }
  
  build() {
    Scroll() {
      Column() {
        // 用户信息区域
        UserInfoSection({
          themeColors: this.themeColors,
          userInfo: this.userInfo,
          usageDays: this.statisticsInfo.usageDays,
          onEditProfile: () => {
            this.onEditProfile()
          },
          onChangeAvatar: () => {
            this.onChangeAvatar()
          }
        })
          .margin({ top: 24 })

        // 设置项列表
        this.SettingsSection()

        // 版本信息 footer（我的页 UI 重构：页面底部版本号）
        Text($r('app.string.version_value', this.appInfo.appVersion))
          .fontSize(12)
          .fontColor(this.themeColors.textTertiary)
          .margin({ top: 16, bottom: 24 })
      }
      .width('100%')
      .alignItems(HorizontalAlign.Center)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.themeColors.background)
    .scrollBar(BarState.Off)
    .edgeEffect(EdgeEffect.Spring)
    .align(Alignment.Top)
  }
  
  // 设置项列表组件
  @Builder
  SettingsSection() {
    Column() {
      // 区域标题（与 90% 卡片左缘对齐，我的页 UI 重构）
      Row() {
        SymbolGlyph($r('sys.symbol.gearshape_fill'))
          .fontSize(18)
          .fontColor([this.themeColors.primary])
          .margin({ right: 8 })

        Text($r('app.string.settings'))
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.themeColors.textPrimary)
      }
      .width('90%')
      .alignSelf(ItemAlign.Center)
      .padding({ left: 12, bottom: 12 })

      // ===== 通用组（我的页 UI 重构：外观 → 通用，含隐私） =====
      this.GroupTitle($r('app.string.settings_group_general'))
      SettingsGroupCard({ themeColors: this.themeColors }) {
        // 深色模式（选择器；🌙 月亮图标更贴切）
        SettingItemWithSelector({
          label: $r('app.string.dark_mode'),
          currentValue: this.currentTheme,
          options: this.getThemeOptions(),
          icon: '🌙',
          iconBg: ColorUtils.iconBackground('#E3E8F7', this.themeColors.isDark),
          themeColors: this.themeColors,
          onSelect: (value: string) => {
            this.onThemeChange(value)
          }
        })

        Divider()
          .color(this.themeColors.divider)
          .margin({ left: 15 })
          .height(0.5)

        // 字体大小设置（选择器，更新计划一期）
        SettingItemWithSelector({
          label: $r('app.string.font_size_settings'),
          currentValue: this.currentFontSize,
          options: this.getFontSizeOptions(),
          icon: '🔠',
          iconBg: ColorUtils.iconBackground('#E3F2FD', this.themeColors.isDark),
          themeColors: this.themeColors,
          onSelect: (value: string) => {
            this.onFontSizeChange(value)
          }
        })
      }

      // ===== 数据组 =====
      this.GroupTitle($r('app.string.settings_group_data'))
      SettingsGroupCard({ themeColors: this.themeColors }) {
        // 数据看板（更新计划五期）
        SettingItem({
          label: $r('app.string.dashboard_title'),
          summary: $r('app.string.dashboard_summary'),
          icon: '📊',
          iconBg: ColorUtils.iconBackground('#E3F2FD', this.themeColors.isDark),
          themeColors: this.themeColors
        })
        .onClick(() => {
          this.onDashboardClick()
        })

        Divider()
          .color(this.themeColors.divider)
          .margin({ left: 15 })
          .height(0.5)

        // 存储空间（信息展示）
        SettingItemWithInfo({
          label: $r('app.string.storage_space'),
          info: this.statisticsInfo.storageSize,
          icon: '💾',
          iconBg: ColorUtils.iconBackground('#E8F5E9', this.themeColors.isDark),
          themeColors: this.themeColors
        })
        .onClick(() => {
          this.onStorageClick()
        })

        Divider()
          .color(this.themeColors.divider)
          .margin({ left: 15 })
          .height(0.5)
      }

      // ===== 个性化组 =====
      this.GroupTitle($r('app.string.settings_group_personal'))
      SettingsGroupCard({ themeColors: this.themeColors }) {
        // 主题配色（内联实现：SettingItem 的 summary 为普通参数不随 @State 刷新，改由本页状态直接驱动）
        Row() {
          SettingIcon({ icon: '🎨', iconBg: ColorUtils.iconBackground('#F3E5F5', this.themeColors.isDark), isDark: this.themeColors.isDark })

          Column() {
            Text($r('app.string.theme_color'))
              .fontSize(16)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.themeColors.textPrimary)
            if (this.themeColorName) {
              Text(this.themeColorName)
                .fontSize(12)
                .fontColor(this.themeColors.textSecondary)
                .margin({ top: 3 })
            }
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)

          // 当前主色色块
          Column()
            .width(16)
            .height(16)
            .borderRadius(8)
            .backgroundColor(this.themeColor)
            .margin({ right: 8 })

          SymbolGlyph($r('sys.symbol.chevron_right'))
            .fontSize(20)
            .fontColor([this.themeColors.iconColor])
        }
        .padding({ top: 16, bottom: 16, left: 16, right: 16 })
        .width('100%')
        .onClick(() => {
          this.showThemeColorPicker = !this.showThemeColorPicker
        })

        // 主题配色色板（展开选择）
        if (this.showThemeColorPicker) {
          Divider()
            .color(this.themeColors.divider)
            .margin({ left: 15, top: 4 })
            .height(0.5)

          Flex({ wrap: FlexWrap.Wrap, alignContent: FlexAlign.Start }) {
            ForEach(THEME_COLOR_PRESETS, (item: ThemeColorPreset) => {
              Column() {
                Column()
                  .width(28)
                  .height(28)
                  .borderRadius(14)
                  .backgroundColor(item.color)
                  .border({ width: this.themeColor === item.color ? 2 : 0, color: this.themeColors.textPrimary })
              }
              .width(36)
              .height(36)
              .borderRadius(18)
              .backgroundColor(this.themeColor === item.color ? item.color : this.hexToRgba(item.color, 0.15))
              .justifyContent(FlexAlign.Center)
              .alignItems(HorizontalAlign.Center)
              .margin({ right: 8, top: 10 })
              .onClick(() => {
                this.onThemeColorSelect(item.color)
              })
            }, (item: ThemeColorPreset) => item.color)
          }
          .width('100%')
          .padding({ bottom: 6 })
        }

        Divider()
          .color(this.themeColors.divider)
          .margin({ left: 15 })
          .height(0.5)

        // 个性化管理（标签/心情/模板）
        SettingItem({
          label: $r('app.string.personalization_management'),
          summary: $r('app.string.personalization_summary'),
          icon: '🧩',
          iconBg: ColorUtils.iconBackground('#FCE4EC', this.themeColors.isDark),
          themeColors: this.themeColors
        })
        .onClick(() => {
          this.onPersonalizationClick()
        })
      }

      // ===== 关于组（更多 → 关于） =====
      this.GroupTitle($r('app.string.settings_group_about'))
      SettingsGroupCard({ themeColors: this.themeColors }) {
        // 更多设置
        SettingItem({
          label: $r('app.string.more'),
          summary: $r('app.string.import_export_config'),
          icon: '⚙️',
          iconBg: ColorUtils.iconBackground('#F5F5F5', this.themeColors.isDark),
          themeColors: this.themeColors
        })
        .onClick(() => {
          this.onMoreSettings()
        })

        Divider()
          .color(this.themeColors.divider)
          .margin({ left: 15 })
          .height(0.5)

        // 隐私模式（开关；移入关于组）
        SettingItemWithSwitch({
          label: $r('app.string.privacy_mode'),
          summary: $r('app.string.privacy_mode_summary'),
          icon: '🔒',
          iconBg: ColorUtils.iconBackground('#FFF3E0', this.themeColors.isDark),
          themeColors: this.themeColors,
          isOn: this.privacyMode,
          onChange: (isOn: boolean) => {
            this.onPrivacyModeChange(isOn)
          }
        })

        Divider()
          .color(this.themeColors.divider)
          .margin({ left: 15 })
          .height(0.5)

        // 关于应用（信息展示）
        SettingItemWithInfo({
          label: $r('app.string.about_app'),
          info: $r('app.string.version_value', this.appInfo.appVersion),
          icon: 'ℹ️',
          iconBg: ColorUtils.iconBackground('#E0F7FA', this.themeColors.isDark),
          themeColors: this.themeColors
        })
        .onClick(() => {
          this.onAboutApp()
        })
      }
    }
    .width('100%')
  }
  
  // 设置分组标题（与 90% 卡片左缘对齐）
  @Builder
  GroupTitle(title: ResourceStr) {
    Text(title)
      .fontSize(13)
      .fontColor(this.themeColors.textSecondary)
      .width('90%')
      .alignSelf(ItemAlign.Center)
      .padding({ left: 12, top: 10, bottom: 4 })
  }
}
