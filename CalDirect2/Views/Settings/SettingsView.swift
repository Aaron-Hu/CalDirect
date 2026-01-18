//
//  SettingsView.swift
//  CalDirect2
//
//  设置页面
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
            .navigationTitle("设置")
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

    private var profileSection: some View {
        Section {
            HStack(spacing: 16) {
                Circle()
                    .fill(Color.accentColor.opacity(0.2))
                    .frame(width: 60, height: 60)
                    .overlay {
                        Image(systemName: "person.fill")
                            .font(.title2)
                            .foregroundStyle(Color.accentColor)
                    }

                VStack(alignment: .leading, spacing: 4) {
                    Text(user.displayName ?? "KOL")
                        .font(.headline)
                    Text(user.email ?? "未设置邮箱")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            .padding(.vertical, 8)
        }
    }

    private var subscriptionSection: some View {
        Section {
            Button {
                showingSubscription = true
            } label: {
                HStack {
                    Label("订阅管理", systemImage: "crown.fill")
                        .foregroundStyle(.orange)
                    Spacer()
                    Text(tierText)
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            HStack {
                Text("免费日程额度")
                Spacer()
                Text("10/10")
                    .foregroundColor(.secondary)
            }
        } header: {
            Text("订阅")
        }
    }

    private var generalSection: some View {
        Section {
            HStack {
                Label("帮助中心", systemImage: "questionmark.circle")
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            HStack {
                Label("隐私政策", systemImage: "hand.raised.fill")
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            HStack {
                Label("服务条款", systemImage: "doc.text")
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            HStack {
                Label("关于 CalDirect", systemImage: "info.circle")
                Spacer()
                Text("v1.0.0")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        } header: {
            Text("通用")
        }
    }

    private var dangerZoneSection: some View {
        Section {
            Button {
                showingSignOutAlert = true
            } label: {
                Label("退出登录", systemImage: "arrow.right.square")
                    .foregroundColor(.orange)
            }

            Button {
                showingDeleteAlert = true
            } label: {
                Label("删除账号", systemImage: "trash.fill")
                    .foregroundColor(.red)
            }
        } header: {
            Text("账号")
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

// 订阅管理视图
struct SubscriptionView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var subscriptionService = SubscriptionService.shared

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    // 当前状态
                    VStack(spacing: 8) {
                        Image(systemName: "crown.fill")
                            .font(.system(size: 50))
                            .foregroundStyle(.orange)
                        Text("升级你的账户")
                            .font(.title2.bold())
                        Text("解锁更多功能，管理无限日程")
                            .foregroundColor(.secondary)
                    }
                    .padding(.top, 20)

                    // 套餐选择
                    VStack(spacing: 16) {
                        SubscriptionCard(
                            title: "月度会员",
                            price: "$9.99",
                            period: "/月",
                            features: ["无限日程数量", "30天历史记录", "高级自定义"],
                            isRecommended: false
                        )

                        SubscriptionCard(
                            title: "年度会员",
                            price: "$79.99",
                            period: "/年",
                            features: ["无限日程数量", "永久历史记录", "高级自定义", "优先支持", "节省 33%"],
                            isRecommended: true
                        )

                        SubscriptionCard(
                            title: "终身会员",
                            price: "$199.99",
                            period: "",
                            features: ["一次购买，永久使用", "所有高级功能", "专属客服支持"],
                            isRecommended: false
                        )
                    }
                    .padding(.horizontal)
                }
            }
            .navigationTitle("订阅")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("关闭") {
                        dismiss()
                    }
                }
            }
        }
    }
}

// 订阅卡片
struct SubscriptionCard: View {
    let title: String
    let price: String
    let period: String
    let features: [String]
    let isRecommended: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(title)
                    .font(.headline)
                if isRecommended {
                    Text("推荐")
                        .font(.caption)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(Color.orange)
                        .foregroundColor(.white)
                        .cornerRadius(4)
                }
                Spacer()
            }

            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(price)
                    .font(.title2.bold())
                Text(period)
                    .foregroundColor(.secondary)
            }

            VStack(alignment: .leading, spacing: 8) {
                ForEach(features, id: \.self) { feature in
                    HStack(spacing: 8) {
                        Image(systemName: "checkmark")
                            .font(.caption)
                            .foregroundColor(.green)
                        Text(feature)
                            .font(.subheadline)
                    }
                }
            }

            Button {

            } label: {
                Text("订阅")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
        }
        .padding()
        .background(Color(uiColor: .secondarySystemGroupedBackground))
        .cornerRadius(12)
        .overlay {
            if isRecommended {
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Color.orange, lineWidth: 2)
            }
        }
    }
}

#Preview {
    NavigationStack {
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
}
