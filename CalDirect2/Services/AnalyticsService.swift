//
//  AnalyticsService.swift
//  CalDirect2
//
//  数据统计服务
//

import Foundation
import Supabase

@MainActor
class AnalyticsService: ObservableObject {
    @Published var isLoading = false
    @Published var error: Error?

    // 总体统计数据
    @Published var totalSubscribers: Int = 0
    @Published var activeSubscribers: Int = 0
    @Published var totalViews: Int = 0
    @Published var newSubscribersThisWeek: Int = 0
    @Published var newSubscribersThisMonth: Int = 0

    // 频道统计数据
    @Published var channelStats: [ChannelStats] = []

    // 订阅趋势数据
    @Published var subscriptionTrend: [TrendDataPoint] = []

    private let supabase: SupabaseClient

    init() {
        // 配置 Supabase 客户端选项，启用新的 session 行为
        self.supabase = SupabaseClient(
            supabaseURL: AppConfig.supabaseURL,
            supabaseKey: AppConfig.supabaseAnonKey,
            options: .init(
                auth: .init(
                    emitLocalSessionAsInitialSession: true
                )
            )
        )
    }

    // MARK: - 获取用户总体统计

    func fetchUserStats(userId: String) async throws {
        isLoading = true
        defer { isLoading = false }

        // 模拟数据 - 实际应从数据库获取
        totalSubscribers = 1248
        activeSubscribers = 892
        totalViews = 15670
        newSubscribersThisWeek = 48
        newSubscribersThisMonth = 186
    }

    // MARK: - 获取频道统计

    func fetchChannelStats(channelIds: [String]) async throws {
        isLoading = true
        defer { isLoading = false }

        // 模拟数据 - 实际应从数据库获取
        channelStats = channelIds.enumerated().map { index, id in
            ChannelStats(
                channelId: id,
                totalSubscribers: Int.random(in: 100...500),
                activeSubscribers: Int.random(in: 50...400),
                totalViews: Int.random(in: 500...5000),
                newSubscribersThisWeek: Int.random(in: 5...50),
                newSubscribersThisMonth: Int.random(in: 20...150),
                topCountries: [
                    CountryStat(country: "中国", count: Int.random(in: 50...200)),
                    CountryStat(country: "美国", count: Int.random(in: 20...100)),
                    CountryStat(country: "日本", count: Int.random(in: 10...80))
                ]
            )
        }
    }

    // MARK: - 获取订阅趋势

    func fetchSubscriptionTrend(channelId: String?, days: Int = 30) async throws {
        isLoading = true
        defer { isLoading = false }

        // 模拟数据 - 生成过去 30 天的趋势
        var trend: [TrendDataPoint] = []
        let calendar = Calendar.current

        for i in 0..<days {
            if let date = calendar.date(byAdding: .day, value: -i, to: Date()) {
                trend.append(TrendDataPoint(
                    date: date,
                    subscribers: Int.random(in: 10...100),
                    unsubscribers: Int.random(in: 0...10)
                ))
            }
        }

        subscriptionTrend = trend.reversed()
    }
}

// MARK: - 数据模型

struct TrendDataPoint: Identifiable, Codable {
    let id = UUID()
    let date: Date
    let subscribers: Int
    let unsubscribers: Int

    var netChange: Int {
        subscribers - unsubscribers
    }
}
