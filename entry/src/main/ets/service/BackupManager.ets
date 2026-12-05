// 备份管理器：service/BackupManager.ets（P3 从 common/managers 迁入）
import { common } from '@kit.AbilityKit'
import { zlib } from '@kit.BasicServicesKit'
import { fileIo } from '@kit.CoreFileKit'
import { util } from '@kit.ArkTS'
import { LifeRecord } from '../common/types'
import { RecordRepository } from '../repository/RecordRepository'
import { AppInfoManager } from '../config/AppInfoConfig'
import { ImagePathUtils } from '../common/utils/ImagePathUtils'
import { Logger } from '../common/utils/Logger'

// 备份元数据结构
interface BackupMetadata {
  appVersion: string       // 应用版本号
  timestamp: number        // 备份时间戳
  recordCount: number      // 记录总数
  records: LifeRecord[]    // 所有记录
}

export class BackupManager {
  private static instance: BackupManager | null = null
  private context: common.UIAbilityContext | null = null
  
  private readonly METADATA_FILE = 'metadata.json'
  private readonly RECORDS_DIR = 'records'
  private readonly TEMP_DIR = 'backup_temp'
  
  private constructor() {}
  
  // 获取单例实例（支持显式注入 context，A5；未传时回退 AppStorage）
  static async getInstance(context?: common.UIAbilityContext): Promise<BackupManager> {
    if (!BackupManager.instance) {
      BackupManager.instance = new BackupManager()
      await BackupManager.instance.init(context)
    } else if (context && !BackupManager.instance.context) {
      await BackupManager.instance.init(context)
    }
    return BackupManager.instance
  }
  
  // 初始化（context 显式注入优先，否则回退 AppStorage）
  private async init(context?: common.UIAbilityContext): Promise<void> {
    Logger.info('[BackupManager] init 开始')
    
    // 获取上下文（注入优先，A5）
    let uiContext = context
    if (!uiContext) {
      uiContext = AppStorage.get('uiContext') as common.UIAbilityContext
    }
    if (!uiContext) {
      uiContext = AppStorage.get('context') as common.UIAbilityContext
    }
    
    if (!uiContext) {
      Logger.error('[BackupManager] uiContext 获取失败')
      return
    }
    
    this.context = uiContext
    Logger.info('[BackupManager] init 完成')
  }
  
  // 创建备份到沙箱临时目录
  async createBackup(): Promise<string | null> {
    if (!this.context) {
      Logger.error('[BackupManager] context 未初始化')
      return null
    }
    
    try {
      Logger.info('[BackupManager] 开始创建备份')
      
      // 1. 创建临时目录
      const tempDir = `${this.context.cacheDir}/${this.TEMP_DIR}`
      if (!(await fileIo.access(tempDir))) {
        await fileIo.mkdir(tempDir)
      }
      
      // 2. 获取所有记录（直接读存储层，避免 service → viewmodel 反向依赖，P3）
      const records = await RecordRepository.getRecords(this.context)
      
      Logger.info(`[BackupManager] 获取到 ${records.length} 条记录`)
      
      // 从AppInfoManager获取应用版本号
      let backupVersion = '1.0.0'
      try {
        const appInfoManager = await AppInfoManager.getInstance()
        backupVersion = appInfoManager.getAppVersion()
        Logger.info(`[BackupManager] 应用版本: ${backupVersion}`)
      } catch (error) {
        Logger.error('[BackupManager] 获取应用版本失败: ' + JSON.stringify(error))
      }
      
      // 3. 创建备份元数据
      const metadata: BackupMetadata = {
        appVersion: backupVersion,
        timestamp: Date.now(),
        recordCount: records.length,
        records: records
      }
      
      // 4. 写入元数据文件
      const metadataPath = `${tempDir}/${this.METADATA_FILE}`
      const metadataStr = JSON.stringify(metadata, null, 2)
      const metadataFile = await fileIo.open(metadataPath, fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.CREATE)
      try {
        await fileIo.write(metadataFile.fd, metadataStr)
      } finally {
        await fileIo.close(metadataFile)
      }
      
      Logger.info('[BackupManager] 元数据文件已创建')
      
      // 5. 复制图片文件到临时目录
      const recordsDir = `${tempDir}/${this.RECORDS_DIR}`
      if (!(await fileIo.access(recordsDir))) {
        await fileIo.mkdir(recordsDir)
      }
      
      let imageCount = 0
      for (const record of records) {
        if (record.imagePaths && record.imagePaths.length > 0) {
          for (const imagePath of record.imagePaths) {
            // 将 URI 转换为沙箱路径
            const sandboxPath = ImagePathUtils.uriToSandboxPath(imagePath)
            
            // 检查图片文件是否存在
            if (await fileIo.access(sandboxPath)) {
              // 获取文件名
              const fileName = sandboxPath.split('/').pop() || `image_${record.id}_${imageCount}.jpg`
              const destPath = `${recordsDir}/${fileName}`
              
              // 复制文件（异步 IO）
              await fileIo.copyFile(sandboxPath, destPath)
              imageCount++
            }
          }
        }
      }
      
      Logger.info(`[BackupManager] 复制了 ${imageCount} 个图片文件`)
      
      // 6. 压缩为 zip 文件
      const timestamp = new Date().toISOString().replace(/[:.]/g, '-').substring(0, 19)
      const zipFileName = `RecordLife_backup_${timestamp}.zip`
      const zipPath = `${this.context.cacheDir}/${zipFileName}`
      
      const options: zlib.Options = {
        level: zlib.CompressLevel.COMPRESS_LEVEL_DEFAULT_COMPRESSION,
        memLevel: zlib.MemLevel.MEM_LEVEL_DEFAULT,
        strategy: zlib.CompressStrategy.COMPRESS_STRATEGY_DEFAULT_STRATEGY
      }
      
      await zlib.compressFile(tempDir, zipPath, options)
      Logger.info(`[BackupManager] 备份文件已创建: ${zipPath}`)
      
      // 7. 清理临时目录
      await this.deleteDirectory(tempDir)
      
      return zipPath
    } catch (error) {
      Logger.error('[BackupManager] 创建备份失败: ' + JSON.stringify(error))
      return null
    }
  }
  
  // 从 zip 文件恢复备份
  async restoreBackup(zipPath: string): Promise<boolean> {
    if (!this.context) {
      Logger.error('[BackupManager] context 未初始化')
      return false
    }
    
    try {
      Logger.info('[BackupManager] 开始恢复备份')
      
      // 1. 创建临时解压目录
      const tempDir = `${this.context.cacheDir}/${this.TEMP_DIR}_restore`
      if (!(await fileIo.access(tempDir))) {
        await fileIo.mkdir(tempDir)
      }
      
      // 2. 解压 zip 文件
      const options: zlib.Options = {
        level: zlib.CompressLevel.COMPRESS_LEVEL_DEFAULT_COMPRESSION
      }
      
      await zlib.decompressFile(zipPath, tempDir, options)
      Logger.info('[BackupManager] zip 文件已解压')
      
      // 3. 读取元数据
      const metadataPath = `${tempDir}/${this.METADATA_FILE}`
      if (!(await fileIo.access(metadataPath))) {
        Logger.error('[BackupManager] 元数据文件不存在')
        await this.deleteDirectory(tempDir)
        return false
      }
      
      const metadataFile = await fileIo.open(metadataPath, fileIo.OpenMode.READ_ONLY)
      let buffer: ArrayBuffer = new ArrayBuffer(0)
      try {
        const stat = await fileIo.stat(metadataFile.fd)
        buffer = new ArrayBuffer(stat.size)
        await fileIo.read(metadataFile.fd, buffer)
      } finally {
        await fileIo.close(metadataFile)
      }
      
      // 使用 TextDecoder 将 ArrayBuffer 转换为字符串
      const decoder: util.TextDecoder = util.TextDecoder.create('utf-8')
      const metadataStr = decoder.decodeToString(new Uint8Array(buffer))
      const metadata: BackupMetadata = JSON.parse(metadataStr)
      
      Logger.info(`[BackupManager] 读取到 ${metadata.recordCount} 条记录`)
      
      // 4. 恢复图片文件
      const recordsDir = `${tempDir}/${this.RECORDS_DIR}`
      const destRecordsDir = `${this.context.filesDir}/records`
      
      // 确保目标目录存在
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
          imageCloudKeys: record.imageCloudKeys,  // 透传云端原图 key（图片存储优化 M3，与本地路径无关）
          tags: record.tags,
          isPinned: record.isPinned,
          mood: record.mood,  // 修复：透传心情（此前恢复会丢 mood）
          updatedAt: record.updatedAt,  // 透传最后修改时间（需求2，勿丢）
          comments: record.comments     // 透传追加想法/评论（需求3，勿丢）
        }
        
        if (record.imagePaths && record.imagePaths.length > 0) {
          const newImagePaths: string[] = []
          
          for (const oldImagePath of record.imagePaths) {
            // 从旧路径提取文件名
            const oldSandboxPath = ImagePathUtils.uriToSandboxPath(oldImagePath)
            const fileName = oldSandboxPath.split('/').pop()
            
            if (fileName) {
              const srcPath = `${recordsDir}/${fileName}`
              const destPath = `${destRecordsDir}/${fileName}`
              
              // 如果备份中有这个图片文件，复制并更新路径
              if (await fileIo.access(srcPath)) {
                await fileIo.copyFile(srcPath, destPath)
                // 转换为 URI 格式
                const newUri = ImagePathUtils.sandboxPathToUri(destPath)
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
      
      Logger.info(`[BackupManager] 图片文件已恢复，记录路径已更新`)
      
      // 5. 恢复记录到 Preferences
      const success = await this.restoreRecordsToPreferences(updatedRecords)
      
      if (success) {
        Logger.info('[BackupManager] 备份恢复成功')
      } else {
        Logger.error('[BackupManager] 恢复记录失败')
      }
      
      // 6. 清理临时目录
      await this.deleteDirectory(tempDir)
      
      return success
    } catch (error) {
      Logger.error('[BackupManager] 恢复备份失败: ' + JSON.stringify(error))
      return false
    }
  }
  
  // 恢复记录到 Preferences
  private async restoreRecordsToPreferences(records: LifeRecord[]): Promise<boolean> {
    if (!this.context) {
      return false
    }
    
    try {
      const success = await RecordRepository.saveRecords(this.context, records)
      if (success) {
        Logger.info(`[BackupManager] 已恢复 ${records.length} 条记录到 Preferences`)
      }
      return success
    } catch (error) {
      Logger.error('[BackupManager] 恢复记录到 Preferences 失败: ' + JSON.stringify(error))
      return false
    }
  }
  
  // 删除目录（异步 IO）
  private async deleteDirectory(dirPath: string): Promise<void> {
    try {
      if (await fileIo.access(dirPath)) {
        const files = await fileIo.listFile(dirPath)
        for (const fileName of files) {
          const filePath = `${dirPath}/${fileName}`
          const stat = await fileIo.stat(filePath)
          if (stat.isDirectory()) {
            await this.deleteDirectory(filePath)
          } else {
            await fileIo.unlink(filePath)
          }
        }
        await fileIo.rmdir(dirPath)
      }
    } catch (error) {
      Logger.error('[BackupManager] 删除目录失败: ' + JSON.stringify(error))
    }
  }
  
  // 获取上下文
  getContext(): common.UIAbilityContext | null {
    return this.context
  }
}
