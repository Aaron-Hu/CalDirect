//
//  SettingsView.swift
//  CalDirect2
//
//  设置页面 - iOS 规范设计
//

import SwiftUI

struct SettingsView: View {
    let user: AppUser
    @EnvironmentObject var authService: AuthService
    @State private var showingSubscription = false
    @State private var showingDeleteAlert = false
    @State private var showingSignOutAlert = false
    @State private var subscriptionStatus: SubscriptionStatus?

    var body: some View {
        NavigationStack {
            List {
                profileSection
                subscriptionSection
                generalSection
                dangerZoneSection
            }
            .listStyle(.insetGrouped)
            .navigationTitle("设置")
            .navigationBarTitleDisplayMode(.large)
        }
        .sheet(isPresented: $showingSubscription) {
            SubscriptionView()
        }
        .alert("退出登录", isPresented: $showingSignOutAlert) {
            Button("取消", role: .cancel) { }
            Button("退出", role: .destructive) {
                authService.signOut()
            }
        } message: {
            Text("确定要退出登录吗？")
        }
        .alert("删除账号", isPresented: $showingDeleteAlert) {
            Button("取消", role: .cancel) { }
            Button("删除", role: .destructive) {
                Task {
                    try? await authService.deleteAccount()
                }
            }
        } message: {
            Text("删除账号后，所有日程将被删除，分享链接将立即失效。此操作不可恢复。")
        }
    }

    // MARK: - 用户资料区域

    private var profileSection: some View {
        Section {
            Button {

            } label: {
                HStack(spacing: 16) {
                    // 头像
                    ZStack {
                        Circle()
                            .fill(
                                LinearGradient(
                                    colors: [.blue.opacity(0.8), .purple.opacity(0.8)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(width: 60, height: 60)

                        Text((user.displayName ?? "K").prefix(1).uppercased())
                            .font(.title2)
                            .fontWeight(.semibold)
                            .foregroundStyle(.white)
                    }

                    // 信息
                    VStack(alignment: .leading, spacing: 4) {
                        Text(user.displayName ?? "KOL")
                            .font(.body)
                            .foregroundStyle(.primary)

                        Text(user.email ?? "未设置邮箱")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                        .fontWeight(.semibold)
                }
                .padding(.vertical, 4)
            }
        }
    }

    // MARK: - 订阅区域

    private var subscriptionSection: some View {
        Section("订阅") {
            Button {
                showingSubscription = true
            } label: {
                HStack(spacing: 16) {
                    Image(systemName: "crown.fill")
                        .font(.system(size: 20))
                        .foregroundStyle(.orange)
                        .frame(width: 32)

                    Text("订阅管理")
                        .foregroundStyle(.primary)

                    Spacer()

                    Text(tierText)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.secondary.opacity(0.1))
                        .clipShape(Capsule())

                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                        .fontWeight(.semibold)
                }
                .padding(.vertical, 4)
            }

            HStack(spacing: 16) {
                Image(systemName: "chart.bar.fill")
                    .font(.system(size: 20))
                    .foregroundStyle(.blue)
                    .frame(width: 32)

                Text("免费日程额度")
                    .foregroundStyle(.primary)

                Spacer()

                Text("10/10")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .padding(.vertical, 4)
        }
    }

    // MARK: - 通用设置

    private var generalSection: some View {
        Section("通用") {
            SettingRow(icon: "questionmark.circle", color: .blue, title: "帮助中心")
            SettingRow(icon: "hand.raised.fill", color: .purple, title: "隐私政策")
            SettingRow(icon: "doc.text", color: .green, title: "服务条款")

            HStack(spacing: 16) {
                Image(systemName: "info.circle")
                    .font(.system(size: 20))
                    .foregroundStyle(.gray)
                    .frame(width: 32)

                Text("关于 CalDirect")
                    .foregroundStyle(.primary)

                Spacer()

                Text("v1.0.0")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(.vertical, 4)
        }
    }

    // MARK: - 危险操作区域

    private var dangerZoneSection: some View {
        Section("账号") {
            Button {
                showingSignOutAlert = true
            } label: {
                HStack(spacing: 16) {
                    Image(systemName: "arrow.right.square")
                        .font(.system(size: 20))
                        .foregroundStyle(.orange)
                        .frame(width: 32)

                    Text("退出登录")
                        .foregroundStyle(.primary)

                    Spacer()
                }
                .padding(.vertical, 4)
            }

            Button {
                showingDeleteAlert = true
            } label: {
                HStack(spacing: 16) {
                    Image(systemName: "trash.fill")
                        .font(.system(size: 20))
                        .foregroundStyle(.red)
                        .frame(width: 32)

                    Text("删除账号")
                        .foregroundStyle(.red)

                    Spacer()
                }
                .padding(.vertical, 4)
            }
        }
    }

    private var tierText: String {
        switch user.subscriptionTier {
        case .free: return "免费版"
        case .premium: return "高级会员"
        case .lifetime: return "终身会员"
        }
    }
}

// MARK: - 设置行组件

struct SettingRow: View {
    let icon: String
    let color: Color
    let title: String

    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: icon)
                .font(.system(size: 20))
                .foregroundStyle(color)
                .frame(width: 32)

            Text(title)
                .foregroundStyle(.primary)

            Spacer()

            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundStyle(.tertiary)
                .fontWeight(.semibold)
        }
        .padding(.vertical, 4)
    }
}

// MARK: - 订阅管理视图

struct SubscriptionView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var subscriptionService = SubscriptionService.shared
    @State private var selectedTier: AppUser.SubscriptionTier = .premium

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    // 推荐卡片
                    VStack(spacing: 16) {
                        Image(systemName: "crown.fill")
                            .font(.system(size: 44))
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [.orange, .yellow],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )

                        Text("升级到 Pro")
                            .font(.title2)
                            .fontWeight(.bold)

                        Text("解锁无限日程，享受完整功能")
                            .font(.body)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 20)
                }
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())

                Section {
                    SubscriptionOptionRow(
                        title: "免费版",
                        price: "¥0",
                        period: "永久免费",
                        features: ["10 个日程", "基础统计", "标准支持"],
                        isSelected: selectedTier == .free
                    ) {
                        selectedTier = .free
                    }

                    SubscriptionOptionRow(
                        title: "年度会员",
                        price: "¥98",
                        period: "/年",
                        features: ["无限日程", "高级统计", "优先支持", "自定义主题"],
                        isRecommended: true,
                        isSelected: selectedTier == .premium
                    ) {
                        selectedTier = .premium
                    }

                    SubscriptionOptionRow(
                        title: "终身会员",
                        price: "¥298",
                        period: "一次购买",
                        features: ["所有高级功能", "终身免费更新", "专属客服"],
                        isSelected: selectedTier == .lifetime
                    ) {
                        selectedTier = .lifetime
                    }
                }
            }
            .navigationTitle("订阅")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("完成") {
                        dismiss()
                    }
                }
            }
        }
    }
}

// MARK: - 订阅选项行

struct SubscriptionOptionRow: View {
    let title: String
    let price: String
    let period: String
    let features: [String]
    let isRecommended: Bool
    let isSelected: Bool
    let onTap: () -> Void

    init(
        title: String,
        price: String,
        period: String,
        features: [String],
        isRecommended: Bool = false,
        isSelected: Bool,
        onTap: @escaping () -> Void
    ) {
        self.title = title
        self.price = price
        self.period = period
        self.features = features
        self.isRecommended = isRecommended
        self.isSelected = isSelected
        self.onTap = onTap
    }

    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text(title)
                        .font(.headline)
                        .foregroundStyle(.primary)

                    if isRecommended {
                        Text("推荐")
                            .font(.caption2)
                            .fontWeight(.semibold)
                            .foregroundStyle(.white)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.orange)
                            .clipShape(Capsule())
                    }

                    Spacer()

                    if isSelected {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(.blue)
                    }
                }

                HStack(alignment: .firstTextBaseline, spacing: 2) {
                    Text(price)
                        .font(.title3)
                        .fontWeight(.bold)
                        .foregroundStyle(.primary)

                    Text(period)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                VStack(alignment: .leading, spacing: 6) {
                    ForEach(features, id: \.self) { feature in
                        HStack(spacing: 8) {
                            Image(systemName: "checkmark")
                                .font(.caption2)
                                .foregroundStyle(.green)
                                .fontWeight(.bold)

                            Text(feature)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .padding(.vertical, 12)
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    SettingsView(user: AppUser(
        id: "1",
        email: "test@example.com",
        displayName: "Test User",
        appleUserId: "123",
        subscriptionTier: .free,
        isActive: true,
        createdAt: Date(),
        updatedAt: Date()
    ))
}
