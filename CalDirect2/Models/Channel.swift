//
//  Channel.swift
//  CalDirect2
//
//  日历频道模型
//

import Foundation

struct Channel: Identifiable, Codable, Equatable, Hashable {
    let id: String
    let userId: String
    var name: String
    var description: String?
    var icon: String // SF Symbol name
    var color: String // Hex color
    var isActive: Bool
    var subscriberCount: Int
    var activeSubscriberCount: Int
    var createdAt: Date
    var updatedAt: Date

    // 预设图标选项
    static let availableIcons = [
        "calendar",
        "video",
        "live.photo",
        "star.fill",
        "heart.fill",
        "bell.fill",
        "mic.fill",
        "camera.fill",
        "film.fill",
        "music.note",
        "gamecontroller.fill",
        "book.fill",
        "newspaper.fill",
        "airplane.circle.fill",
        "cart.fill",
        "tag.fill"
    ]

    // 预设颜色选项
    static let availableColors: [(name: String, hex: String)] = [
        ("蓝色", "#007AFF"),
        ("紫色", "#5856D6"),
        ("粉色", "#FF2D55"),
        ("红色", "#FF3B30"),
        ("橙色", "#FF9500"),
        ("黄色", "#FFCC00"),
        ("绿色", "#34C759"),
        ("青色", "#5AC8FA"),
        ("靛蓝", "#5856D6"),
        ("灰色", "#8E8E93")
    ]

    var colorValue: Color {
        Color(hex: color)
    }

    var shareURL: String {
        "\(AppConfig.baseURL)/c/\(id)"
    }

    var icsURL: String {
        "\(AppConfig.baseURL)/c/\(id).ics"
    }
}

// 创建频道请求
struct CreateChannelRequest: Codable {
    let name: String
    let description: String?
    let icon: String
    let color: String
}

// 更新频道请求
struct UpdateChannelRequest: Codable {
    let name: String?
    let description: String?
    let icon: String?
    let color: String?
    let isActive: Bool?
}

// 国家统计数据
struct CountryStat: Codable {
    let country: String
    let count: Int
}

// 频道统计数据
struct ChannelStats: Codable {
    let channelId: String
    let totalSubscribers: Int
    let activeSubscribers: Int
    let totalViews: Int
    let newSubscribersThisWeek: Int
    let newSubscribersThisMonth: Int
    let topCountries: [CountryStat]
}

// SwiftUI Color 扩展
import SwiftUI

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }

        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue:  Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}
