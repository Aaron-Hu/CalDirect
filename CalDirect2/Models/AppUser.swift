//
//  AppUser.swift
//  CalDirect2
//
//  用户模型 - KOL 信息
//

import Foundation

struct AppUser: Codable, Identifiable {
    let id: String
    let email: String?
    let displayName: String?
    let appleUserId: String
    let subscriptionTier: SubscriptionTier
    let isActive: Bool
    let createdAt: Date
    let updatedAt: Date

    enum SubscriptionTier: String, Codable {
        case free = "free"
        case premium = "premium"
        case lifetime = "lifetime"
    }

    // 是否可以创建新日程 (免费用户限制数量)
    var canCreateSchedule: Bool {
        switch subscriptionTier {
        case .free:
            return true // 具体数量限制由服务端控制
        case .premium, .lifetime:
            return true
        }
    }

    // 获取日历分享链接
    var calendarShareURL: String {
        return "https://caldirect.com/\(id)"
    }

    // UI 测试用的模拟用户
    static let mockUser = AppUser(
        id: "mock-user-id",
        email: "test@example.com",
        displayName: "测试用户",
        appleUserId: "test-apple-id",
        subscriptionTier: .premium,
        isActive: true,
        createdAt: Date(),
        updatedAt: Date()
    )
}

// 用户创建请求
struct CreateUserRequest: Codable {
    let appleUserId: String
    let email: String?
    let displayName: String?
}

// 用户更新请求
struct UpdateUserRequest: Codable {
    let displayName: String?
    let subscriptionTier: AppUser.SubscriptionTier?
}
