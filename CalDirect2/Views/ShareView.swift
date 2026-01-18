//
//  ShareView.swift
//  CalDirect2
//
//  分享页面
//

import SwiftUI

struct ShareView: View {
    @State private var shareURL: String = ""
    @State private var showingShareSheet = false
    @State private var showingQRCode = false

    var body: some View {
        NavigationStack {
            List {
                shareLinkSection
                previewSection
                instructionsSection
            }
            .navigationTitle("分享日程")
            .sheet(isPresented: $showingShareSheet) {
                if let url = URL(string: shareURL) {
                    ShareSheet(activityItems: [url])
                }
            }
            .sheet(isPresented: $showingQRCode) {
                QRCodeView(url: shareURL)
            }
        }
    }

    private var shareLinkSection: some View {
        Section {
            VStack(alignment: .leading, spacing: 12) {
                Text("你的日历订阅链接")
                    .font(.headline)

                Text(shareURL.isEmpty ? "https://caldirect.com/your-id" : shareURL)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(2)

                HStack(spacing: 12) {
                    Button("复制链接") {
                        copyLink()
                    }
                    .buttonStyle(.bordered)

                    Button("分享") {
                        showingShareSheet = true
                    }
                    .buttonStyle(.borderedProminent)

                    Spacer()

                    Button {
                        showingQRCode = true
                    } label: {
                        Image(systemName: "qrcode")
                    }
                    .buttonStyle(.bordered)
                }
            }
            .padding(.vertical, 8)
        }
    }

    private var previewSection: some View {
        Section {
            VStack(alignment: .leading, spacing: 12) {
                Text("预览页面")
                    .font(.headline)

                Text("粉丝访问链接时会看到一个简洁的网页预览，可以直接订阅到系统日历。")
                    .font(.caption)
                    .foregroundColor(.secondary)

                Link("在浏览器中打开", destination: URL(string: shareURL.isEmpty ? "https://caldirect.com" : shareURL)!)
                    .font(.caption)
            }
            .padding(.vertical, 8)
        }
    }

    private var instructionsSection: some View {
        Section {
            VStack(alignment: .leading, spacing: 16) {
                InstructionStep(
                    number: 1,
                    title: "分享链接",
                    description: "将你的日历链接分享给粉丝，可以通过社交媒体、短信或邮件发送。"
                )
                InstructionStep(
                    number: 2,
                    title: "粉丝订阅",
                    description: "粉丝点击链接，选择「订阅日历」，即可将你的日程添加到系统日历。"
                )
                InstructionStep(
                    number: 3,
                    title: "自动同步",
                    description: "当你更新或添加新日程时，粉丝的日历会自动同步更新。"
                )
            }
            .padding(.vertical, 8)
        } header: {
            Text("如何使用")
        }
    }

    private func copyLink() {
        // TODO: 复制链接到剪贴板
    }
}

// 分享步骤
struct InstructionStep: View {
    let number: Int
    let title: String
    let description: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text("\(number)")
                .font(.headline)
                .foregroundStyle(.white)
                .frame(width: 24, height: 24)
                .background(Circle().fill(Color.accentColor))

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.medium)
                Text(description)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
    }
}

// ShareSheet wrapper
struct ShareSheet: UIViewControllerRepresentable {
    let activityItems: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: activityItems, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

// QR Code View
struct QRCodeView: View {
    let url: String
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(spacing: 30) {
                Text("扫描订阅日历")
                    .font(.headline)

                // TODO: 生成真实的 QR Code
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color.black.opacity(0.1))
                    .frame(width: 200, height: 200)
                    .overlay {
                        Image(systemName: "qrcode")
                            .font(.system(size: 80))
                            .foregroundColor(.black.opacity(0.3))
                    }

                Text(url)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .padding()

                Button("完成") {
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
            }
            .padding()
            .navigationTitle("二维码")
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

#Preview {
    ShareView()
}
