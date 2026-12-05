// 存储图片页面：pages/StorageImagePage.ets
import { common } from '@kit.AbilityKit'
import { fileIo as fs, fileUri, storageStatistics } from '@kit.CoreFileKit'
import { promptAction, PromptAction } from '@kit.ArkUI'
import { ThemeColors } from '../config/ThemeConfig'
import { ThemeStateV2 } from '../config/GlobalStateV2'
import { RefreshManager } from '../common/managers/RefreshManager'
import { Logger } from '../common/utils/Logger'
import { StorageService } from '../service/StorageService'
import { RecordRepository } from '../repository/RecordRepository'
import { AccountUtils } from '../common/utils/AccountUtils'
import { ColorUtils } from '../common/ColorUtils'
import { ImageViewer } from '../components/common/ImageViewer'

// 图片信息接口
interface ImageInfo {
  name: string           // 文件名
  uri: string            // 图片URI
  size: string           // 文件大小（格式化后）
  sizeBytes: number      // 文件大小（字节）
  path: string           // 文件路径
  cloudKey: string       // 云端原图 key（图片存储优化 M3；无则空串）
}

@ComponentV2
export struct StorageImagePage {
  pathStack: NavPathStack = new NavPathStack()
  // 主题颜色配置（响应式）
  @Local themeState: ThemeStateV2 = ThemeStateV2.getInstance()
  private get themeColors(): ThemeColors { return this.themeState.colors }
  
  // 图片列表
  @Local imageList: ImageInfo[] = []
  
  // 加载状态
  @Local isLoading: boolean = true

  // 防重入标志（aboutToAppear 与 onPageShow 并发时只加载一次，避免图片列表重复）
  private loading: boolean = false
  
  // 图片总大小（字节）
  @Local totalImageSize: number = 0
  
  // 设备可用存储空间（字节）
  @Local freeStorageSize: number = 0
  
  // 应用上下文
  private context: common.UIAbilityContext | null = null

  // 图片预览状态（点击查看大图）
  @Local private showImageViewer: boolean = false
  @Local private viewerUris: string[] = []
  @Local private viewerCloudKeys: string[] = []
  @Local private viewerIndex: number = 0
  
  // 页面初始化
  async aboutToAppear() {
    try {
      // 获取应用上下文
      this.context = this.getUIContext().getHostContext() as common.UIAbilityContext
      
      // 注册全局刷新回调
      RefreshManager.getInstance().register('StorageImagePage', () => {
        Logger.info('[StorageImagePage] 收到全局刷新通知')
        this.loadSandboxImages()
      })
      
      // 加载沙箱目录中的图片
      await this.loadSandboxImages()
    } catch (error) {
      Logger.error('[StorageImagePage] 初始化失败: ' + JSON.stringify(error))
      this.isLoading = false
    }
  }
  
  // 页面销毁时注销回调
  aboutToDisappear() {
    Logger.info('[StorageImagePage] aboutToDisappear')
    // 注销刷新回调
    RefreshManager.getInstance().unregister('StorageImagePage')
  }
  
  // 页面显示时刷新数据
  async onPageShow() {
    Logger.info('[StorageImagePage] onPageShow')
    // 重新加载图片列表
    await this.loadSandboxImages()
  }
  
  // 加载沙箱目录中的图片
  private async loadSandboxImages() {
    // 防重入：aboutToAppear 与 onPageShow 可能并发触发，跳过第二次避免列表重复
    if (this.loading) {
      Logger.info('[StorageImagePage] 加载中，跳过重复加载')
      return
    }
    this.loading = true
    try {
      this.isLoading = true
      this.imageList = []
      this.totalImageSize = 0
      
      if (!this.context) {
        Logger.error('[StorageImagePage] context为空')
        this.isLoading = false
        this.loading = false
        return
      }
      
      // 获取记录图片目录路径（与 NowViewModel 保存路径一致）
      const recordsPath = `${this.context.filesDir}/records`
      Logger.info('[StorageImagePage] 记录图片目录路径: ' + recordsPath)

      // 图片存储优化 M3：构建 文件名 → 云端原图 key 映射（供查看原图）
      const cloudKeyMap = new Map<string, string>()
      try {
        const records = await RecordRepository.getRecords(this.context)
        for (const record of records) {
          if (!record.imagePaths || !record.imageCloudKeys) {
            continue
          }
          for (let i = 0; i < record.imagePaths.length && i < record.imageCloudKeys.length; i++) {
            const name = record.imagePaths[i].split('/').pop()
            if (name && name.length > 0 && record.imageCloudKeys[i]) {
              cloudKeyMap.set(name, record.imageCloudKeys[i])
            }
          }
        }
      } catch (error) {
        Logger.error('[StorageImagePage] 构建云端key映射失败: ' + JSON.stringify(error))
      }
      
      // 检查目录是否存在
      if (!(await fs.access(recordsPath))) {
        Logger.info('[StorageImagePage] 记录图片目录不存在')
        this.isLoading = false
        this.loading = false
        // 仍然获取设备可用存储空间
        await this.loadFreeStorageSize()
        return
      }
      
      // 获取目录下的所有文件
      const filenames = await fs.listFile(recordsPath)
      Logger.info('[StorageImagePage] 找到文件数量: ' + filenames.length)
      
      // 过滤出图片文件（支持常见图片格式；排除 pending 原图副本 record_*_orig.jpg，防重复显示）
      const imageExtensions = ['.jpg', '.jpeg', '.png', '.gif', '.webp', '.bmp', '.svg']
      const imageFiles = filenames.filter(filename => {
        const lowerName = filename.toLowerCase()
        if (lowerName.endsWith('_orig.jpg')) {
          return false
        }
        return imageExtensions.some(ext => lowerName.endsWith(ext))
      })
      
      Logger.info('[StorageImagePage] 图片文件数量: ' + imageFiles.length + ' 列表: ' + JSON.stringify(imageFiles))
      
      // 处理每个图片文件
      for (const filename of imageFiles) {
        try {
          const fullPath = recordsPath + '/' + filename
          
          // 获取文件信息
          const stat = await fs.stat(fullPath)
          
          // 转换为URI
          const uri = fileUri.getUriFromPath(fullPath)
          
          // 格式化文件大小
          const sizeStr = this.formatFileSize(stat.size)
          
          // 添加到列表
          this.imageList.push({
            name: filename,
            uri: uri,
            size: sizeStr,
            sizeBytes: stat.size,
            path: fullPath,
            cloudKey: cloudKeyMap.get(filename) ? cloudKeyMap.get(filename)! : ''
          })
          
          // 累加图片总大小
          this.totalImageSize += stat.size
        } catch (error) {
          Logger.error('[StorageImagePage] 处理文件失败: ' + filename + ', 错误: ' + JSON.stringify(error))
        }
      }
      
      // 按文件大小降序排序
      this.imageList.sort((a, b) => b.sizeBytes - a.sizeBytes)
      
      // 获取设备可用存储空间
      await this.loadFreeStorageSize()
      
      this.isLoading = false
      this.loading = false
    } catch (error) {
      Logger.error('[StorageImagePage] 加载图片失败: ' + JSON.stringify(error))
      this.isLoading = false
      this.loading = false
    }
  }
  
  // 获取设备可用存储空间
  private async loadFreeStorageSize() {
    try {
      const freeSize = await storageStatistics.getFreeSize()
      this.freeStorageSize = freeSize
    } catch (error) {
      Logger.error('[StorageImagePage] 获取可用存储空间失败: ' + JSON.stringify(error))
      this.freeStorageSize = 0
    }
  }
  
  // 格式化文件大小
  private formatFileSize(bytes: number): string {
    if (bytes === 0) return '0 B'
    
    const units = ['B', 'KB', 'MB', 'GB']
    const k = 1024
    const i = Math.floor(Math.log(bytes) / Math.log(k))
    const size = bytes / Math.pow(k, i)
    
    // 保留两位小数
    return size.toFixed(2) + ' ' + units[i]
  }

  // 清理缓存（分享临时图片 + 孤儿记录图片；存储页内，业界主流位置）
  private async onCleanCache() {
    if (!this.context) {
      return
    }
    try {
      const records = await RecordRepository.getRecords(this.context)
      const count = await StorageService.cleanupCache(this.context, records)
      if (count > 0) {
        AccountUtils.showToastSafely(this.getUIContext().getPromptAction(), $r('app.string.cache_cleaned', count))
      } else {
        AccountUtils.showToastSafely(this.getUIContext().getPromptAction(), $r('app.string.cache_nothing'))
      }
      // 刷新本页列表 + 全局刷新（我的页存储空间同步）
      await this.loadSandboxImages()
      RefreshManager.getInstance().refresh()
    } catch (error) {
      Logger.error('[StorageImagePage] 清理缓存异常: ' + JSON.stringify(error))
    }
  }
  
  build() {
    NavDestination() {
      Column() {
      // 页面标题区域
      Row() {
        // 返回按钮（44×44 点击区，与其他子页一致）
        Column() {
          SymbolGlyph($r('sys.symbol.chevron_left'))
            .fontSize(24)
            .fontColor([this.themeColors.iconColor])
        }
        .width(44)
        .height(44)
        .justifyContent(FlexAlign.Center)
        .onClick(() => {
          this.pathStack.pop()
        })

        SymbolGlyph($r('sys.symbol.folder_fill'))
          .fontSize(24)
          .fontColor([this.themeColors.primary])
          .margin({ left: 4, right: 12 })
        
        Text($r('app.string.stored_images'))
          .fontSize(22)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.themeColors.textPrimary)
        
        Blank()
        
        // 清理缓存按钮（存储页内，业界主流位置）
        Row() {
          Text('🧹')
            .fontSize(13)
          Text($r('app.string.clean_cache'))
            .fontSize(13)
            .fontColor(this.themeColors.primary)
            .fontWeight(FontWeight.Medium)
            .margin({ left: 4 })
        }
        .padding({ left: 10, right: 10, top: 5, bottom: 5 })
        .backgroundColor(ColorUtils.primaryExtraLight(this.themeColors.primary))
        .borderRadius(14)
        .margin({ left: 8 })
        .onClick(() => {
          this.onCleanCache()
        })
        
        // 图片数量标签
        if (!this.isLoading && this.imageList.length > 0) {
          Text($r('app.string.image_count', this.imageList.length))
            .fontSize(14)
            .fontColor(this.themeColors.textSecondary)
            .backgroundColor(this.themeColors.cardBackground)
            .padding({ left: 8, right: 8, top: 4, bottom: 4 })
            .borderRadius(12)
            .margin({ left: 8 })
        }
      }
      .width('95%')
      .margin({ top: 20, bottom: 16 })
      .justifyContent(FlexAlign.Start)
      
      // 内容区域
      if (this.isLoading) {
        // 加载中状态
        Column() {
          LoadingProgress()
            .width(48)
            .height(48)
            .color(this.themeColors.primary)
          
          Text($r('app.string.loading'))
            .fontSize(16)
            .fontColor(this.themeColors.textSecondary)
            .margin({ top: 16 })
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
      } else if (this.imageList.length === 0) {
        // 空状态
        Column() {
          SymbolGlyph($r('sys.symbol.folder'))
            .fontSize(64)
            .fontColor([this.themeColors.textSecondary])
          
          Text($r('app.string.no_images'))
            .fontSize(18)
            .fontColor(this.themeColors.textSecondary)
            .margin({ top: 16 })
          
          Text($r('app.string.no_images_desc'))
            .fontSize(14)
            .fontColor(this.themeColors.textTertiary)
            .margin({ top: 8 })
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
      } else {
        // 图片网格
        Scroll() {
          Grid() {
            ForEach(this.imageList, (item: ImageInfo, index: number) => {
              GridItem() {
                this.ImageCard(item, index)
              }
            }, (item: ImageInfo) => item.path)
          }
          .columnsTemplate('1fr 1fr 1fr')
          .rowsGap(12)
          .columnsGap(12)
          .width('95%')
          .padding({ bottom: 20 })
        }
        .width('100%')
        .layoutWeight(1)
        .scrollBar(BarState.Auto)
        .edgeEffect(EdgeEffect.Spring)
        .align(Alignment.Top)
      }
      
      // 底部存储空间统计
      if (!this.isLoading && this.freeStorageSize > 0) {
        Row() {
          Text($r('app.string.storage_used_available', this.formatFileSize(this.totalImageSize), this.formatFileSize(this.freeStorageSize)))
            .fontSize(13)
            .fontColor(this.themeColors.textSecondary)
        }
        .width('100%')
        .justifyContent(FlexAlign.Center)
        .padding({ top: 12, bottom: 16 })
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.themeColors.background)
    .bindContentCover($$this.showImageViewer, this.ImageViewerBuilder(), {
      modalTransition: ModalTransition.NONE
    })
    }
    .hideTitleBar(true)
    .onReady((context: NavDestinationContext) => {
      this.pathStack = context.pathStack
    })
  }
  
  // 图片卡片组件（点击查看大图）
  @Builder
  ImageCard(item: ImageInfo, index: number) {
    Column() {
      // 图片显示区域（正方形）
      Stack() {
        Image(item.uri)
          .width('100%')
          .height('100%')
          .objectFit(ImageFit.Cover)
          .borderRadius({
            topLeft: 8,
            topRight: 8,
            bottomLeft: 0,
            bottomRight: 0
          })
          .onError(() => {
            Logger.error('[StorageImagePage] 图片加载失败: ' + item.name)
          })
      }
      .width('100%')
      .aspectRatio(1)
      .backgroundColor(this.themeColors.cardBackground)
      .align(Alignment.TopStart)
      
      // 图片信息区域
      Column() {
        // 文件名（单行显示，超出省略）
        Text(item.name)
          .fontSize(12)
          .fontColor(this.themeColors.textPrimary)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')
        
        // 文件大小
        Text(item.size)
          .fontSize(11)
          .fontColor(this.themeColors.textSecondary)
          .width('100%')
      }
      .width('100%')
      .padding({ left: 8, right: 8, top: 8, bottom: 8 })
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .backgroundColor(this.themeColors.cardBackground)
    .borderRadius(8)
    .shadow({
      radius: 8,
      color: this.themeColors.shadow,
      offsetX: 0,
      offsetY: 2
    })
    .onClick(() => {
      this.openViewer(index)
    })
  }

  // 打开图片全屏预览
  private openViewer(index: number) {
    this.viewerUris = this.imageList.map((item: ImageInfo) => item.uri)
    // 图片存储优化 M3：云端原图 key 对齐图片列表
    this.viewerCloudKeys = this.imageList.map((item: ImageInfo) => item.cloudKey ? item.cloudKey : '')
    this.viewerIndex = index
    this.showImageViewer = true
  }

  // 图片预览构建器（全屏覆盖）
  @Builder
  ImageViewerBuilder() {
    ImageViewer({
      imageUris: this.viewerUris,
      imageCloudKeys: this.viewerCloudKeys,
      currentIndex: this.viewerIndex,
      themeColors: this.themeColors,
      onClose: () => {
        this.showImageViewer = false
      }
    })
  }
}

@Builder
export function StorageImagePageBuilder() {
  StorageImagePage()
}
