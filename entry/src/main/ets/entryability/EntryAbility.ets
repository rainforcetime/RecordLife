import { AbilityConstant, ConfigurationConstant, UIAbility, Want, Configuration } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { window } from '@kit.ArkUI';
import { ConfigManager } from '../config/ConfigManager';
import { ThemeManager } from '../config/ThemeManager';
import { ThemeColors } from '../config/ThemeConfig';
import { GuideRepository } from '../repository/GuideRepository';
import { UiStateV2 } from '../config/GlobalStateV2';
import { FontScaleUtils } from '../common/utils/FontScaleUtils';

const DOMAIN = 0x0000;

export default class EntryAbility extends UIAbility {
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    // 桌面卡片快速记录：卡片点击跳转携带 message=addRecord
    this.handleCardQuickRecord(want);

    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onCreate');
    
    try {
      // 初始化主题设置
      this.initTheme();
    } catch (err) {
      hilog.error(DOMAIN, 'testTag', 'Failed to set colorMode. Cause: %{public}s', JSON.stringify(err));
    }
  }

  // 热启动：应用已存在时从卡片再次进入
  onNewWant(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    this.handleCardQuickRecord(want);
  }

  // 识别桌面卡片「快速记录」跳转，写入全局标记供 MainPage/NowPage 消费
  private handleCardQuickRecord(want: Want): void {
    try {
      const msg = want.parameters?.['message'] as string | undefined;
      if (msg === 'addRecord') {
        AppStorage.setOrCreate('cardQuickRecord', true);
        UiStateV2.getInstance().cardQuickRecord = true;
        hilog.info(DOMAIN, 'testTag', 'Card quick record triggered');
      }
    } catch (err) {
      hilog.error(DOMAIN, 'testTag', 'handleCardQuickRecord failed. Cause: %{public}s', JSON.stringify(err));
    }
  }

  // 初始化主题设置
  private async initTheme(): Promise<void> {
    try {
      // 初始化主题管理器（显式注入 context，A5 入口注入）
      const themeManager = await ThemeManager.getInstance(this.context);
      
      // 从ConfigManager获取主题设置（显式注入 context）
      const configManager = await ConfigManager.getInstance(this.context);
      const theme = configManager.getTheme();
      
      // 根据保存的主题设置应用颜色模式
      const colorMode = this.themeToColorMode(theme);
      this.context.getApplicationContext().setColorMode(colorMode);
      
      hilog.info(DOMAIN, 'testTag', 'Theme initialized: %{public}s', theme);
    } catch (err) {
      hilog.error(DOMAIN, 'testTag', 'Failed to init theme. Cause: %{public}s', JSON.stringify(err));
      // 失败时使用默认跟随系统模式
      try {
        this.context.getApplicationContext().setColorMode(ConfigurationConstant.ColorMode.COLOR_MODE_NOT_SET);
      } catch (e) {
        hilog.error(DOMAIN, 'testTag', 'Failed to set default color mode. Cause: %{public}s', JSON.stringify(e));
      }
    }
  }

  // 主题字符串转换为 ColorMode
  private themeToColorMode(theme: string): ConfigurationConstant.ColorMode {
    switch (theme) {
      case 'light':
        return ConfigurationConstant.ColorMode.COLOR_MODE_LIGHT;
      case 'dark':
        return ConfigurationConstant.ColorMode.COLOR_MODE_DARK;
      case 'auto':
      default:
        return ConfigurationConstant.ColorMode.COLOR_MODE_NOT_SET;
    }
  }

  // 监听系统配置变化（包括深浅色模式）
  async onConfigurationUpdate(newConfig: Configuration): Promise<void> {
    hilog.info(DOMAIN, 'testTag', 'Configuration updated: %{public}s', JSON.stringify(newConfig));
    
    // 如果当前是跟随系统模式，更新 AppStorage 中的主题状态
    const currentTheme = AppStorage.get('appTheme') as string;
    if (currentTheme === 'auto') {
      // 通知主题管理器系统主题已变化（显式注入 context，A5）
      const themeManager = await ThemeManager.getInstance(this.context);
      themeManager.onSystemColorModeChange(newConfig.colorMode);
    }
  }

  onDestroy(): void {
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onDestroy');
  }

  async onWindowStageCreate(windowStage: window.WindowStage): Promise<void> {
    // Main window is created, set main page for this ability
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onWindowStageCreate');

    // 首次安装显示引导页（更新计划四期）
    let page = 'pages/Index';
    try {
      const hasSeenGuide = await GuideRepository.hasSeenGuide(this.context);
      hilog.info(DOMAIN, 'testTag', 'Guide flag check: %{public}s -> page %{public}s', hasSeenGuide ? 'seen' : 'not-seen', hasSeenGuide ? 'Index' : 'GuidePage');
      if (!hasSeenGuide) {
        page = 'pages/GuidePage';
      }
    } catch (err) {
      hilog.error(DOMAIN, 'testTag', 'Failed to check guide flag. Cause: %{public}s', JSON.stringify(err));
    }

    // 应用内字体缩放：在加载页面前设置，避免首屏字号跳变
    try {
      const configManager = await ConfigManager.getInstance(this.context);
      FontScaleUtils.apply(this.context, configManager.getFontScale(configManager.getFontSize()));
    } catch (err) {
      hilog.error(DOMAIN, 'testTag', 'Failed to apply font scale. Cause: %{public}s', JSON.stringify(err));
    }

    windowStage.loadContent(page, (err) => {
      if (err.code) {
        hilog.error(DOMAIN, 'testTag', 'Failed to load the content. Cause: %{public}s', JSON.stringify(err));
        return;
      }
      hilog.info(DOMAIN, 'testTag', 'Succeeded in loading the content.');
      
      // 设置窗口系统栏颜色，与页面背景色保持一致
      this.setWindowSystemBarColor(windowStage);
    });
  }
  
  // 设置窗口系统栏颜色（状态栏和导航栏）
  private async setWindowSystemBarColor(windowStage: window.WindowStage): Promise<void> {
    try {
      // 获取主窗口
      const mainWindow = await windowStage.getMainWindow();
      
      // 从 AppStorage 获取当前主题颜色
      const themeColors = AppStorage.get('themeColors') as ThemeColors | undefined;
      
      // 根据主题设置系统栏颜色
      const backgroundColor = themeColors?.background || '#F5F5F5'; // 默认浅色模式背景
      const textColor = themeColors?.textPrimary || '#000000'; // 默认浅色模式文字
      
      // 设置状态栏和导航栏属性
      await mainWindow.setWindowSystemBarProperties({
        statusBarColor: backgroundColor,
        statusBarContentColor: textColor === '#FFFFFF' ? 'light' : 'dark',
        navigationBarColor: backgroundColor,
        navigationBarContentColor: textColor === '#FFFFFF' ? 'light' : 'dark'
      });
      
      hilog.info(DOMAIN, 'testTag', 'Succeeded in setting system bar properties.');
    } catch (err) {
      hilog.error(DOMAIN, 'testTag', 'Failed to set system bar color. Cause: %{public}s', JSON.stringify(err));
    }
  }

  onWindowStageDestroy(): void {
    // Main window is destroyed, release UI related resources
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onWindowStageDestroy');
  }

  onForeground(): void {
    // Ability has brought to foreground
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onForeground');
  }

  onBackground(): void {
    // Ability has back to background
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onBackground');
  }
}