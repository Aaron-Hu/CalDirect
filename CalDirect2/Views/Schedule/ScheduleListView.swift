//
//  ScheduleListView.swift
//  CalDirect2
//
//  日程列表视图
//

import SwiftUI

struct ScheduleListView: View {
    @StateObject private var scheduleService = ScheduleService()
    @State private var showingAddSheet = false
    @State private var selectedSchedule: Schedule?
    @State private var showingDeleteAlert = false

    var body: some View {
        NavigationStack {
            Group {
                if scheduleService.schedules.isEmpty {
                    emptyStateView
                } else {
                    scheduleList
                }
            }
            .navigationTitle("我的日程")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showingAddSheet = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showingAddSheet) {
                ScheduleEditView(mode: .create) { result in
                    handleScheduleResult(result)
                }
            }
            .sheet(item: $selectedSchedule) { schedule in
                ScheduleEditView(
                    mode: .edit(schedule),
                    onSave: { result in
                        handleScheduleResult(result)
                    }
                )
            }
            .alert("删除日程", isPresented: $showingDeleteAlert) {
                Button("取消", role: .cancel) { }
                Button("删除", role: .destructive) {
                    if let schedule = selectedSchedule {
                        Task {
                            try? await scheduleService.deleteSchedule(scheduleId: schedule.id)
                        }
                    }
                }
            } message: {
                Text("确定要删除这个日程吗？")
            }
        }
    }

    // MARK: - 空状态视图

    private var emptyStateView: some View {
        ContentUnavailableView {
            Label("暂无日程", systemImage: "calendar")
        } description: {
            Text("点击右上角 + 添加你的第一个日程")
        } actions: {
            Button("添加日程") {
                showingAddSheet = true
            }
            .buttonStyle(.borderedProminent)
        }
    }

    // MARK: - 日程列表

    private var scheduleList: some View {
        List {
            // 即将开始的日程
            if !scheduleService.upcomingSchedules.isEmpty {
                Section("即将开始") {
                    ForEach(scheduleService.upcomingSchedules) { schedule in
                        ScheduleRow(schedule: schedule)
                            .contentShape(Rectangle())
                            .onTapGesture {
                                selectedSchedule = schedule
                            }
                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                Button(role: .destructive) {
                                    selectedSchedule = schedule
                                    showingDeleteAlert = true
                                } label: {
                                    Label("删除", systemImage: "trash")
                                }
                            }
                    }
                }
            }

            // 已结束的日程
            if !scheduleService.pastSchedules.isEmpty {
                Section("已结束") {
                    ForEach(scheduleService.pastSchedules) { schedule in
                        ScheduleRow(schedule: schedule)
                            .contentShape(Rectangle())
                            .onTapGesture {
                                selectedSchedule = schedule
                            }
                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                Button(role: .destructive) {
                                    selectedSchedule = schedule
                                    showingDeleteAlert = true
                                } label: {
                                    Label("删除", systemImage: "trash")
                                }
                            }
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .refreshable {
            // TODO: 刷新日程列表
        }
    }

    // MARK: - 处理结果

    private func handleScheduleResult(_ result: Result<Schedule, Error>) {
        switch result {
        case .success:
            break
        case .failure(let error):
            // TODO: 显示错误提示
            print(error.localizedDescription)
        }
    }
}

// MARK: - 日程行视图

struct ScheduleRow: View {
    let schedule: Schedule

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(schedule.title)
                    .font(.headline)
                Spacer()
                Circle()
                    .fill(schedule.isActive ? .green : .gray)
                    .frame(width: 8, height: 8)
            }

            HStack {
                Label(dateText, systemImage: "calendar")
                if let location = schedule.location {
                    Label(location, systemImage: "location")
                }
            }
            .font(.caption)
            .foregroundColor(.secondary)

            if let rule = schedule.recurrenceRule, rule != .noRepeat {
                Label(repeatText(rule), systemImage: "repeat")
                    .font(.caption)
                    .foregroundColor(.accentColor)
            }
        }
        .padding(.vertical, 4)
    }

    private var dateText: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MM/dd HH:mm"
        return formatter.string(from: schedule.startDate)
    }

    private func repeatText(_ rule: Schedule.RecurrenceRule) -> String {
        switch rule {
        case .daily: return "每天"
        case .weekly: return "每周"
        case .monthly: return "每月"
        case .yearly: return "每年"
        case .noRepeat: return ""
        }
    }
}

#Preview {
    ScheduleListView()
}
