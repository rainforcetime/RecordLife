// MorePage 配置处理类：处理配置相关的业务逻辑
import { common, Want } from '@kit.AbilityKit'
import { ResourceUtils } from '../utils/ResourceUtils'
import { picker } from '@kit.CoreFileKit'
import { fileIo } from '@kit.CoreFileKit'
import { util } from '@kit.ArkTS'
import { PromptAction, UIContext } from '@kit.ArkUI'
import { ConfigManager } from '../../config/ConfigManager'
import { ConfigTransferService } from '../../service/ConfigTransferService'
import { RefreshManager } from '../managers/RefreshManager'
import { NowViewModel } from '../../viewmodel/NowViewModel'
import { RecordRepository } from '../../repository/RecordRepository'
import { GuideRepository } from '../../repository/GuideRepository'
import { Logger } from '../../common/utils/Logger'

export class MorePageConfigHandler {
  /**
   * 重启应用
   * 使用 ApplicationContext.restartApp 方法重启应用
   */
  private static restartApp(context: common.UIAbilityContext): void {
    try {
      const applicationContext = context.getApplicationContext()
      const want: Want = {
        bundleName: 'com.mumudlin.recordlife',
        abilityName: 'EntryAbility'
      }
      Logger.info('[MorePageConfigHandler] 准备重启应用')
      applicationContext.restartApp(want)
      Logger.info('[MorePageConfigHandler] 重启应用已触发')
    } catch (error) {
      Logger.error('[MorePageConfigHandler] 重启应用失败: ' + JSON.stringify(error))
    }
  }
  
  /**
   * 导出配置
   */
  static async exportConfig(
    context: common.UIAbilityContext,
    configManager: ConfigManager,
    promptAction: PromptAction
  ): Promise<void> {
    Logger.info('[MorePageConfigHandler] 开始导出配置')
    
    try {
      // 获取配置内容
      const configStr = await ConfigTransferService.exportConfig(configManager)
      Logger.info('[MorePageConfigHandler] 配置内容长度: ' + configStr.length)
      
      // 生成文件名（带时间戳）
      const timestamp = new Date().toISOString().replace(/[:.]/g, '-').substring(0, 19)
      const fileName = `RecordLife_config_${timestamp}.json`
      
      // 使用DocumentViewPicker保存文件
      const documentSaveOptions: picker.DocumentSaveOptions = new picker.DocumentSaveOptions()
      documentSaveOptions.newFileNames = [fileName]
      const documentPicker: picker.DocumentViewPicker = new picker.DocumentViewPicker()
      
      const uriResult: Array<string> = await documentPicker.save(documentSaveOptions)
      Logger.info('[MorePageConfigHandler] 文件选择结果: ' + JSON.stringify(uriResult))
      
      if (uriResult && uriResult.length > 0) {
        const saveUri: string = uriResult[0]
        
        // 打开文件并写入配置内容
        const file = await fileIo.open(saveUri, fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.CREATE)
        try {
          await fileIo.write(file.fd, configStr)
        } finally {
          await fileIo.close(file)
        }
        
        Logger.info('[MorePageConfigHandler] 配置导出成功: ' + saveUri)
        promptAction.showToast({ message: $r('app.string.config_export_success') })
      } else {
        Logger.info('[MorePageConfigHandler] 用户取消导出')
      }
    } catch (error) {
      Logger.error('[MorePageConfigHandler] 导出配置失败: ' + JSON.stringify(error))
      try {
        promptAction.showToast({ message: ResourceUtils.getString(context.resourceManager, 'export_failed_prefix') + (error as Error).message })
      } catch (toastError) {
        Logger.error('[MorePageConfigHandler] showToast 失败: ' + JSON.stringify(toastError))
      }
    }
  }
  
  /**
   * 导入配置
   */
  static async importConfig(
    context: common.UIAbilityContext,
    configManager: ConfigManager,
    promptAction: PromptAction
  ): Promise<void> {
    Logger.info('[MorePageConfigHandler] 开始导入配置')
    
    try {
      // 使用DocumentViewPicker选择配置文件
      const documentSelectOptions: picker.DocumentSelectOptions = new picker.DocumentSelectOptions()
      documentSelectOptions.maxSelectNumber = 1
      const documentPicker: picker.DocumentViewPicker = new picker.DocumentViewPicker()
      
      const uriResult: Array<string> = await documentPicker.select(documentSelectOptions)
      Logger.info('[MorePageConfigHandler] 文件选择结果: ' + JSON.stringify(uriResult))
      
      if (uriResult && uriResult.length > 0) {
        const selectUri: string = uriResult[0]
        
        // 打开文件并读取配置内容
        const file = await fileIo.open(selectUri, fileIo.OpenMode.READ_ONLY)
        let buffer: ArrayBuffer = new ArrayBuffer(0)
        try {
          const stat = await fileIo.stat(file.fd)
          buffer = new ArrayBuffer(stat.size)
          await fileIo.read(file.fd, buffer)
        } finally {
          await fileIo.close(file)
        }
        
        // 将ArrayBuffer转换为字符串
        const decoder: util.TextDecoder = util.TextDecoder.create('utf-8')
        const configStr = decoder.decodeToString(new Uint8Array(buffer))
        Logger.info('[MorePageConfigHandler] 配置内容长度: ' + configStr.length)
        
        // 导入配置
        const success = await ConfigTransferService.importConfig(configManager, configStr)
        
        if (success) {
          Logger.info('[MorePageConfigHandler] 配置导入成功')
          promptAction.showToast({ message: $r('app.string.config_import_success') })
          
          // 延迟1秒后重启应用，让用户看到提示
          setTimeout(() => {
            MorePageConfigHandler.restartApp(context)
          }, 1000)
        } else {
          Logger.error('[MorePageConfigHandler] 配置导入失败：格式无效')
          promptAction.showToast({ message: $r('app.string.config_invalid') })
        }
      } else {
        Logger.info('[MorePageConfigHandler] 用户取消导入')
      }
    } catch (error) {
      Logger.error('[MorePageConfigHandler] 导入配置失败: ' + JSON.stringify(error))
      try {
        promptAction.showToast({ message: ResourceUtils.getString(context.resourceManager, 'import_failed_prefix') + (error as Error).message })
      } catch (toastError) {
        Logger.error('[MorePageConfigHandler] showToast 失败: ' + JSON.stringify(toastError))
      }
    }
  }
  
  /**
   * 删除所有此刻记录
   */
  static async deleteAllRecords(context: common.UIAbilityContext): Promise<number> {
    try {
      // 1. 获取所有记录
      const viewModel = await NowViewModel.getInstance(context)
      const records = viewModel.getRecords()
      
      // 2. 删除沙盒目录下的所有文件和目录
      const filesDir = context.filesDir
      if (await fileIo.access(filesDir)) {
        const files = await fileIo.listFile(filesDir)
        for (const fileName of files) {
          const filePath = `${filesDir}/${fileName}`
          const stat = await fileIo.stat(filePath)
          if (stat.isDirectory()) {
            // 递归删除目录
            await MorePageConfigHandler.deleteDirectory(filePath)
          } else {
            // 删除文件
            await fileIo.unlink(filePath)
          }
        }
        Logger.info(`[MorePageConfigHandler] 删除了 filesDir 下的所有文件`)
      }
      
      // 3. 清空缓存目录
      const cacheDir = context.cacheDir
      if (await fileIo.access(cacheDir)) {
        const cacheFiles = await fileIo.listFile(cacheDir)
        for (const fileName of cacheFiles) {
          const filePath = `${cacheDir}/${fileName}`
          const stat = await fileIo.stat(filePath)
          if (stat.isDirectory()) {
            await MorePageConfigHandler.deleteDirectory(filePath)
          } else {
            await fileIo.unlink(filePath)
          }
        }
        Logger.info(`[MorePageConfigHandler] 删除了 cacheDir 下的所有文件`)
      }
      
      // 4. 清空 Preferences 中的记录数据
      await RecordRepository.clearRecords(context)
      
      // 5. 清除示例数据初始化标记（重启后重新生成示例，与首次安装一致）
      await RecordRepository.clearSampleDataFlag(context)
      
      Logger.info('[MorePageConfigHandler] 记录数据已清空')
      
      return records.length
    } catch (error) {
      Logger.error('[MorePageConfigHandler] 删除记录失败: ' + JSON.stringify(error))
      return 0
    }
  }
  
  /**
   * 递归删除目录
   */
  private static async deleteDirectory(dirPath: string): Promise<void> {
    try {
      if (!(await fileIo.access(dirPath))) {
        return
      }
      
      const files = await fileIo.listFile(dirPath)
      for (const fileName of files) {
        const filePath = `${dirPath}/${fileName}`
        const stat = await fileIo.stat(filePath)
        if (stat.isDirectory()) {
          await MorePageConfigHandler.deleteDirectory(filePath)
        } else {
          await fileIo.unlink(filePath)
        }
      }
      
      await fileIo.rmdir(dirPath)
    } catch (error) {
      Logger.error('[MorePageConfigHandler] 删除目录失败: ' + JSON.stringify(error))
    }
  }
  
  /**
   * 重置应用
   */
  static async resetApp(
    context: common.UIAbilityContext,
    configManager: ConfigManager,
    promptAction: PromptAction,
    uiContext: UIContext
  ): Promise<void> {
    uiContext.showAlertDialog({
      title: $r('app.string.reset_app'),
      message: $r('app.string.reset_confirm'),
      primaryButton: {
        value: $r('app.string.cancel'),
        action: () => {
          Logger.info('[MorePageConfigHandler] 用户取消重置')
        }
      },
      secondaryButton: {
        value: $r('app.string.confirm'),
        action: async () => {
          Logger.info('[MorePageConfigHandler] 开始重置应用')
          
          try {
            // 1. 删除此刻记录数据
            const recordsDeleted = await MorePageConfigHandler.deleteAllRecords(context)
            Logger.info(`[MorePageConfigHandler] 删除了 ${recordsDeleted} 条记录`)
            
            // 1.5 清除引导标记（重置后重新展示引导页，更新计划四期）
            await GuideRepository.clearGuideFlag(context)
            
            // 2. 重置配置
            const success = await configManager.resetToDefault()
            
            if (success) {
              Logger.info('[MorePageConfigHandler] 应用重置成功')
              promptAction.showToast({ message: $r('app.string.reset_success') })
              
              // 延迟1秒后重启应用，让用户看到提示
              setTimeout(() => {
                MorePageConfigHandler.restartApp(context)
              }, 1000)
            } else {
              Logger.error('[MorePageConfigHandler] 应用重置失败')
              promptAction.showToast({ message: $r('app.string.reset_failed') })
            }
          } catch (error) {
            Logger.error('[MorePageConfigHandler] 重置应用异常: ' + JSON.stringify(error))
            promptAction.showToast({ message: ResourceUtils.getString(context.resourceManager, 'reset_failed_prefix') + (error as Error).message })
          }
        }
      }
    })
  }
}
