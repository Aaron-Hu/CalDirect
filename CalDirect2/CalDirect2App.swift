//
//  CalDirect2App.swift
//  CalDirect2
//
//  Created by hxr on 2026/1/18.
//

import SwiftUI
import RevenueCat

@main
struct CalDirect2App: App {
    @StateObject private var authService = AuthService()

    init() {
        // 配置 RevenueCat - UI 测试期间暂时禁用
        // SubscriptionService.configure()
    }

    var body: some Scene {
        WindowGroup {
            AppView()
                .environmentObject(authService)
        }
    }
}

// 主视图 - 根据认证状态显示不同界面
struct AppView: View {
    @EnvironmentObject var authService: AuthService

    var body: some View {
        switch authService.authState {
        case .loading:
            LoadingView()
        case .authenticated(let user):
            MainTabView(user: user)
        case .unauthenticated:
            SignInView()
        case .error:
            SignInView()
        }
    }
}

// 加载视图
struct LoadingView: View {
    var body: some View {
        VStack(spacing: 20) {
            ProgressView()
                .scaleEffect(1.5)
            Text("加载中...")
                .foregroundColor(.secondary)
        }
    }
}
