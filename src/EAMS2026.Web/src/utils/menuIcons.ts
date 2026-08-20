import type { Component } from 'vue'
import {
  Odometer, Setting, OfficeBuilding, User, Avatar, Key, Lock, Notebook,
  Document, Monitor, Calendar, CollectionTag, Tickets, Clock, Sunny, Coin,
  Link, Tools, DataAnalysis, List, Memo, Printer, Edit, Upload, Search,
  CircleCheck, TrendCharts, Message, Promotion, Menu as MenuIcon
} from '@element-plus/icons-vue'

/**
 * 菜单图标映射（图标名称 → Element Plus 图标组件）。
 * 与 sys_permissions.icon 存储值对应，权限管理页与动态菜单共用，保证一致性。
 */
export const iconComponents: Record<string, Component> = {
  Odometer, Setting, OfficeBuilding, User, Avatar, Key, Lock, Notebook,
  Document, Monitor, Calendar, CollectionTag, Tickets, Clock, Sunny, Coin,
  Link, Tools, DataAnalysis, List, Memo, Printer, Edit, Upload, Search,
  CircleCheck, TrendCharts, Message, Promotion
}

/** 可选图标名称列表（供权限管理页下拉选择） */
export const iconNames: string[] = Object.keys(iconComponents)

/** 根据名称取图标组件；未知名称回退为默认图标（或 null 表示无图标） */
export function iconOf(name?: string | null): Component | null {
  if (!name) return null
  return iconComponents[name] ?? MenuIcon
}
