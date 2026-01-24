//
//  Schedule.swift
//  CalDirect2
//
//  日程模型 - 符合 iCalendar (RFC 5545) 标准
//

import Foundation

struct Schedule: Identifiable, Codable, Equatable {
    let id: String
    let userId: String
    let channelId: String // 所属频道
    var title: String
    var description: String?
    var location: String?
    var startDate: Date
    var endDate: Date
    var isAllDay: Bool
    var recurrenceRule: RecurrenceRule?
    var url: String?
    var isActive: Bool
    var createdAt: Date
    var updatedAt: Date

    // 重复规则
    enum RecurrenceRule: String, Codable {
        case daily = "DAILY"
        case weekly = "WEEKLY"
        case monthly = "MONTHLY"
        case yearly = "YEARLY"
        case noRepeat = "NONE"
    }

    // 验证日期有效性
    var isValid: Bool {
        return endDate > startDate
    }

    // 格式化为 iCalendar 格式
    var icsFormat: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyyMMdd'T'HHmmss'Z'"
        formatter.timeZone = TimeZone(secondsFromGMT: 0)

        var result = """
        BEGIN:VEVENT
        UID:\(id)
        DTSTART:\(formatter.string(from: startDate))
        DTEND:\(formatter.string(from: endDate))
        SUMMARY:\(title)
        """

        if let description = description {
            result += "DESCRIPTION:\(description)\n"
        }

        if let location = location {
            result += "LOCATION:\(location)\n"
        }

        if let url = url {
            result += "URL:\(url)\n"
        }

        if let recurrence = recurrenceRule, recurrence != .noRepeat {
            result += "RRULE:FREQ=\(recurrence.rawValue)\n"
        }

        result += "END:VEVENT"
        return result
    }
}

// 创建日程请求
struct CreateScheduleRequest: Codable {
    let channelId: String // 所属频道
    let title: String
    let description: String?
    let location: String?
    let startDate: Date
    let endDate: Date
    let isAllDay: Bool
    let recurrenceRule: Schedule.RecurrenceRule?
    let url: String?
}

// 更新日程请求
struct UpdateScheduleRequest: Codable {
    let title: String?
    let description: String?
    let location: String?
    let startDate: Date?
    let endDate: Date?
    let isAllDay: Bool?
    let recurrenceRule: Schedule.RecurrenceRule?
    let url: String?
    let isActive: Bool?
}
