import SwiftUI
import UIKit
import UniformTypeIdentifiers

// MARK: - 加密备份

struct BackupView: View {
    @ObservedObject var session: VaultSession
    @Environment(\.dismiss) private var dismiss

    @State private var exportPassword = ""
    @State private var exportConfirm = ""
    @State private var exporting = false
    @State private var exportedURL: URL?
    @State private var showImporter = false
    @State private var pendingImport: Data?
    @State private var showImportPrompt = false
    @State private var importPassword = ""
    @State private var importing = false
    @State private var errorText: String?
    @State private var showSendPrompt = false
    @State private var showShareSheet = false

    private var canExport: Bool {
        exportPassword.count >= VaultPolicy.minimumPasswordLength
            && exportPassword == exportConfirm
            && !exporting
    }

    var body: some View {
        NavigationStack {
            ZStack {
                AuroraBackground()
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        section("导出备份")
                        GlassCard(cornerRadius: 16) {
                            VStack(alignment: .leading, spacing: 12) {
                                VStack(alignment: .leading, spacing: 6) {
                                    FieldLabel("备份密码", hint: "独立于主密码")
                                    SecureField("", text: $exportPassword, prompt: Text("至少 \(VaultPolicy.minimumPasswordLength) 位").foregroundColor(Theme.placeholder))
                                        .modifier(DarkFieldStyle())
                                }
                                VStack(alignment: .leading, spacing: 6) {
                                    FieldLabel("再次输入")
                                    SecureField("", text: $exportConfirm, prompt: Text("再输入一次").foregroundColor(Theme.placeholder))
                                        .modifier(DarkFieldStyle())
                                }
                                if !exportPassword.isEmpty {
                                    StrengthBar(password: exportPassword)
                                }

                                Button {
                                    Task { await runExport() }
                                } label: {
                                    if exporting {
                                        ProgressView().tint(Theme.inkOnBrass)
                                    } else {
                                        Label("生成加密备份", systemImage: "lock.doc")
                                    }
                                }
                                .buttonStyle(PrimaryButtonStyle(enabled: canExport))
                                .disabled(!canExport)
                                .padding(.top, 2)

                                if let exportedURL {
                                    ShareLink(item: exportedURL) {
                                        Label("分享备份文件", systemImage: "paperplane")
                                            .font(.system(size: 13.5, weight: .semibold))
                                            .foregroundStyle(Theme.brass)
                                            .frame(maxWidth: .infinity)
                                            .frame(height: 40)
                                            .background(
                                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                                    .strokeBorder(Theme.brass.opacity(0.5), lineWidth: 1)
                                            )
                                    }
                                }

                                if exportedURL != nil, let check = session.lastBackupCheck {
                                    verifyCard(check)
                                }
                            }
                        }

                        Text("备份文件里是完整的加密数据，可以拷到电脑或另一台 iPhone。备份密码与主密码相互独立，请单独记住。")
                            .font(.system(size: 11))
                            .foregroundStyle(Theme.text3)
                            .padding(.top, 8)

                        section("从备份恢复")
                        GlassCard(cornerRadius: 16, padding: 0) {
                            Button {
                                showImporter = true
                            } label: {
                                HStack(spacing: 12) {
                                    Image(systemName: "arrow.down.doc")
                                        .font(.system(size: 15, weight: .semibold))
                                        .foregroundStyle(Theme.teal)
                                        .frame(width: 34, height: 34)
                                        .background(
                                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                                .fill(Theme.teal.opacity(0.16))
                                        )
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("选择备份文件并恢复")
                                            .font(.system(size: 14))
                                            .foregroundStyle(Theme.text)
                                        Text("会覆盖当前库内容")
                                            .font(.system(size: 11.5))
                                            .foregroundStyle(Theme.text3)
                                    }
                                    Spacer(minLength: 0)
                                    Image(systemName: "chevron.right")
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundStyle(Theme.text3)
                                }
                                .padding(14)
                            }
                            .buttonStyle(.plain)
                            .disabled(importing)
                        }

                        if let errorText {
                            Text(errorText)
                                .font(.system(size: 12.5))
                                .foregroundStyle(Theme.danger)
                                .padding(.top, 12)
                        }
                    }
                    .padding(16)
                    .frame(maxWidth: 560)
                    .frame(maxWidth: .infinity)
                }
            }
            .navigationTitle("加密备份")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }
                        .foregroundStyle(Theme.violet2)
                }
            }
            .fileImporter(
                isPresented: $showImporter,
                allowedContentTypes: [.json, .data],
                allowsMultipleSelection: false
            ) { result in
                handleImport(result)
            }
            .alert("输入备份密码", isPresented: $showImportPrompt) {
                SecureField("备份密码", text: $importPassword)
                Button("恢复") { Task { await runImport() } }
                Button("取消", role: .cancel) {
                    pendingImport = nil
                    importPassword = ""
                }
            } message: {
                Text("请输入创建这份备份时设置的密码。")
            }
            .alert("备份已校验通过，发送到微信？", isPresented: $showSendPrompt) {
                Button("发送到微信") { showShareSheet = true }
                Button("稍后再说", role: .cancel) {}
            } message: {
                Text("点「发送到微信」后，在系统分享面板里选微信，可发给「文件传输助手」保存。文件是加密的，没有备份密码打不开。")
            }
            .sheet(isPresented: $showShareSheet) {
                if let exportedURL {
                    ActivityView(items: [exportedURL])
                        .ignoresSafeArea()
                }
            }
        }
    }

    private func verifyCard(_ text: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 7) {
                Image(systemName: "checkmark.seal.fill")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Theme.brass)
                Text("已校验通过")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Theme.brass)
            }
            Text(text)
                .font(.system(size: 12))
                .foregroundStyle(Theme.text.opacity(0.92))
                .fixedSize(horizontal: false, vertical: true)
            Text("未通过时会自动删除该文件并提示重新导出，不会留下无法恢复的坏备份。")
                .font(.system(size: 11.5))
                .foregroundStyle(Theme.text2)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 4)
                .overlay(alignment: .top) {
                    Rectangle().fill(Theme.brass.opacity(0.28)).frame(height: 1).offset(y: -4)
                }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(
                    LinearGradient(colors: [Theme.brass.opacity(0.13), Theme.brass.opacity(0.035)], startPoint: .top, endPoint: .bottom)
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(Theme.brass.opacity(0.38), lineWidth: 1)
        )
        .overlay(alignment: .leading) {
            RoundedRectangle(cornerRadius: 1.5, style: .continuous)
                .fill(Theme.brass)
                .frame(width: 3)
                .padding(.vertical, 3)
        }
    }

    private func section(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 11, weight: .semibold))
            .tracking(1.2)
            .foregroundStyle(Theme.text3)
            .padding(.top, 16)
            .padding(.bottom, 8)
            .padding(.leading, 4)
    }

    private func runExport() async {
        errorText = nil
        guard canExport else { return }
        exporting = true
        let url = await session.exportBackup(password: exportPassword)
        exporting = false
        if let url {
            exportedURL = url
            exportPassword = ""
            exportConfirm = ""
            showSendPrompt = true
        } else {
            errorText = "导出失败，请重试。"
        }
    }

    private func handleImport(_ result: Result<[URL], Error>) {
        errorText = nil
        switch result {
        case .success(let urls):
            guard let url = urls.first else { return }
            let accessed = url.startAccessingSecurityScopedResource()
            defer { if accessed { url.stopAccessingSecurityScopedResource() } }
            do {
                pendingImport = try Data(contentsOf: url)
                importPassword = ""
                showImportPrompt = true
            } catch {
                errorText = "无法读取这个文件。"
            }
        case .failure:
            errorText = "选择文件失败。"
        }
    }

    private func runImport() async {
        guard let data = pendingImport else { return }
        importing = true
        let ok = await session.importBackup(data: data, password: importPassword)
        importing = false
        pendingImport = nil
        importPassword = ""
        if ok { dismiss() }
    }
}

// MARK: - 系统分享面板（微信等第三方 App 会出现在其中）

private struct ActivityView: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
