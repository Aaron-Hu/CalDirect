//
//  ScheduleEditView.swift
//  CalDirect2
//
//  日程编辑/创建视图
//

import SwiftUI

enum EditMode {
    case create
    case edit(Schedule)
}

struct ScheduleEditView: View {
    let mode: EditMode
    let onSave: (Result<Schedule, Error>) -> Void

    @Environment(\.dismiss) private var dismiss

    @State private var title: String
    @State private var scheduleDescription: String
    @State private var location: String
    @State private var startDate: Date
    @State private var endDate: Date
    @State private var isAllDay: Bool
    @State private var recurrenceRule: Schedule.RecurrenceRule?
    @State private var url: String
    @State private var isActive: Bool

    @State private var showingDatePicker = false
    @State private var showingRecurrencePicker = false
    @State private var showingAlert = false
    @State private var alertMessage = ""

    @MainActor private let scheduleService = ScheduleService()

    init(mode: EditMode, onSave: @escaping (Result<Schedule, Error>) -> Void) {
        self.mode = mode
        self.onSave = onSave

        switch mode {
        case .create:
            _title = State(initialValue: "")
            _scheduleDescription = State(initialValue: "")
            _location = State(initialValue: "")
            _startDate = State(initialValue: Date())
            _endDate = State(initialValue: Date().addingTimeInterval(3600))
            _isAllDay = State(initialValue: false)
            _recurrenceRule = State(initialValue: nil)
            _url = State(initialValue: "")
            _isActive = State(initialValue: true)
        case .edit(let schedule):
            _title = State(initialValue: schedule.title)
            _scheduleDescription = State(initialValue: schedule.description ?? "")
            _location = State(initialValue: schedule.location ?? "")
            _startDate = State(initialValue: schedule.startDate)
            _endDate = State(initialValue: schedule.endDate)
            _isAllDay = State(initialValue: schedule.isAllDay)
            _recurrenceRule = State(initialValue: schedule.recurrenceRule)
            _url = State(initialValue: schedule.url ?? "")
            _isActive = State(initialValue: schedule.isActive)
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                titleSection
                dateTimeSection
                repeatSection
                additionalSection
                optionsSection
            }
            .navigationTitle(navTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("取消") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("保存") {
                        saveSchedule()
                    }
                    .disabled(title.isEmpty)
                }
            }
            .alert("提示", isPresented: $showingAlert) {
                Button("确定", role: .cancel) { }
            } message: {
                Text(alertMessage)
            }
        }
    }

    private var navTitle: String {
        switch mode {
        case .create: return "新建日程"
        case .edit: return "编辑日程"
        }
    }

    // MARK: - 表单区域

    private var titleSection: some View {
        Section {
            TextField("日程标题", text: $title)
        } header: {
            Text("标题")
        }
    }

    private var dateTimeSection: some View {
        Section {
            Toggle("全天", isOn: $isAllDay)

            DatePicker("开始时间", selection: $startDate, displayedComponents: displayedComponents)
            DatePicker("结束时间", selection: $endDate, displayedComponents: displayedComponents)
        } header: {
            Text("时间")
        } footer: {
            if endDate <= startDate {
                Text("结束时间必须晚于开始时间")
                    .foregroundColor(.red)
            }
        }
    }

    private var repeatSection: some View {
        Section {
            Button {
                showingRecurrencePicker = true
            } label: {
                HStack {
                    Text("重复")
                        .foregroundColor(.primary)
                    Spacer()
                    Text(recurrenceText)
                        .foregroundColor(.secondary)
                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
    }

    private var additionalSection: some View {
        Section {
            TextField("地点", text: $location)
            TextField("链接", text: $url)
                .keyboardType(.URL)
                .autocapitalization(.none)
            TextField("备注", text: $scheduleDescription, axis: .vertical)
                .lineLimit(3...6)
        } header: {
            Text("详情")
        }
    }

    private var optionsSection: some View {
        Section {
            if case .edit = mode {
                Toggle("启用", isOn: $isActive)
            }
        } header: {
            Text("选项")
        }
    }

    // MARK: - 计算属性

    private var displayedComponents: DatePickerComponents {
        isAllDay ? [.date] : [.date, .hourAndMinute]
    }

    private var recurrenceText: String {
        guard let rule = recurrenceRule, rule != .noRepeat else {
            return "不重复"
        }
        switch rule {
        case .daily: return "每天"
        case .weekly: return "每周"
        case .monthly: return "每月"
        case .yearly: return "每年"
        case .noRepeat: return "不重复"
        }
    }

    // MARK: - 方法

    private func saveSchedule() {
        guard endDate > startDate else {
            alertMessage = "结束时间必须晚于开始时间"
            showingAlert = true
            return
        }

        Task {
            do {
                switch mode {
                case .create:
                    // TODO: 获取当前用户 ID 和频道 ID
                    let userId = "mock-user-id"
                    let channelId = "mock-channel-id"
                    let request = CreateScheduleRequest(
                        channelId: channelId,
                        title: title,
                        description: scheduleDescription.isEmpty ? nil : scheduleDescription,
                        location: location.isEmpty ? nil : location,
                        startDate: startDate,
                        endDate: endDate,
                        isAllDay: isAllDay,
                        recurrenceRule: recurrenceRule,
                        url: url.isEmpty ? nil : url
                    )
                    let schedule = try await scheduleService.createSchedule(userId: userId, request: request)
                    onSave(.success(schedule))
                    dismiss()

                case .edit(let schedule):
                    var request = UpdateScheduleRequest(
                        title: title,
                        description: scheduleDescription.isEmpty ? nil : scheduleDescription,
                        location: location.isEmpty ? nil : location,
                        startDate: startDate,
                        endDate: endDate,
                        isAllDay: isAllDay,
                        recurrenceRule: recurrenceRule,
                        url: url.isEmpty ? nil : url,
                        isActive: isActive
                    )
                    let updated = try await scheduleService.updateSchedule(scheduleId: schedule.id, request: request)
                    onSave(.success(updated))
                    dismiss()
                }
            } catch {
                onSave(.failure(error))
            }
        }
    }
}

#Preview {
    ScheduleEditView(mode: .create) { _ in }
}
