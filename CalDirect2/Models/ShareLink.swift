//
//  ShareLink.swift
//  CalDirect2
//
//  分享链接模型
//

import Foundation

struct ShareLink: Codable, Identifiable {
    let id: String
    let userId: String
    let kolId: String
    let isActive: Bool
    let accessCount: Int
    let createdAt: Date
    let expiresAt: Date?

    // 完整的日历订阅链接
    var calendarURL: String {
        return "https://caldirect.com/\(kolId).ics"
    }

    // H5 预览页面链接
    var previewURL: String {
        return "https://caldirect.com/\(kolId)"
    }

    // 分享文本
    var shareText: String {
        return "订阅我的日程，不错过任何更新：\(previewURL)"
    }
}

// 分享统计
struct ShareStats: Codable {
    let totalViews: Int
    let totalSubscriptions: Int
    let recentViews: Int  // 最近7天
    let recentSubscriptions: Int
}
