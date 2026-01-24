//
//  ChannelService.swift
//  CalDirect2
//
//  频道管理服务
//

import Foundation
import Supabase

@MainActor
class ChannelService: ObservableObject {
    @Published var channels: [Channel] = []
    @Published var isLoading = false
    @Published var error: Error?
    @Published var selectedChannel: Channel?

    private let supabase: SupabaseClient

    init() {
        // 配置 Supabase 客户端选项
        // 启用新的 session 行为以避免未来 API 变更导致的破坏性更改
        self.supabase = SupabaseClient(
            supabaseURL: AppConfig.supabaseURL,
            supabaseKey: AppConfig.supabaseAnonKey,
            options: .init(
                auth: .init(
                    emitLocalSessionAsInitialSession: true
                )
            )
        )

        // UI 测试：加载测试数据
        loadMockData()
    }

    // MARK: - 测试数据

    private func loadMockData() {
        channels = [
            Channel(
                id: "1",
                userId: "mock-user-id",
                name: "直播日程",
                description: "每周三、周六晚 8 点直播",
                icon: "live.photo",
                color: "#FF3B30",
                isActive: true,
                subscriberCount: 328,
                activeSubscriberCount: 256,
                createdAt: Date(),
                updatedAt: Date()
            ),
            Channel(
                id: "2",
                userId: "mock-user-id",
                name: "视频更新",
                description: "每周一、周四发布新视频",
                icon: "video",
                color: "#5856D6",
                isActive: true,
                subscriberCount: 512,
                activeSubscriberCount: 408,
                createdAt: Date(),
                updatedAt: Date()
            ),
            Channel(
                id: "3",
                userId: "mock-user-id",
                name: "活动预告",
                description: "粉丝见面会、商务活动等",
                icon: "star.fill",
                color: "#FF9500",
                isActive: true,
                subscriberCount: 408,
                activeSubscriberCount: 312,
                createdAt: Date(),
                updatedAt: Date()
            )
        ]
        selectedChannel = channels.first
    }

    // MARK: - 获取频道列表

    func fetchChannels(userId: String) async throws {
        isLoading = true
        defer { isLoading = false }

        let dateFormatter = ISO8601DateFormatter()
        dateFormatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]

        let response: [ChannelRecord] = try await supabase.database
            .from(AppConfig.Tables.channels)
            .select()
            .eq("user_id", value: userId)
            .order("created_at", ascending: false)
            .execute()
            .value

        channels = response.map { record in
            Channel(
                id: record.id,
                userId: record.user_id,
                name: record.name,
                description: record.description,
                icon: record.icon,
                color: record.color,
                isActive: record.is_active,
                subscriberCount: record.subscriber_count ?? 0,
                activeSubscriberCount: record.active_subscriber_count ?? 0,
                createdAt: dateFormatter.date(from: record.created_at) ?? Date(),
                updatedAt: dateFormatter.date(from: record.updated_at) ?? Date()
            )
        }

        // 自动选中第一个频道
        if selectedChannel == nil, let first = channels.first {
            selectedChannel = first
        }
    }

    // MARK: - 创建频道

    func createChannel(userId: String, request: CreateChannelRequest) async throws -> Channel {
        isLoading = true
        defer { isLoading = false }

        let dateFormatter = ISO8601DateFormatter()
        dateFormatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]

        let record = ChannelRecord(
            id: UUID().uuidString,
            user_id: userId,
            name: request.name,
            description: request.description,
            icon: request.icon,
            color: request.color,
            is_active: true,
            subscriber_count: 0,
            active_subscriber_count: 0,
            created_at: dateFormatter.string(from: Date()),
            updated_at: dateFormatter.string(from: Date())
        )

        let response: [ChannelRecord] = try await supabase.database
            .from(AppConfig.Tables.channels)
            .insert(record)
            .select()
            .execute()
            .value

        guard let createdRecord = response.first else {
            throw NetworkError.userNotFound
        }

        let newChannel = Channel(
            id: createdRecord.id,
            userId: createdRecord.user_id,
            name: createdRecord.name,
            description: createdRecord.description,
            icon: createdRecord.icon,
            color: createdRecord.color,
            isActive: createdRecord.is_active,
            subscriberCount: createdRecord.subscriber_count ?? 0,
            activeSubscriberCount: createdRecord.active_subscriber_count ?? 0,
            createdAt: dateFormatter.date(from: createdRecord.created_at) ?? Date(),
            updatedAt: dateFormatter.date(from: createdRecord.updated_at) ?? Date()
        )

        channels.append(newChannel)
        return newChannel
    }

    // MARK: - 更新频道

    func updateChannel(channelId: String, request: UpdateChannelRequest) async throws -> Channel {
        isLoading = true
        defer { isLoading = false }

        let dateFormatter = ISO8601DateFormatter()

        // 获取现有记录
        let existing: [ChannelRecord] = try await supabase.database
            .from(AppConfig.Tables.channels)
            .select()
            .eq("id", value: channelId)
            .execute()
            .value

        guard let existingRecord = existing.first else {
            throw NetworkError.userNotFound
        }

        // 创建更新记录
        let updatedRecord = ChannelRecord(
            id: existingRecord.id,
            user_id: existingRecord.user_id,
            name: request.name ?? existingRecord.name,
            description: request.description ?? existingRecord.description,
            icon: request.icon ?? existingRecord.icon,
            color: request.color ?? existingRecord.color,
            is_active: request.isActive ?? existingRecord.is_active,
            subscriber_count: existingRecord.subscriber_count,
            active_subscriber_count: existingRecord.active_subscriber_count,
            created_at: existingRecord.created_at,
            updated_at: dateFormatter.string(from: Date())
        )

        let response: [ChannelRecord] = try await supabase.database
            .from(AppConfig.Tables.channels)
            .update(updatedRecord)
            .eq("id", value: channelId)
            .select()
            .execute()
            .value

        guard let resultRecord = response.first else {
            throw NetworkError.userNotFound
        }

        let updatedChannel = Channel(
            id: resultRecord.id,
            userId: resultRecord.user_id,
            name: resultRecord.name,
            description: resultRecord.description,
            icon: resultRecord.icon,
            color: resultRecord.color,
            isActive: resultRecord.is_active,
            subscriberCount: resultRecord.subscriber_count ?? 0,
            activeSubscriberCount: resultRecord.active_subscriber_count ?? 0,
            createdAt: dateFormatter.date(from: resultRecord.created_at) ?? Date(),
            updatedAt: dateFormatter.date(from: resultRecord.updated_at) ?? Date()
        )

        if let index = channels.firstIndex(where: { $0.id == channelId }) {
            channels[index] = updatedChannel
        }

        if selectedChannel?.id == channelId {
            selectedChannel = updatedChannel
        }

        return updatedChannel
    }

    // MARK: - 删除频道

    func deleteChannel(channelId: String) async throws {
        isLoading = true
        defer { isLoading = false }

        try await supabase.database
            .from(AppConfig.Tables.channels)
            .delete()
            .eq("id", value: channelId)
            .execute()

        channels.removeAll { $0.id == channelId }

        if selectedChannel?.id == channelId {
            selectedChannel = channels.first
        }
    }

    // MARK: - 选择频道

    func selectChannel(_ channel: Channel) {
        selectedChannel = channel
    }

    // MARK: - 计算属性

    var activeChannels: [Channel] {
        channels.filter { $0.isActive }
    }
}

// MARK: - Channel Record for Supabase
struct ChannelRecord: Codable {
    let id: String
    let user_id: String
    let name: String
    let description: String?
    let icon: String
    let color: String
    let is_active: Bool
    let subscriber_count: Int?
    let active_subscriber_count: Int?
    let created_at: String
    let updated_at: String
}
