//
//  MainTabView.swift
//  CalDirect2
//
//  主标签页 - iOS 规范设计
//

import SwiftUI

struct MainTabView: View {
    let user: AppUser
    @State private var selectedTab: Tab = .channels
    @StateObject private var channelService = ChannelService()
    @StateObject private var analyticsService = AnalyticsService()

    enum Tab: Int {
        case channels = 0
        case schedules = 1
        case analytics = 2
        case settings = 3
    }

    var body: some View {
        TabView(selection: $selectedTab) {
            ChannelsView()
                .environmentObject(channelService)
                .tabItem {
                    Label("频道", systemImage: "calendar")
                }

            SchedulesView()
                .environmentObject(channelService)
                .tabItem {
                    Label("日程", systemImage: "checklist")
                }

            AnalyticsView()
                .environmentObject(analyticsService)
                .tabItem {
                    Label("统计", systemImage: "chart.xyaxis.line")
                }

            SettingsView(user: user)
                .tabItem {
                    Label("设置", systemImage: "gear")
                }
        }
        .tint(.blue)
        .task {
            await loadData()
        }
    }

    private func loadData() async {
        async let channels = channelService.fetchChannels(userId: user.id)
        async let stats = analyticsService.fetchUserStats(userId: user.id)

        try? await channels
        try? await stats
    }
}

// MARK: - 频道列表页面
struct ChannelsView: View {
    @EnvironmentObject var channelService: ChannelService
    @State private var showingCreateChannel = false

    var body: some View {
        NavigationStack {
            Group {
                if channelService.channels.isEmpty {
                    emptyStateView
                } else {
                    listView
                }
            }
            .navigationTitle("频道")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showingCreateChannel = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showingCreateChannel) {
                CreateChannelView()
                    .presentationDetents([.large])
                    .presentationDragIndicator(.visible)
            }
        }
    }

    private var emptyStateView: some View {
        ContentUnavailableView {
            Label("创建您的第一个频道", systemImage: "calendar.badge.plus")
                .font(.largeTitle)
                .foregroundStyle(.secondary)
        } actions: {
            Button("创建频道") {
                showingCreateChannel = true
            }
            .buttonStyle(.borderedProminent)
        }
    }

    private var listView: some View {
        List {
            Section {
                ForEach(channelService.channels) { channel in
                    NavigationLink(value: channel) {
                        ChannelListRow(channel: channel)
                    }
                }
            } header: {
                if !channelService.channels.isEmpty {
                    HeaderStatView(
                        title: "总订阅",
                        value: "\(channelService.channels.reduce(0) { $0 + $1.subscriberCount })"
                    )
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationDestination(for: Channel.self) { channel in
            ChannelDetailView(channel: channel)
        }
    }
}

// MARK: - 频道列表行
struct ChannelListRow: View {
    let channel: Channel

    var body: some View {
        HStack(spacing: 16) {
            // 图标容器
            ZStack {
                Circle()
                    .fill(channel.colorValue.opacity(0.15))
                    .frame(width: 44, height: 44)

                Image(systemName: channel.icon)
                    .foregroundStyle(channel.colorValue)
            }

            // 内容
            VStack(alignment: .leading, spacing: 4) {
                Text(channel.name)
                    .font(.body)
                    .foregroundStyle(.primary)

                if let description = channel.description {
                    Text(description)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                HStack(spacing: 8) {
                    Label("\(channel.subscriberCount)", systemImage: "person.2")
                        .font(.caption2)
                        .foregroundStyle(.secondary)

                    if channel.activeSubscriberCount > 0 {
                        Label("\(channel.activeSubscriberCount)", systemImage: "flame")
                            .font(.caption2)
                            .foregroundStyle(.orange)
                    }
                }
            }

            Spacer()
        }
        .padding(.vertical, 4)
    }
}

// MARK: - 头部统计视图
struct HeaderStatView: View {
    let title: String
    let value: String

    var body: some View {
        HStack {
            Text(title)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .font(.subheadline)
                .fontWeight(.semibold)
                .foregroundStyle(.blue)
        }
        .padding(.vertical, 8)
    }
}

// MARK: - 频道详情页面
struct ChannelDetailView: View {
    let channel: Channel
    @State private var showingShareSheet = false

    var body: some View {
        List {
            Section {
                ChannelInfoCard(channel: channel)
            }

            Section("订阅链接") {
                LinkRow(
                    title: "日历订阅链接",
                    subtitle: channel.icsURL,
                    icon: "calendar.badge.checkmark"
                )

                Button {
                    showingShareSheet = true
                } label: {
                    Label("分享链接", systemImage: "square.and.arrow.up")
                }
            }

            Section {
                NavigationLink("查看日程", value: ChannelDetailDestinations.schedules)
                NavigationLink("数据分析", value: ChannelDetailDestinations.analytics)
                NavigationLink("频道设置", value: ChannelDetailDestinations.settings)
            }
        }
        .navigationTitle(channel.name)
        .navigationBarTitleDisplayMode(.large)
        .sheet(isPresented: $showingShareSheet) {
            if let url = URL(string: channel.shareURL) {
                ShareSheet(activityItems: [url])
            }
        }
        .navigationDestination(for: ChannelDetailDestinations.self) { destination in
            switch destination {
            case .schedules:
                Text("频道日程列表")
            case .analytics:
                Text("频道数据分析")
            case .settings:
                Text("频道设置")
            }
        }
    }
}

enum ChannelDetailDestinations {
    case schedules
    case analytics
    case settings
}

// MARK: - 频道信息卡片
struct ChannelInfoCard: View {
    let channel: Channel

    var body: some View {
        VStack(spacing: 12) {
            // 图标
            ZStack {
                Circle()
                    .fill(channel.colorValue.opacity(0.15))
                    .frame(width: 64, height: 64)

                Image(systemName: channel.icon)
                    .font(.system(size: 28))
                    .foregroundStyle(channel.colorValue)
            }

            // 名称
            Text(channel.name)
                .font(.title2)
                .fontWeight(.semibold)

            // 描述
            if let description = channel.description {
                Text(description)
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }

            // 统计
            HStack(spacing: 24) {
                StatColumn(title: "订阅", value: "\(channel.subscriberCount)")
                Divider()
                    .frame(height: 32)
                StatColumn(title: "活跃", value: "\(channel.activeSubscriberCount)")
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 20)
    }
}

struct StatColumn: View {
    let title: String
    let value: String

    var body: some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.title3)
                .fontWeight(.semibold)
                .foregroundStyle(.primary)
            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }
}

// MARK: - 链接行
struct LinkRow: View {
    let title: String
    let subtitle: String
    let icon: String

    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: icon)
                .foregroundStyle(.blue)
                .font(.system(size: 20))
                .frame(width: 28)

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.body)
                    .foregroundStyle(.primary)

                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer()

            Button("复制") {
                UIPasteboard.general.string = subtitle
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
        }
        .padding(.vertical, 4)
    }
}

// MARK: - 日程页面
struct SchedulesView: View {
    @EnvironmentObject var channelService: ChannelService

    var body: some View {
        NavigationStack {
            Group {
                if channelService.selectedChannel == nil {
                    contentUnavailableView
                } else {
                    scheduleListView
                }
            }
            .navigationTitle("日程")
            .navigationBarTitleDisplayMode(.large)
        }
    }

    private var contentUnavailableView: some View {
        ContentUnavailableView {
            Label("选择一个频道以查看日程", systemImage: "calendar")
                .font(.title3)
                .foregroundStyle(.secondary)
        }
    }

    private var scheduleListView: some View {
        List {
            Section {
                Text("频道日程列表")
                    .foregroundStyle(.secondary)
            }
        }
        .listStyle(.insetGrouped)
    }
}

// MARK: - 统计页面
struct AnalyticsView: View {
    @EnvironmentObject var analyticsService: AnalyticsService

    var body: some View {
        NavigationStack {
            List {
                // 总览卡片
                Section {
                    OverviewStatsCard()
                }

                // 订阅趋势
                Section("订阅趋势") {
                    TrendChartCard()
                }

                // 详细数据
                Section("详细数据") {
                    ForEach(AnalyticsItem.allCases) { item in
                        AnalyticsRow(item: item)
                    }
                }
            }
            .navigationTitle("数据统计")
            .navigationBarTitleDisplayMode(.large)
        }
        .listStyle(.insetGrouped)
    }
}

// MARK: - 总览统计卡片
struct OverviewStatsCard: View {
    var body: some View {
        VStack(spacing: 20) {
            HStack(alignment: .firstTextBaseline) {
                Text("1,248")
                    .font(.system(size: 34, weight: .bold))
                Text("总订阅")
                    .font(.title3)
                    .foregroundStyle(.secondary)
            }

            HStack(spacing: 32) {
                VStack(spacing: 4) {
                    Text("892")
                        .font(.title2)
                        .fontWeight(.semibold)
                    Text("活跃")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)

                VStack(spacing: 4) {
                    Text("+48")
                        .font(.title2)
                        .fontWeight(.semibold)
                        .foregroundStyle(.green)
                    Text("本周")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)

                VStack(spacing: 4) {
                    Text("71%")
                        .font(.title2)
                        .fontWeight(.semibold)
                        .foregroundStyle(.blue)
                    Text("活跃率")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .padding()
    }
}

// MARK: - 趋势图表卡片
struct TrendChartCard: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("订阅增长")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Spacer()
            }

            // 简化的柱状图
            HStack(alignment: .bottom, spacing: 12) {
                ForEach(0..<7, id: \.self) { index in
                    let values: [CGFloat] = [35, 50, 40, 65, 55, 80, 90]
                    let labels = ["一", "二", "三", "四", "五", "六", "日"]

                    VStack(spacing: 6) {
                        RoundedRectangle(cornerRadius: 6)
                            .fill(.blue.gradient)
                            .frame(width: 24, height: values[index])

                        Text(labels[index])
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .frame(height: 100)
        }
        .padding(.vertical, 8)
    }
}

// MARK: - 分析项行
struct AnalyticsRow: View {
    let item: AnalyticsItem

    var body: some View {
        HStack {
            Image(systemName: item.icon)
                .foregroundStyle(item.color)
                .frame(width: 32)

            VStack(alignment: .leading, spacing: 4) {
                Text(item.title)
                    .font(.body)

                Text(item.subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Text(item.value)
                .font(.body)
                .fontWeight(.semibold)
                .foregroundStyle(item.color)
        }
        .padding(.vertical, 8)
    }
}

enum AnalyticsItem: CaseIterable, Identifiable {
    case views
    case shares
    case conversion
    case retention

    var id: Self { self }

    var title: String {
        switch self {
        case .views: return "总浏览量"
        case .shares: return "分享次数"
        case .conversion: return "转化率"
        case .retention: return "留存率"
        }
    }

    var subtitle: String {
        switch self {
        case .views: return "所有频道累计"
        case .shares: return "用户分享链接次数"
        case .conversion: return "访问转订阅比例"
        case .retention: return "30天留存"
        }
    }

    var value: String {
        switch self {
        case .views: return "15,670"
        case .shares: return "432"
        case .conversion: return "12.8%"
        case .retention: return "68%"
        }
    }

    var icon: String {
        switch self {
        case .views: return "eye"
        case .shares: return "square.and.arrow.up"
        case .conversion: return "percent"
        case .retention: return "return"
        }
    }

    var color: Color {
        switch self {
        case .views: return .blue
        case .shares: return .green
        case .conversion: return .purple
        case .retention: return .orange
        }
    }
}

#Preview {
    MainTabView(user: AppUser.mockUser)
}
