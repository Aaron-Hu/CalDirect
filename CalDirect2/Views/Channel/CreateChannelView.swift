//
//  CreateChannelView.swift
//  CalDirect2
//
//  创建频道页面
//

import SwiftUI

struct CreateChannelView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var channelService: ChannelService

    @State private var name = ""
    @State private var description = ""
    @State private var selectedIconIndex = 0
    @State private var selectedColorIndex = 0
    @State private var isLoading = false
    @State private var showingError = false
    @State private var errorMessage = ""

    var body: some View {
        NavigationStack {
            Form {
                // 基本信息
                Section {
                    TextField("频道名称", text: $name)
                        .textInputAutocapitalization(.words)

                    TextField("频道描述（可选）", text: $description)
                        .textInputAutocapitalization(.sentences)
                }

                // 选择图标
                Section {
                    LazyVGrid(columns: [
                        GridItem(.flexible()),
                        GridItem(.flexible()),
                        GridItem(.flexible()),
                        GridItem(.flexible()),
                        GridItem(.flexible())
                    ], spacing: 12) {
                        ForEach(Array(Channel.availableIcons.enumerated()), id: \.offset) { index, icon in
                            IconButton(
                                icon: icon,
                                isSelected: selectedIconIndex == index
                            ) {
                                selectedIconIndex = index
                            }
                        }
                    }
                    .padding(.vertical, 8)
                } header: {
                    Text("图标")
                }

                // 选择颜色
                Section {
                    LazyVGrid(columns: [
                        GridItem(.flexible()),
                        GridItem(.flexible()),
                        GridItem(.flexible()),
                        GridItem(.flexible()),
                        GridItem(.flexible())
                    ], spacing: 12) {
                        ForEach(Array(Channel.availableColors.enumerated()), id: \.offset) { index, color in
                            ColorButton(
                                color: color,
                                isSelected: selectedColorIndex == index
                            ) {
                                selectedColorIndex = index
                            }
                        }
                    }
                    .padding(.vertical, 8)
                } header: {
                    Text("颜色")
                }

                // 预览
                Section {
                    ChannelPreviewCard(channel: previewChannel)
                } header: {
                    Text("预览")
                }
            }
            .navigationTitle("创建频道")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("取消") {
                        dismiss()
                    }
                    .foregroundStyle(.primary)
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("创建") {
                        createChannel()
                    }
                    .foregroundStyle(.primary)
                    .disabled(name.isEmpty || isLoading)
                }
            }
            .alert("创建失败", isPresented: $showingError) {
                Button("确定") { }
            } message: {
                Text(errorMessage)
            }
        }
    }

    private var previewChannel: Channel {
        Channel(
            id: "preview",
            userId: "preview",
            name: name.isEmpty ? "频道名称" : name,
            description: description.isEmpty ? nil : description,
            icon: Channel.availableIcons[selectedIconIndex],
            color: Channel.availableColors[selectedColorIndex].hex,
            isActive: true,
            subscriberCount: 0,
            activeSubscriberCount: 0,
            createdAt: Date(),
            updatedAt: Date()
        )
    }

    private func createChannel() {
        isLoading = true

        Task {
            do {
                let request = CreateChannelRequest(
                    name: name,
                    description: description.isEmpty ? nil : description,
                    icon: Channel.availableIcons[selectedIconIndex],
                    color: Channel.availableColors[selectedColorIndex].hex
                )

                // TODO: 使用实际用户 ID
                _ = try await channelService.createChannel(
                    userId: "mock-user-id",
                    request: request
                )

                await MainActor.run {
                    isLoading = false
                    dismiss()
                }
            } catch {
                await MainActor.run {
                    isLoading = false
                    errorMessage = error.localizedDescription
                    showingError = true
                }
            }
        }
    }
}

// MARK: - 图标按钮
struct IconButton: View {
    let icon: String
    let isSelected: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            ZStack {
                Circle()
                    .fill(isSelected ? Color.accentColor : Color(UIColor.secondarySystemGroupedBackground))
                    .frame(width: 44, height: 44)

                Image(systemName: icon)
                    .font(.system(size: 18))
                    .foregroundStyle(isSelected ? .white : .primary)
            }
        }
    }
}

// MARK: - 颜色按钮
struct ColorButton: View {
    let color: (name: String, hex: String)
    let isSelected: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            ZStack {
                Circle()
                    .fill(Color(hex: color.hex))
                    .frame(width: 44, height: 44)
                    .overlay {
                        if isSelected {
                            Circle()
                                .stroke(Color.primary, lineWidth: 2)
                                .padding(1)
                        }
                    }
            }
        }
    }
}

// MARK: - 频道预览卡片
struct ChannelPreviewCard: View {
    let channel: Channel

    var body: some View {
        HStack(spacing: 16) {
            // 图标容器
            ZStack {
                Circle()
                    .fill(channel.colorValue.opacity(0.15))
                    .frame(width: 56, height: 56)

                Image(systemName: channel.icon)
                    .font(.system(size: 24))
                    .foregroundStyle(channel.colorValue)
            }

            // 内容
            VStack(alignment: .leading, spacing: 4) {
                Text(channel.name)
                    .font(.headline)
                    .foregroundStyle(.primary)

                if let description = channel.description {
                    Text(description)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
            }

            Spacer()
        }
        .padding(.vertical, 8)
    }
}

#Preview {
    CreateChannelView()
        .environmentObject(ChannelService())
}
