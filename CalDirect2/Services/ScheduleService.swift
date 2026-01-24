//
//  ScheduleService.swift
//  CalDirect2
//
//  日程管理服务 - Supabase 集成
//

import Foundation
import Supabase

// MARK: - Network Errors
enum NetworkError: LocalizedError {
    case decodingError(Error)
    case userNotFound
    case encodingError
    case networkError(String)

    var errorDescription: String? {
        switch self {
        case .decodingError(let error):
            return "数据解析失败: \(error.localizedDescription)"
        case .userNotFound:
            return "用户不存在"
        case .encodingError:
            return "数据编码失败"
        case .networkError(let message):
            return "网络错误: \(message)"
        }
    }
}

@MainActor
class ScheduleService: ObservableObject {
    @Published var schedules: [Schedule] = []
    @Published var isLoading = false
    @Published var error: Error?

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

    // MARK: - 获取日程列表

    func fetchSchedules(userId: String) async throws {
        isLoading = true
        defer { isLoading = false }

        let dateFormatter = ISO8601DateFormatter()
        dateFormatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]

        let response: [ScheduleRecord] = try await supabase.database
            .from(AppConfig.Tables.schedules)
            .select()
            .eq("user_id", value: userId)
            .order("start_date", ascending: true)
            .execute()
            .value

        schedules = response.compactMap { record in
            guard let startDate = dateFormatter.date(from: record.start_date),
                  let endDate = dateFormatter.date(from: record.end_date) else {
                return nil
            }

            return Schedule(
                id: record.id,
                userId: record.user_id,
                channelId: record.channel_id,
                title: record.title,
                description: record.description,
                location: record.location,
                startDate: startDate,
                endDate: endDate,
                isAllDay: record.is_all_day,
                recurrenceRule: Schedule.RecurrenceRule(rawValue: record.recurrence_rule ?? "NONE"),
                url: record.url,
                isActive: record.is_active,
                createdAt: dateFormatter.date(from: record.created_at) ?? Date(),
                updatedAt: dateFormatter.date(from: record.updated_at) ?? Date()
            )
        }
    }

    // MARK: - 创建日程

    func createSchedule(userId: String, request: CreateScheduleRequest) async throws -> Schedule {
        isLoading = true
        defer { isLoading = false }

        let dateFormatter = ISO8601DateFormatter()
        dateFormatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]

        let record = ScheduleRecord(
            id: UUID().uuidString,
            user_id: userId,
            channel_id: request.channelId,
            title: request.title,
            description: request.description,
            location: request.location,
            start_date: dateFormatter.string(from: request.startDate),
            end_date: dateFormatter.string(from: request.endDate),
            is_all_day: request.isAllDay,
            recurrence_rule: request.recurrenceRule?.rawValue,
            url: request.url,
            is_active: true,
            created_at: dateFormatter.string(from: Date()),
            updated_at: dateFormatter.string(from: Date())
        )

        let response: [ScheduleRecord] = try await supabase.database
            .from(AppConfig.Tables.schedules)
            .insert(record)
            .select()
            .execute()
            .value

        guard let createdRecord = response.first,
              let startDate = dateFormatter.date(from: createdRecord.start_date),
              let endDate = dateFormatter.date(from: createdRecord.end_date) else {
            throw NetworkError.decodingError(NSError(domain: "ScheduleService", code: -1))
        }

        let newSchedule = Schedule(
            id: createdRecord.id,
            userId: createdRecord.user_id,
            channelId: createdRecord.channel_id,
            title: createdRecord.title,
            description: createdRecord.description,
            location: createdRecord.location,
            startDate: startDate,
            endDate: endDate,
            isAllDay: createdRecord.is_all_day,
            recurrenceRule: Schedule.RecurrenceRule(rawValue: createdRecord.recurrence_rule ?? "NONE"),
            url: createdRecord.url,
            isActive: createdRecord.is_active,
            createdAt: dateFormatter.date(from: createdRecord.created_at) ?? Date(),
            updatedAt: dateFormatter.date(from: createdRecord.updated_at) ?? Date()
        )

        schedules.append(newSchedule)
        return newSchedule
    }

    // MARK: - 更新日程

    func updateSchedule(scheduleId: String, request: UpdateScheduleRequest) async throws -> Schedule {
        isLoading = true
        defer { isLoading = false }

        let dateFormatter = ISO8601DateFormatter()
        dateFormatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]

        // 首先获取现有记录
        let existing: [ScheduleRecord] = try await supabase.database
            .from(AppConfig.Tables.schedules)
            .select()
            .eq("id", value: scheduleId)
            .execute()
            .value

        guard let existingRecord = existing.first else {
            throw NetworkError.userNotFound
        }

        // 创建更新记录，只更新提供的字段
        let updatedRecord = ScheduleRecord(
            id: existingRecord.id,
            user_id: existingRecord.user_id,
            channel_id: existingRecord.channel_id,
            title: request.title ?? existingRecord.title,
            description: request.description ?? existingRecord.description,
            location: request.location ?? existingRecord.location,
            start_date: request.startDate.map { dateFormatter.string(from: $0) } ?? existingRecord.start_date,
            end_date: request.endDate.map { dateFormatter.string(from: $0) } ?? existingRecord.end_date,
            is_all_day: request.isAllDay ?? existingRecord.is_all_day,
            recurrence_rule: request.recurrenceRule?.rawValue ?? existingRecord.recurrence_rule,
            url: request.url ?? existingRecord.url,
            is_active: request.isActive ?? existingRecord.is_active,
            created_at: existingRecord.created_at,
            updated_at: dateFormatter.string(from: Date())
        )

        let response: [ScheduleRecord] = try await supabase.database
            .from(AppConfig.Tables.schedules)
            .update(updatedRecord)
            .eq("id", value: scheduleId)
            .select()
            .execute()
            .value

        guard let resultRecord = response.first,
              let startDate = dateFormatter.date(from: resultRecord.start_date),
              let endDate = dateFormatter.date(from: resultRecord.end_date) else {
            throw NetworkError.userNotFound
        }

        let updatedSchedule = Schedule(
            id: resultRecord.id,
            userId: resultRecord.user_id,
            channelId: resultRecord.channel_id,
            title: resultRecord.title,
            description: resultRecord.description,
            location: resultRecord.location,
            startDate: startDate,
            endDate: endDate,
            isAllDay: resultRecord.is_all_day,
            recurrenceRule: Schedule.RecurrenceRule(rawValue: resultRecord.recurrence_rule ?? "NONE"),
            url: resultRecord.url,
            isActive: resultRecord.is_active,
            createdAt: dateFormatter.date(from: resultRecord.created_at) ?? Date(),
            updatedAt: dateFormatter.date(from: resultRecord.updated_at) ?? Date()
        )

        if let index = schedules.firstIndex(where: { $0.id == scheduleId }) {
            schedules[index] = updatedSchedule
        }

        return updatedSchedule
    }

    // MARK: - 删除日程

    func deleteSchedule(scheduleId: String) async throws {
        isLoading = true
        defer { isLoading = false }

        try await supabase.database
            .from(AppConfig.Tables.schedules)
            .delete()
            .eq("id", value: scheduleId)
            .execute()

        schedules.removeAll { $0.id == scheduleId }
    }

    // MARK: - 批量操作

    func toggleScheduleActive(scheduleId: String) async throws {
        guard let schedule = schedules.first(where: { $0.id == scheduleId }) else {
            throw NetworkError.userNotFound
        }
        let request: UpdateScheduleRequest = UpdateScheduleRequest(
            title: nil,
            description: nil,
            location: nil,
            startDate: nil,
            endDate: nil,
            isAllDay: nil,
            recurrenceRule: nil,
            url: nil,
            isActive: !schedule.isActive
        )
        try await updateSchedule(scheduleId: scheduleId, request: request)
    }

    func deleteMultipleSchedules(scheduleIds: [String]) async throws {
        for id in scheduleIds {
            try await deleteSchedule(scheduleId: id)
        }
    }

    // MARK: - 过滤和排序

    var activeSchedules: [Schedule] {
        schedules.filter { $0.isActive }
    }

    var upcomingSchedules: [Schedule] {
        activeSchedules
            .filter { $0.startDate > Date() }
            .sorted { $0.startDate < $1.startDate }
    }

    var pastSchedules: [Schedule] {
        activeSchedules
            .filter { $0.endDate < Date() }
            .sorted { $0.startDate > $1.startDate }
    }
}

// MARK: - Schedule Record for Supabase
struct ScheduleRecord: Codable {
    let id: String
    let user_id: String
    let channel_id: String
    let title: String
    let description: String?
    let location: String?
    let start_date: String
    let end_date: String
    let is_all_day: Bool
    let recurrence_rule: String?
    let url: String?
    let is_active: Bool
    let created_at: String
    let updated_at: String
}
