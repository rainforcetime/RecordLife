// MorePage 备份处理类：处理备份相关的业务逻辑
import { common, Want } from '@kit.AbilityKit'
import { ResourceUtils } from '../utils/ResourceUtils'
import { fileIo } from '@kit.CoreFileKit'
import { zlib } from '@kit.BasicServicesKit'
import { PromptAction } from '@kit.ArkUI'
import { util } from '@kit.ArkTS'
import { RecordRepository } from '../../repository/RecordRepository'
import { BackupManager } from '../../service/BackupManager'
import { ZipTransferService } from '../../service/ZipTransferService'
import { ConfigTransferService } from '../../service/ConfigTransferService'
import { MorePageHelper } from '../utils/MorePageHelper'
import { ConfigManager } from '../../config/ConfigManager'
import { NowViewModel } from '../../viewmodel/NowViewModel'
import { LifeRecord } from '../types'
import { AppInfoManager } from '../../config/AppInfoConfig'
import { Logger } from '../../common/utils/Logger'

// 记录元数据接口
interface RecordsMetadata {
  appVersion: string
  timestamp: number
  recordCount: number
  records: LifeRecord[]
}

export class MorePageBackupHandler {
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
      Logger.info('[MorePageBackupHandler] 准备重启应用')
      applicationContext.restartApp(want)
      Logger.info('[MorePageBackupHandler] 重启应用已触发')
    } catch (error) {
      Logger.error('[MorePageBackupHandler] 重启应用失败: ' + JSON.stringify(error))
    }
  }
  
  /**
   * 导出备份
   */
  static async exportBackup(
    context: common.UIAbilityContext,
    backupManager: BackupManager,
    promptAction: PromptAction
  ): Promise<void> {
    Logger.info('[MorePageBackupHandler] 开始导出备份')
    
    try {
      // 创建备份
      const zipPath = await backupManager.createBackup()
      
      if (!zipPath) {
        promptAction.showToast({ message: $r('app.string.backup_create_failed') })
        return
      }
      
      Logger.info('[MorePageBackupHandler] 备份已创建: ' + zipPath)
      
      // 使用 DocumentViewPicker 保存文件（picker 流程已下沉至 ZipTransferService，P3）
      const saved = await ZipTransferService.saveZipToDocument(context, zipPath)
      
      if (saved) {
        // 删除临时备份文件
        await fileIo.unlink(zipPath)
        
        Logger.info('[MorePageBackupHandler] 备份导出成功')
        promptAction.showToast({ message: $r('app.string.backup_export_success') })
      } else {
        // 用户取消，删除临时备份文件
        await fileIo.unlink(zipPath)
        Logger.info('[MorePageBackupHandler] 用户取消导出')
      }
    } catch (error) {
      Logger.error('[MorePageBackupHandler] 导出备份失败: ' + JSON.stringify(error))
      try {
        promptAction.showToast({ message: ResourceUtils.getString(context.resourceManager, 'export_failed_prefix') + (error as Error).message })
      } catch (e) {
        Logger.error('[MorePageBackupHandler] showToast failed: ' + JSON.stringify(e))
      }
    }
  }
  
  /**
   * 导入备份
   */
  static async importBackup(
    context: common.UIAbilityContext,
    backupManager: BackupManager,
    promptAction: PromptAction
  ): Promise<void> {
    Logger.info('[MorePageBackupHandler] 开始导入备份')
    
    try {
      // 使用 DocumentViewPicker 选择备份文件（picker 流程已下沉至 ZipTransferService，P3）
      const tempZipPath = `${context.cacheDir}/temp_backup.zip`
      const picked = await ZipTransferService.pickZipToSandbox(context, tempZipPath)
      
      if (picked) {
        // 恢复备份
        const success = await backupManager.restoreBackup(tempZipPath)
        
        // 删除临时文件
        await fileIo.unlink(tempZipPath)
        
        if (success) {
          Logger.info('[MorePageBackupHandler] 备份导入成功')
          promptAction.showToast({ message: $r('app.string.backup_import_success') })
          
          // 延迟1秒后重启应用，让用户看到提示
          setTimeout(() => {
            MorePageBackupHandler.restartApp(context)
          }, 1000)
        } else {
          Logger.error('[MorePageBackupHandler] 备份导入失败')
          promptAction.showToast({ message: $r('app.string.backup_invalid') })
        }
      } else {
        Logger.info('[MorePageBackupHandler] 用户取消导入')
      }
    } catch (error) {
      Logger.error('[MorePageBackupHandler] 导入备份失败: ' + JSON.stringify(error))
      try {
        promptAction.showToast({ message: ResourceUtils.getString(context.resourceManager, 'import_failed_prefix') + (error as Error).message })
      } catch (e) {
        Logger.error('[MorePageBackupHandler] showToast failed: ' + JSON.stringify(e))
      }
    }
  }
  
  /**
   * 导出所有数据（用户配置 + 此刻记录 + 头像）
   */
  static async exportAll(
    context: common.UIAbilityContext,
    configManager: ConfigManager,
    promptAction: PromptAction,
    onProgress?: (percent: number, message: string) => void
  ): Promise<void> {
    Logger.info('[MorePageBackupHandler] 开始导出所有数据')
    
    try {
      // 1. 创建临时目录
      const tempDir = `${context.cacheDir}/export_all_temp`
      if (await fileIo.access(tempDir)) {
        await MorePageHelper.deleteDirectory(tempDir)
      }
      await fileIo.mkdir(tempDir)
      
      // 2. 导出用户配置
      if (onProgress) {
        onProgress(10, ResourceUtils.getString(context.resourceManager, 'export_progress_config'))
      }
      const configStr = await ConfigTransferService.exportConfig(configManager)
      const configPath = `${tempDir}/config.json`
      const configFile = await fileIo.open(configPath, fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.CREATE)
      try {
        await fileIo.write(configFile.fd, configStr)
      } finally {
        await fileIo.close(configFile)
      }
      Logger.info('[MorePageBackupHandler] 用户配置已导出')
      
      // 3. 导出此刻记录
      const viewModel = await NowViewModel.getInstance(context)
      const records = viewModel.getRecords()
      
      // 从AppInfoManager获取应用版本号
      let appVersion = '1.0.0'
      try {
        const appInfoManager = await AppInfoManager.getInstance()
        appVersion = appInfoManager.getAppVersion()
      } catch (error) {
        Logger.error('[MorePageBackupHandler] 获取应用版本失败: ' + JSON.stringify(error))
      }
      
      // 创建记录元数据
      const recordsMetadata: RecordsMetadata = {
        appVersion: appVersion,
        timestamp: Date.now(),
        recordCount: records.length,
        records: records
      }
      
      const metadataPath = `${tempDir}/records_metadata.json`
      const metadataStr = JSON.stringify(recordsMetadata, null, 2)
      const metadataFile = await fileIo.open(metadataPath, fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.CREATE)
      try {
        await fileIo.write(metadataFile.fd, metadataStr)
      } finally {
        await fileIo.close(metadataFile)
      }
      Logger.info('[MorePageBackupHandler] 记录元数据已导出')
      if (onProgress) {
        onProgress(25, ResourceUtils.getString(context.resourceManager, 'export_progress_records'))
      }
      
      // 4. 复制图片文件（先统计总数，按张数报告进度）
      const recordsDir = `${tempDir}/records`
      await fileIo.mkdir(recordsDir)
      
      // 统计图片总数
      let totalImages = 0
      for (const record of records) {
        if (record.imagePaths && record.imagePaths.length > 0) {
          for (const imagePath of record.imagePaths) {
            const sandboxPath = MorePageHelper.uriToSandboxPath(imagePath)
            if (await fileIo.access(sandboxPath)) {
              totalImages++
            }
          }
        }
      }
      
      let imageCount = 0
      for (const record of records) {
        if (record.imagePaths && record.imagePaths.length > 0) {
          for (const imagePath of record.imagePaths) {
            // 将 URI 转换为沙箱路径
            const sandboxPath = MorePageHelper.uriToSandboxPath(imagePath)
            
            if (await fileIo.access(sandboxPath)) {
              const fileName = sandboxPath.split('/').pop() || `image_${record.id}_${imageCount}.jpg`
              const destPath = `${recordsDir}/${fileName}`
              await fileIo.copyFile(sandboxPath, destPath)
              imageCount++
              // 图片复制进度：25% → 85%（无图片时直接跳到 85%）
              if (onProgress && totalImages > 0) {
                const percent = 25 + Math.round(60 * imageCount / totalImages)
                onProgress(percent, ResourceUtils.getString(context.resourceManager, 'export_progress_images', imageCount, totalImages))
              }
            }
          }
        }
      }
      Logger.info(`[MorePageBackupHandler] 复制了 ${imageCount} 个图片文件`)
      if (onProgress) {
        onProgress(85, ResourceUtils.getString(context.resourceManager, 'export_progress_packaging'))
      }
      
      // 5. 压缩为 zip 文件
      const timestamp = new Date().toISOString().replace(/[:.]/g, '-').substring(0, 19)
      const zipFileName = `RecordLife_all_${timestamp}.zip`
      const zipPath = `${context.cacheDir}/${zipFileName}`
      
      const options: zlib.Options = {
        level: zlib.CompressLevel.COMPRESS_LEVEL_DEFAULT_COMPRESSION,
        memLevel: zlib.MemLevel.MEM_LEVEL_DEFAULT,
        strategy: zlib.CompressStrategy.COMPRESS_STRATEGY_DEFAULT_STRATEGY
      }
      
      await zlib.compressFile(tempDir, zipPath, options)
      Logger.info(`[MorePageBackupHandler] 所有数据已打包: ${zipPath}`)
      
      // 7. 使用 DocumentViewPicker 保存文件（picker 流程已下沉至 ZipTransferService，P3）
      if (onProgress) {
        onProgress(95, ResourceUtils.getString(context.resourceManager, 'export_progress_share'))
      }
      const saved = await ZipTransferService.saveZipToDocument(context, zipPath)
      
      if (saved) {
        Logger.info('[MorePageBackupHandler] 所有数据导出成功')
        promptAction.showToast({ message: $r('app.string.export_success') })
      } else {
        Logger.info('[MorePageBackupHandler] 用户取消导出')
      }
      
      // 8. 清理临时文件
      await MorePageHelper.deleteDirectory(tempDir)
      if (await fileIo.access(zipPath)) {
        await fileIo.unlink(zipPath)
      }
      
    } catch (error) {
      Logger.error('[MorePageBackupHandler] 导出所有数据失败: ' + JSON.stringify(error))
      try {
        promptAction.showToast({ message: ResourceUtils.getString(context.resourceManager, 'export_failed_prefix') + (error as Error).message })
      } catch (e) {
        Logger.error('[MorePageBackupHandler] showToast failed: ' + JSON.stringify(e))
      }
    }
  }
  
  /**
   * 导入所有数据（用户配置 + 此刻记录 + 头像）
   */
  static async importAll(
    context: common.UIAbilityContext,
    configManager: ConfigManager,
    promptAction: PromptAction
  ): Promise<void> {
    Logger.info('[MorePageBackupHandler] 开始导入所有数据')
    
    try {
      // 1. 使用 DocumentViewPicker 选择文件（picker 流程已下沉至 ZipTransferService，P3）
      const tempZipPath = `${context.cacheDir}/temp_import_all.zip`
      const picked = await ZipTransferService.pickZipToSandbox(context, tempZipPath)
      
      if (!picked) {
        Logger.info('[MorePageBackupHandler] 用户取消导入')
        return
      }
      
      // 3. 解压 zip 文件
      const tempDir = `${context.cacheDir}/import_all_temp`
      if (await fileIo.access(tempDir)) {
        await MorePageHelper.deleteDirectory(tempDir)
      }
      await fileIo.mkdir(tempDir)
      
      const options: zlib.Options = {
        level: zlib.CompressLevel.COMPRESS_LEVEL_DEFAULT_COMPRESSION
      }
      
      await zlib.decompressFile(tempZipPath, tempDir, options)
      Logger.info('[MorePageBackupHandler] zip 文件已解压')
      
      // 4. 导入用户配置
      const configPath = `${tempDir}/config.json`
      let configImported = false
      if (await fileIo.access(configPath)) {
        const configFile = await fileIo.open(configPath, fileIo.OpenMode.READ_ONLY)
        let configBuffer: ArrayBuffer = new ArrayBuffer(0)
        try {
          const configStat = await fileIo.stat(configFile.fd)
          configBuffer = new ArrayBuffer(configStat.size)
          await fileIo.read(configFile.fd, configBuffer)
        } finally {
          await fileIo.close(configFile)
        }
        
        const decoder: util.TextDecoder = util.TextDecoder.create('utf-8')
        const configStr = decoder.decodeToString(new Uint8Array(configBuffer))
        
        configImported = await ConfigTransferService.importConfig(configManager, configStr)
        Logger.info('[MorePageBackupHandler] 用户配置导入: ' + (configImported ? '成功' : '失败'))
      }
      
      // 5. 导入此刻记录
      const metadataPath = `${tempDir}/records_metadata.json`
      let recordsImported = false
      if (await fileIo.access(metadataPath)) {
        const metadataFile = await fileIo.open(metadataPath, fileIo.OpenMode.READ_ONLY)
        let metadataBuffer: ArrayBuffer = new ArrayBuffer(0)
        try {
          const metadataStat = await fileIo.stat(metadataFile.fd)
          metadataBuffer = new ArrayBuffer(metadataStat.size)
          await fileIo.read(metadataFile.fd, metadataBuffer)
        } finally {
          await fileIo.close(metadataFile)
        }
        
        const decoder: util.TextDecoder = util.TextDecoder.create('utf-8')
        const metadataStr = decoder.decodeToString(new Uint8Array(metadataBuffer))
        const metadata: RecordsMetadata = JSON.parse(metadataStr)
        
        // 恢复图片文件
        const recordsDir = `${tempDir}/records`
        const destRecordsDir = `${context.filesDir}/records`
        
        if (!(await fileIo.access(destRecordsDir))) {
          await fileIo.mkdir(destRecordsDir)
        }
        
        // 复制图片文件并更新记录中的路径（异步 IO；逐条处理避免 map 内 await）
        const updatedRecords: LifeRecord[] = []
        for (const record of metadata.records) {
          const updatedRecord: LifeRecord = {
            id: record.id,
            timestamp: record.timestamp,
            content: record.content,
            imagePaths: undefined,
            imageCloudKeys: record.imageCloudKeys,  // 透传云端原图 key
            tags: record.tags,
            isPinned: record.isPinned,
            mood: record.mood,           // 透传心情
            updatedAt: record.updatedAt, // 透传最后修改时间（勿丢）
            comments: record.comments    // 透传追加想法/评论（勿丢）
          }
          
          if (record.imagePaths && record.imagePaths.length > 0) {
            const newImagePaths: string[] = []
            
            for (const oldImagePath of record.imagePaths) {
              // 从旧路径提取文件名
              const oldSandboxPath = MorePageHelper.uriToSandboxPath(oldImagePath)
              const fileName = oldSandboxPath.split('/').pop()
              
              if (fileName) {
                const srcPath = `${recordsDir}/${fileName}`
                const destPath = `${destRecordsDir}/${fileName}`
                
                // 如果备份中有这个图片文件，复制并更新路径
                if (await fileIo.access(srcPath)) {
                  await fileIo.copyFile(srcPath, destPath)
                  // 转换为 URI 格式
                  const newUri = `file://${destPath}`
                  newImagePaths.push(newUri)
                }
              }
            }
            
            if (newImagePaths.length > 0) {
              updatedRecord.imagePaths = newImagePaths
            }
          }
          
          updatedRecords.push(updatedRecord)
        }
        
        Logger.info(`[MorePageBackupHandler] 图片文件已恢复，记录路径已更新`)
        
        // 恢复记录到 Preferences
        recordsImported = await MorePageBackupHandler.restoreRecordsToPreferences(context, updatedRecords)
        Logger.info('[MorePageBackupHandler] 记录导入: ' + (recordsImported ? '成功' : '失败'))
      }
      
      // 6. 清理临时文件
      await fileIo.unlink(tempZipPath)
      await MorePageHelper.deleteDirectory(tempDir)
      
      // 7. 显示结果
      if (configImported || recordsImported) {
        const rm = context.resourceManager
        const messages: string[] = []
        if (configImported) messages.push(ResourceUtils.getString(rm, 'user_config'))
        if (recordsImported) messages.push(ResourceUtils.getString(rm, 'now_record_backup'))
        
        promptAction.showToast({ message: ResourceUtils.getString(rm, 'import_success_prefix') + messages.join(ResourceUtils.getString(rm, 'import_separator')) + ResourceUtils.getString(rm, 'import_success_suffix') })
        
        // 延迟1秒后重启应用，让用户看到提示
        setTimeout(() => {
          MorePageBackupHandler.restartApp(context)
        }, 1000)
      } else {
        promptAction.showToast({ message: $r('app.string.no_valid_data') })
      }
      
    } catch (error) {
      Logger.error('[MorePageBackupHandler] 导入所有数据失败: ' + JSON.stringify(error))
      try {
        promptAction.showToast({ message: ResourceUtils.getString(context.resourceManager, 'import_failed_prefix') + (error as Error).message })
      } catch (e) {
        Logger.error('[MorePageBackupHandler] showToast failed: ' + JSON.stringify(e))
      }
    }
  }
  
  /**
   * 恢复记录到 Preferences
   */
  private static async restoreRecordsToPreferences(
    context: common.UIAbilityContext,
    records: LifeRecord[]
  ): Promise<boolean> {
    try {
      const success = await RecordRepository.saveRecords(context, records)
      if (success) {
        Logger.info(`[MorePageBackupHandler] 已恢复 ${records.length} 条记录到 Preferences`)
      }
      return success
    } catch (error) {
      Logger.error('[MorePageBackupHandler] 恢复记录到 Preferences 失败: ' + JSON.stringify(error))
      return false
    }
  }
}
