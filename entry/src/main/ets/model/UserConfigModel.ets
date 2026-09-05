/**
 * 用户配置领域模型（持久化层）
 * 扩展性良好的配置结构，支持后续备份功能
 */

import { TimeUtils } from '../common/utils/TimeUtils';
import { Tag } from './TagModel';
import { Mood } from './RecordModel';

// 记录模板（更新计划三期：预设常用记录，一键填充）
export interface RecordTemplate {
  id: string;               // 模板唯一标识
  name: string;             // 模板名称
  content: string;          // 模板内容
}

// 云存储配置（图片存储优化 M2：腾讯云 COS；App 不内置任何密钥，用户设置页自填防泄露）
export interface CosConfig {
  region: string;       // 地域，如 'ap-guangzhou'
  bucket: string;       // Bucket 名称，如 'xxx-1250000000'（必须含 APPID 后缀）
  secretId: string;     // SecretId（用户自填）
  secretKey: string;    // SecretKey（用户自填；本地存储 + 首次配置风险提示）
  customDomain?: string; // 自定义访问域名（可选，如 'images.example.com'；中国大陆 bucket 建议配置，签名 host 与之对齐；缺省用 {bucket}.cos.{region}.myqcloud.com）
  dedupeUpload?: boolean; // 上传前去重（可选，默认 true：云端已有对象则不重复上传，省流量）
  deleteOriginalAfterUpload?: boolean; // 上传后删除本地原图副本（可选，默认 true：云端已存原图后清理 pending，省空间；关闭则本地保留双保险）
  compressMode?: string;   // 压缩档位（可选，'high'|'balanced'|'compact'，默认 'balanced'：均衡）
  enabled?: boolean;      // 云存储总开关（可选，默认 true：关闭时暂停全部上传/下载，配置保留）
  useHttps?: boolean;   // 是否 HTTPS，默认 true
}

// 云备份配置
export interface CloudBackupConfig {
  enabled: boolean;
  provider: string; // 'huawei' | 'custom' | 'cos' | 'obs'
  syncInterval: number;
}

// 用户基本信息（持久化层）
export interface UserProfile {
  name: string;
  birthDate: string;
  gender: string; // 'male' | 'female' | 'other' | ''
  avatar: string;
  signature?: string; // 签名/座右铭（可选，更新计划一期）
}

// 应用设置
export interface AppSettings {
  theme: string; // 'light' | 'dark' | 'auto'
  themeColor?: string; // 主题主色（可选，hex；缺省走默认蓝，主题配色功能）
  language: string; // 'zh-CN' | 'en-US'
  showTimeDetails: boolean;
  enableNotifications: boolean;
  timeFormat: string; // 'standard' | 'compact'
  // HomePage 模式设置
  isAccumulatedMode: boolean; // true: 累计模式, false: 非累计模式
  isRemainingMode: boolean; // true: 剩余模式, false: 已存活模式
  targetAge: number; // 目标年龄
  // 自定义标签
  customTags: Tag[]; // 用户自定义的标签列表
  fontSize?: string; // 'small' | 'medium' | 'large'（可选，默认 'medium'，更新计划一期）
  customMoods?: Mood[]; // 用户自定义的心情列表（可选，更新计划二期）
  privacyMode?: boolean; // 隐私模式（可选，默认 false，更新计划三期：隐藏首页出生日期等敏感信息）
  recordTemplates?: RecordTemplate[]; // 记录模板列表（可选，更新计划三期）
  cosConfig?: CosConfig; // 云存储配置（可选，图片存储优化 M2：本地压缩 + 云端原图）
}

// 备份配置
export interface BackupConfig {
  autoBackup: boolean;
  backupFrequency: number;
  lastBackupTime: string;
  backupPath: string;
  cloudBackup: CloudBackupConfig | null;
}

// 数据统计（持久化层）
export interface DataStatistics {
  usageDays: number;
  lastActiveTime: string;
  dataVersion: number;
}

// 元数据
export interface ConfigMetadata {
  createdAt: string;
  updatedAt: string;
  deviceId: string;
}

// 应用信息（运行时只读，由AppInfoManager管理）
export interface AppInfo {
  appName: string;
  appVersion: string;
  buildNumber: string;
  developer: string;
  website: string;
  description: string;
}

// 完整的用户配置（不再包含appInfo，由AppInfoManager单独管理）
export interface UserConfig {
  version: string;
  profile: UserProfile;
  settings: AppSettings;
  backup: BackupConfig;
  statistics: DataStatistics;
  metadata: ConfigMetadata;
}

// 默认配置工厂函数（异步版本）
export async function createDefaultConfig(): Promise<UserConfig> {
  const now = new Date().toISOString();

  const profile: UserProfile = {
    name: '',
    birthDate: '1990-01-01',
    gender: '',
    avatar: '',
    signature: ''
  };

  const settings: AppSettings = {
    theme: 'auto',            // 默认主题跟随系统（auto = 跟随系统深浅色）
    language: 'zh-CN',
    showTimeDetails: true,
    enableNotifications: false,
    timeFormat: 'standard',
    isAccumulatedMode: true,  // 默认累计模式
    isRemainingMode: false,   // 默认已存活模式
    targetAge: 80,            // 默认目标年龄80岁
    customTags: [],           // 默认无自定义标签
    fontSize: 'medium',       // 默认字体大小
    customMoods: [],          // 默认无自定义心情
    privacyMode: false,       // 默认关闭隐私模式
    recordTemplates: []       // 默认无记录模板
  };

  const backup: BackupConfig = {
    autoBackup: false,
    backupFrequency: 7,
    lastBackupTime: '',
    backupPath: '',
    cloudBackup: null
  };

  const statistics: DataStatistics = {
    usageDays: 0,
    lastActiveTime: now,
    dataVersion: 1
  };

  const metadata: ConfigMetadata = {
    createdAt: now,
    updatedAt: now,
    deviceId: ''
  };

  const config: UserConfig = {
    version: '1.0.0',  // 配置文件格式版本（与应用版本无关，当配置结构变化时才更新）
    profile: profile,
    settings: settings,
    backup: backup,
    statistics: statistics,
    metadata: metadata
  };

  return config;
}

// 默认配置工厂函数（同步版本，用于紧急情况）
export function createDefaultConfigSync(): UserConfig {
  const now = new Date().toISOString();

  const profile: UserProfile = {
    name: '',
    birthDate: '1990-01-01',
    gender: '',
    avatar: '',
    signature: ''
  };

  const settings: AppSettings = {
    theme: 'auto',            // 默认主题跟随系统（auto = 跟随系统深浅色）
    language: 'zh-CN',
    showTimeDetails: true,
    enableNotifications: false,
    timeFormat: 'standard',
    isAccumulatedMode: true,  // 默认累计模式
    isRemainingMode: false,   // 默认已存活模式
    targetAge: 80,            // 默认目标年龄80岁
    customTags: [],           // 默认无自定义标签
    fontSize: 'medium',       // 默认字体大小
    customMoods: [],          // 默认无自定义心情
    privacyMode: false,       // 默认关闭隐私模式
    recordTemplates: []       // 默认无记录模板
  };

  const backup: BackupConfig = {
    autoBackup: false,
    backupFrequency: 7,
    lastBackupTime: '',
    backupPath: '',
    cloudBackup: null
  };

  const statistics: DataStatistics = {
    usageDays: 0,
    lastActiveTime: now,
    dataVersion: 1
  };

  const metadata: ConfigMetadata = {
    createdAt: now,
    updatedAt: now,
    deviceId: ''
  };

  const config: UserConfig = {
    version: '1.0.0',  // 配置文件格式版本（与应用版本无关，当配置结构变化时才更新）
    profile: profile,
    settings: settings,
    backup: backup,
    statistics: statistics,
    metadata: metadata
  };

  return config;
}

// 配置验证函数
export function validateConfig(config: UserConfig): boolean {
  // 验证出生日期格式
  const birthDateRegex = /^\d{4}-\d{2}-\d{2}$/;
  if (!birthDateRegex.test(config.profile.birthDate)) {
    return false;
  }

  // 验证出生日期是否合理（使用UTC+8时区）
  const birthDate = TimeUtils.parseDate(config.profile.birthDate);
  const now = TimeUtils.now();
  if (birthDate.getTime() > now.getTime() || TimeUtils.getFullYear(birthDate) < 1900) {
    return false;
  }

  // 验证备份频率
  if (config.backup.backupFrequency < 1 || config.backup.backupFrequency > 365) {
    return false;
  }

  return true;
}
