//
//  AppConfig.swift
//  CalDirect2
//
//  应用配置
//

import Foundation

enum AppConfig {
    // Supabase 配置 - 请在 Supabase 控制台获取
    // UI 测试期间使用模拟 URL，正式环境请替换为真实值
    static let supabaseURL = URL(string: "https://mock.supabase.co")!
    static let supabaseAnonKey = "mock-anon-key-for-ui-testing"

    // Cloudflare 配置
    static let baseURL = "https://caldirect.com"

    // RevenueCat 配置 - 请在 RevenueCat 控制台获取
    static let revenueCatAPIKey = "YOUR_REVENUECAT_API_KEY"

    // 应用配置
    static let appGroupID = "group.com.caldirect.app"

    // 免费用户限制
    static let freeScheduleLimit = 10
    static let freeUserScheduleHistoryDays = 30

    // 缓存配置
    static let scheduleCacheDuration: TimeInterval = 3600 // 1小时

    // 数据库表名
    enum Tables {
        static let profiles = "profiles"
        static let channels = "channels"
        static let schedules = "schedules"
        static let subscriptions = "subscriptions"
    }
}
