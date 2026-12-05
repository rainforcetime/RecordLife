/**
 * COS 密钥安全存储（service 层）
 * 使用系统 Asset Store Kit 加密保存 SecretId/SecretKey，不落明文到 Preferences。
 * 依赖 API 22 @kit.AssetStoreKit；写入失败时返回 false，由调用方决定是否回退明文持久化。
 */
import { asset } from '@kit.AssetStoreKit'
import { util } from '@kit.ArkTS'
import { Logger } from '../common/utils/Logger'

export interface CosCredentials {
  secretId: string
  secretKey: string
}

export class CosCredentialStore {
  private static readonly ALIAS_ID = 'recordlife_cos_secret_id'
  private static readonly ALIAS_KEY = 'recordlife_cos_secret_key'

  private static encode(text: string): Uint8Array {
    return util.TextEncoder.create().encodeInto(text)
  }

  private static decode(bytes: Uint8Array): string {
    return util.TextDecoder.create('utf-8').decodeToString(bytes)
  }

  private static newMap(): asset.AssetMap {
    return new Map<asset.Tag, boolean | number | Uint8Array>()
  }

  private static async addOne(alias: string, secret: string): Promise<void> {
    const attr: asset.AssetMap = CosCredentialStore.newMap()
    attr.set(asset.Tag.ALIAS, CosCredentialStore.encode(alias))
    attr.set(asset.Tag.SECRET, CosCredentialStore.encode(secret))
    attr.set(asset.Tag.ACCESSIBILITY, asset.Accessibility.DEVICE_FIRST_UNLOCKED)
    await asset.add(attr)
  }

  private static async queryOne(alias: string): Promise<string | null> {
    const query: asset.AssetMap = CosCredentialStore.newMap()
    query.set(asset.Tag.ALIAS, CosCredentialStore.encode(alias))
    query.set(asset.Tag.RETURN_TYPE, asset.ReturnType.ALL)
    const result = await asset.query(query)
    if (!result || result.length === 0) {
      return null
    }
    const secret = result[0].get(asset.Tag.SECRET)
    if (secret instanceof Uint8Array) {
      return CosCredentialStore.decode(secret)
    }
    return null
  }

  private static async removeOne(alias: string): Promise<void> {
    const query: asset.AssetMap = CosCredentialStore.newMap()
    query.set(asset.Tag.ALIAS, CosCredentialStore.encode(alias))
    try {
      await asset.remove(query)
    } catch (error) {
      // 不存在时忽略
    }
  }

  // 保存一对密钥（先清后写，保证幂等）；全部成功返回 true
  static async save(secretId: string, secretKey: string): Promise<boolean> {
    try {
      await CosCredentialStore.removeOne(CosCredentialStore.ALIAS_ID)
      await CosCredentialStore.removeOne(CosCredentialStore.ALIAS_KEY)
      await CosCredentialStore.addOne(CosCredentialStore.ALIAS_ID, secretId)
      await CosCredentialStore.addOne(CosCredentialStore.ALIAS_KEY, secretKey)
      return true
    } catch (error) {
      Logger.error('[CosCredentialStore] 保存密钥失败: ' + JSON.stringify(error))
      return false
    }
  }

  // 读取密钥；任一项缺失返回 null
  static async load(): Promise<CosCredentials | null> {
    try {
      const secretId = await CosCredentialStore.queryOne(CosCredentialStore.ALIAS_ID)
      const secretKey = await CosCredentialStore.queryOne(CosCredentialStore.ALIAS_KEY)
      if (secretId === null || secretKey === null) {
        return null
      }
      return { secretId: secretId, secretKey: secretKey }
    } catch (error) {
      Logger.error('[CosCredentialStore] 读取密钥失败: ' + JSON.stringify(error))
      return null
    }
  }

  // 清除密钥（重置配置/退出云存储时调用）
  static async clear(): Promise<void> {
    await CosCredentialStore.removeOne(CosCredentialStore.ALIAS_ID)
    await CosCredentialStore.removeOne(CosCredentialStore.ALIAS_KEY)
  }
}
