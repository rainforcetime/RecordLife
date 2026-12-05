// 图片预览组件：components/ImageViewer.ets
import { ThemeColors, ThemeConfig } from '../../config/ThemeConfig'
import { photoAccessHelper } from '@kit.MediaLibraryKit'
import { fileIo as fs } from '@kit.CoreFileKit'
import { common } from '@kit.AbilityKit'
import { Logger } from '../../common/utils/Logger'
import { SafeAreaUtils, SafeAreaInsets } from '../../common/utils/SafeAreaUtils'

@ComponentV2
export struct ImageViewer {
  @Param themeColors: ThemeColors = ThemeConfig.getColors(false)
  
  // 图片列表
  @Param imageUris: string[] = []
  
  // 当前显示的图片索引
  @Param currentIndex: number = 0

  // 当前显示索引（Swiper 滑动同步）
  @Local private displayIndex: number = 0

  // 安全区（状态栏/导航条）避让高度
  @Local private topInset: number = 24
  @Local private bottomInset: number = 16

  // 缩放状态（捏合/双击，1~5 倍）
  @Local private scaleValue: number = 1
  @Local private baseScale: number = 1
  @Local private isZoomed: boolean = false

  // 平移状态（放大后单指拖动查看）
  @Local private offsetX: number = 0
  @Local private offsetY: number = 0
  @Local private panActive: boolean = false
  @Local private panStartX: number = 0
  @Local private panStartY: number = 0
  
  // 关闭回调
  @Event onClose: () => void = () => {}

  aboutToAppear() {
    this.displayIndex = this.currentIndex
    try {
      const context = this.getUIContext().getHostContext() as common.UIAbilityContext
      SafeAreaUtils.get(context, this.getUIContext()).then((insets: SafeAreaInsets) => {
        this.topInset = insets.top
        this.bottomInset = insets.bottom
      }).catch(() => {
        // 使用默认安全区
      })
    } catch (error) {
      Logger.error('[ImageViewer] 获取安全区失败: ' + JSON.stringify(error))
    }
  }

  // 设置缩放（1~5 倍，>1 视为已放大并锁定 Swiper 滑动）
  private setScale(scale: number) {
    const clamped = scale < 1 ? 1 : (scale > 5 ? 5 : scale)
    this.scaleValue = clamped
    this.isZoomed = clamped > 1.01
    if (!this.isZoomed) {
      // 还原到 1x 时复位平移
      this.offsetX = 0
      this.offsetY = 0
    }
  }

  // 平移边界限制（随缩放比例，近似容器尺寸）
  private clampOffset() {
    const maxX = (this.scaleValue - 1) * 100
    const maxY = (this.scaleValue - 1) * 150
    if (this.offsetX > maxX) {
      this.offsetX = maxX
    }
    if (this.offsetX < -maxX) {
      this.offsetX = -maxX
    }
    if (this.offsetY > maxY) {
      this.offsetY = maxY
    }
    if (this.offsetY < -maxY) {
      this.offsetY = -maxY
    }
  }

  // 双击放大/还原（1x ↔ 2.5x）
  private toggleZoom() {
    if (this.isZoomed) {
      this.setScale(1)
    } else {
      this.setScale(2.5)
    }
  }
  
  // 保存图片到图库（在SaveButton点击后调用；原图态保存原图，普通态保存压缩图）
  private async saveImageToGallery(): Promise<void> {
    if (this.imageUris.length === 0 || this.displayIndex >= this.imageUris.length) {
      return
    }
    
    try {
      const context = this.getUIContext().getHostContext() as common.UIAbilityContext
      const helper = photoAccessHelper.getPhotoAccessHelper(context)
      
      // 获取当前图片URI
      const imageUri = this.imageUris[this.displayIndex]
      Logger.info('[ImageViewer] 保存图片: ' + imageUri)
      
      // 1. 通过 createAsset 创建图片文件（SaveButton 授权后 10 秒内有效）
      const targetUri = await helper.createAsset(photoAccessHelper.PhotoType.IMAGE, 'jpg')
      Logger.info('[ImageViewer] 创建目标文件: ' + targetUri)
      
      // 2. 打开目标文件
      const targetFile = await fs.open(targetUri, fs.OpenMode.READ_WRITE)
      
      // 3. 打开源文件并读取内容
      const sourceFile = await fs.open(imageUri, fs.OpenMode.READ_ONLY)
      let buffer: ArrayBuffer = new ArrayBuffer(0)
      try {
        const stat = await fs.stat(imageUri)
        buffer = new ArrayBuffer(stat.size)
        // 4. 复制文件内容
        await fs.read(sourceFile.fd, buffer)
      } finally {
        await fs.close(sourceFile)
      }
      
      // 5. 写入目标文件
      await fs.write(targetFile.fd, buffer)
      await fs.close(targetFile.fd)
      
      Logger.info('[ImageViewer] 图片保存成功')
      this.getUIContext().getPromptAction().showToast({
        message: $r('app.string.saved_to_gallery'),
        duration: 2000
      })
    } catch (error) {
      Logger.error('[ImageViewer] 保存图片失败: ' + JSON.stringify(error))
      try {
        this.getUIContext().getPromptAction().showToast({
          message: $r('app.string.save_failed'),
          duration: 2000
        })
      } catch (e) {
        Logger.error('[ImageViewer] 显示Toast失败: ' + JSON.stringify(e))
      }
    }
  }
  
  // 关闭预览
  private closeViewer() {
    if (this.onClose) {
      this.onClose()
    }
  }
  
  build() {
    Stack() {
      // 1. 底层：半透明黑色背景（仅遮罩，不响应点击——避免误关闭）
      Column()
        .width('100%')
        .height('100%')
        .backgroundColor('#CC000000')
      
      // 2. 中层：图片展示区域（Swiper 滑动切换；缩放/平移手势在外部 Stack，免受 Swiper 禁用影响）
      if (this.imageUris.length > 0) {
        Stack() {
          Swiper() {
            ForEach(this.imageUris, (uri: string) => {
              Image(uri)
                .width('100%')
                .height('100%')
                .objectFit(ImageFit.Contain)
                .draggable(false)
                .scale({ x: this.scaleValue, y: this.scaleValue })
                .translate({ x: this.offsetX, y: this.offsetY })
            }, (uri: string) => uri)
          }
          .index(this.currentIndex)
          .indicator(false)
          .loop(false)
          // 放大时锁定 Swiper 滑动（背景已不响应点击，不会误关闭）
          .enabled(!this.isZoomed)
          .onChange((index: number) => {
            this.displayIndex = index
            this.setScale(1)  // 切换图片时复位缩放
          })
          .width('100%')
          .height('100%')
        }
        .width('100%')
        .height('100%')
        // 手势在 Swiper 外层：Swiper 禁用不影响；双指捏合/双击/parallel 平移不抢单指滑动
        .gesture(
          PinchGesture({ fingers: 2 })
            .onActionStart(() => {
              this.baseScale = this.scaleValue
            })
            .onActionUpdate((event: GestureEvent) => {
              this.setScale(this.baseScale * event.scale)
            })
        )
        .gesture(
          TapGesture({ count: 2 })
            .onAction(() => {
              this.toggleZoom()
            })
        )
        // 平移挂 Stack 层 parallel（3.0.24 已验证滑动/缩放/平移共存；不覆盖 Pinch/Tap）
        .parallelGesture(
          PanGesture({ fingers: 1 })
            .onActionStart(() => {
              this.panActive = this.isZoomed
              this.panStartX = this.offsetX
              this.panStartY = this.offsetY
            })
            .onActionUpdate((event: GestureEvent) => {
              if (this.panActive) {
                this.offsetX = this.panStartX + event.offsetX
                this.offsetY = this.panStartY + event.offsetY
                this.clampOffset()
              }
            })
        )
        .hitTestBehavior(HitTestMode.Block)
      }
      
      // 3. 顶层：工具栏
      Column() {
        // 顶部工具栏（添加安全区域顶部避让）
        Row() {
          // 关闭按钮（圆形半透明深色底，与底部工具条呼应；系统返回键同样可关闭）
          Column() {
            Image($r('sys.media.ohos_ic_public_arrow_left'))
              .width(20)
              .height(20)
              .fillColor('#FFFFFF')
          }
          .width(40)
          .height(40)
          .borderRadius(20)
          .backgroundColor('rgba(0, 0, 0, 0.35)')
          .justifyContent(FlexAlign.Center)
          .accessibilityText($r('app.string.close'))
          .onClick(() => {
            this.closeViewer()
          })
          
          Blank()
          
          // 图片计数（随滑动更新）
          if (this.imageUris.length > 1) {
            Text(`${this.displayIndex + 1} / ${this.imageUris.length}`)
              .fontSize(16)
              .fontColor('#FFFFFF')
          }
        }
        .width('100%')
        .height(56)
        .padding({ left: 16, right: 16 })
        .margin({ top: this.topInset + 8 })
        
        Blank()
        
        // 底部工具栏（半透明深色圆角条；查看原图 / 保存图片）
        Column() {
          Row() {
            Blank()

            // 使用SaveButton安全控件保存图片（免权限；该 SDK 无 SaveIcon 枚举，纯文字）
            SaveButton({
              text: SaveDescription.SAVE_IMAGE,
              buttonType: ButtonType.Normal
            })
              .width(140)
              .height(44)
              .borderRadius(22)
              .backgroundColor('rgba(255, 255, 255, 0.16)')
              .fontSize(15)
              .onClick(async (event: ClickEvent, result: SaveButtonOnClickResult) => {
                if (result === SaveButtonOnClickResult.SUCCESS) {
                  await this.saveImageToGallery()
                } else {
                  this.getUIContext().getPromptAction().showToast({
                    message: $r('app.string.authorization_failed'),
                    duration: 2000
                  })
                }
              })

            Blank()
          }
          .width('100%')
        }
        .width('100%')
        .padding({ top: 12, bottom: this.bottomInset + 12 })
        .backgroundColor('rgba(0, 0, 0, 0.35)')
      }
      .width('100%')
      .height('100%')
      .hitTestBehavior(HitTestMode.Transparent)  // 让工具栏区域的空白点击穿透到下层
    }
    .width('100%')
    .height('100%')
    // 扩展安全区域，让背景延伸到状态栏和导航条区域
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
  }
}
