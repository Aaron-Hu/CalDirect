//
//  SignInView.swift
//  CalDirect2
//
//  登录视图 - Sign in with Apple
//

import SwiftUI
import AuthenticationServices

struct SignInView: View {
    @EnvironmentObject var authService: AuthService

    var body: some View {
        VStack(spacing: 30) {
            Spacer()

            // Logo 和标题
            VStack(spacing: 16) {
                Image(systemName: "calendar.badge.clock")
                    .font(.system(size: 80))
                    .foregroundStyle(.tint)

                Text("CalDirect")
                    .font(.largeTitle.bold())

                Text("KOL 日程分发工具")
                    .font(.title3)
                    .foregroundColor(.secondary)
            }

            Spacer()

            // 功能介绍
            VStack(alignment: .leading, spacing: 16) {
                FeatureRow(icon: "link", title: "一键分享", description: "生成链接让粉丝订阅你的日程")
                FeatureRow(icon: "bell.badge", title: "自动提醒", description: "粉丝手机日历自动同步更新")
                FeatureRow(icon: "trash", title: "随时注销", description: "删除账号后所有链接立即失效")
            }
            .padding(.horizontal)

            Spacer()

            // Sign in with Apple 按钮
            VStack(spacing: 12) {
                SignInWithAppleButton(
                    action: {
                        authService.signInWithApple()
                    }
                )
                .frame(height: 50)
                .frame(maxWidth: 280)
                .cornerRadius(12)

                Text("继续即表示同意我们的服务条款和隐私政策")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
            }

            Spacer()
                .frame(height: 40)
        }
        .padding()
    }
}

// 功能介绍行
struct FeatureRow: View {
    let icon: String
    let title: String
    let description: String

    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(.tint)
                .frame(width: 40)

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)
                Text(description)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
    }
}

// Sign in with Apple 自定义按钮
struct SignInWithAppleButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: "applelogo")
                    .font(.title3)
                Text("使用 Apple 登录")
                    .font(.headline)
                Spacer()
            }
            .foregroundColor(.white)
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .background(Color.black)
            .cornerRadius(12)
        }
    }
}

#Preview {
    SignInView()
        .environmentObject(AuthService())
}
