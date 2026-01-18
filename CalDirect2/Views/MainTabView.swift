//
//  MainTabView.swift
//  CalDirect2
//
//  主标签栏视图
//

import SwiftUI

struct MainTabView: View {
    let user: AppUser

    var body: some View {
        TabView {
            ScheduleListView()
                .tabItem {
                    Label("日程", systemImage: "calendar")
                }

            ShareView()
                .tabItem {
                    Label("分享", systemImage: "square.and.arrow.up")
                }

            SettingsView(user: user)
                .tabItem {
                    Label("设置", systemImage: "gearshape")
                }
        }
        .tint(.accentColor)
    }
}
