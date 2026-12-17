import SwiftUI

// MARK: - 详情

struct VaultItemDetailView: View {
    @ObservedObject var session: VaultSession
    @EnvironmentObject private var settings: AppSettings
    var itemID: UUID

    @Environment(\.dismiss) private var dismiss
    @State private var revealed = false
    @State private var showDeleteConfirm = false
    @State private var editing: VaultItem?

    private var item: VaultItem? { session.item(withID: itemID) }

    var body: some View {
        ZStack {
            AuroraBackground()

            if let item {
                content(item)
            } else {
                VStack(spacing: 12) {
                    Image(systemName: "trash")
                        .font(.system(size: 34, weight: .light))
                        .foregroundStyle(Theme.text3)
                    Text("这条记录已被删除")
                        .font(.system(size: 13))
                        .foregroundStyle(Theme.text2)
                }
                .onAppear { dismiss() }
            }
        }
        .navigationTitle("详情")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button("编辑") {
                    if let item { editing = item }
                }
                .foregroundStyle(Theme.violet2)
            }
        }
        .sheet(item: $editing) { target in
            ItemEditorView(session: session, mode: .edit(target))
        }
        .confirmationDialog(
            "删除「\(item?.title ?? "")」？",
            isPresented: $showDeleteConfirm,
            titleVisibility: .visible
        ) {
            Button("删除", role: .destructive) {
                if let item {
                    Task {
                        await session.delete(item)
                        dismiss()
                    }
                }
            }
            Button("取消", role: .cancel) {}
        } message: {
            Text("删除后无法恢复，除非你有加密备份。")
        }
        .onReceive(NotificationCenter.default.publisher(for: VaultNotifications.didLock)) { _ in
            dismiss()
        }
    }

    private func content(_ item: VaultItem) -> some View {
        let category = session.category(item.categoryID)
        let brand = BrandLibrary.info(for: item, category: category)

        return ZenScroll {
            VStack(alignment: .leading, spacing: 12) {
                // 头部：图标 + 名称 + 网址 + 标签
                HStack(alignment: .center, spacing: 14) {
                    BrandAvatarView(item: item, size: 62, brand: brand, allowRemoteIcon: settings.loadFavicons)

                    VStack(alignment: .leading, spacing: 5) {
                        Text(item.title)
                            .font(Theme.display(22))
                            .foregroundStyle(Theme.titleGradient)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)

                        if !item.url.isEmpty {
                            Text(item.url)
                                .font(.system(size: 12.5))
                                .foregroundStyle(Theme.brass)
                                .lineLimit(1)
                                .truncationMode(.middle)
                        }

                        HStack(spacing: 6) {
                            if item.isPinned {
                                tagPill("置顶", highlighted: true)
                            }
                            tagPill(category.name, highlighted: false)
                            ForEach(item.tags.prefix(3), id: \.self) { tag in
                                tagPill("#\(tag)", highlighted: false)
                            }
                        }
                    }
                    Spacer(minLength: 0)
                }
                .padding(.top, 4)

                // 键值卡片：字段名在上、值在下
                GlassCard(cornerRadius: 16, padding: 0) {
                    VStack(alignment: .leading, spacing: 0) {
                        row(
                            label: "账号 / 用户名 / 邮箱",
                            value: item.username.isEmpty ? "未填写" : item.username,
                            mono: false
                        ) {
                            Button {
                                session.copyUsername(of: item)
                            } label: {
                                Image(systemName: "doc.on.doc")
                            }
                            .buttonStyle(MiniIconButtonStyle())
                            .disabled(item.username.isEmpty)
                            .accessibilityLabel("复制账号")
                        }

                        Divider().overlay(Theme.stroke).padding(.horizontal, 14)

                        row(
                            label: "密码",
                            value: revealed ? item.password : String(repeating: "•", count: max(8, item.password.count)),
                            mono: true
                        ) {
                            HStack(spacing: 6) {
                                Button {
                                    withAnimation(.easeOut(duration: 0.15)) { revealed.toggle() }
                                } label: {
                                    Image(systemName: revealed ? "eye.slash" : "eye")
                                }
                                .buttonStyle(MiniIconButtonStyle(active: revealed))
                                .accessibilityLabel(revealed ? "隐藏密码" : "显示密码")

                                Button {
                                    session.copyPassword(of: item)
                                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                } label: {
                                    Image(systemName: "doc.on.doc")
                                }
                                .buttonStyle(MiniIconButtonStyle())
                                .accessibilityLabel("复制密码")
                            }
                            .disabled(item.password.isEmpty)
                        }

                        if !item.notes.isEmpty {
                            Divider().overlay(Theme.stroke).padding(.horizontal, 14)
                            VStack(alignment: .leading, spacing: 5) {
                                Text("备注")
                                    .font(.system(size: 11))
                                    .foregroundStyle(Theme.text3)
                                Text(item.notes)
                                    .font(.system(size: 13.5))
                                    .foregroundStyle(Theme.text)
                                    .textSelection(.enabled)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 12)
                        }
                    }
                }

                GlassCard(cornerRadius: 16, padding: 12) {
                    VStack(spacing: 8) {
                        metaLine("创建时间", item.createdAt.formatted(date: .abbreviated, time: .shortened))
                        metaLine("最近修改", item.updatedAt.formatted(date: .abbreviated, time: .shortened))
                    }
                    .padding(.horizontal, 2)
                }

                Text("本机加密存储 · AES-256-GCM")
                    .font(.system(size: 11.5))
                    .foregroundStyle(Theme.text3)
                    .tracking(0.3)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 6)
                    .padding(.bottom, 2)
            }
        }
    }

    private func tagPill(_ text: String, highlighted: Bool) -> some View {
        Text(text)
            .font(.system(size: 11, weight: highlighted ? .semibold : .regular))
            .foregroundStyle(highlighted ? Theme.brass : Theme.text2)
            .padding(.horizontal, 7)
            .padding(.vertical, 2)
            .background(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(highlighted ? Theme.brassSoft : Color.clear)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .strokeBorder(highlighted ? Theme.brass.opacity(0.45) : Theme.strokeStrong, lineWidth: 1)
            )
    }

    private func row<Actions: View>(
        label: String,
        value: String,
        mono: Bool,
        @ViewBuilder actions: () -> Actions
    ) -> some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 4) {
                Text(label)
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.text3)
                Text(value)
                    .font(mono ? Theme.mono(13.5) : .system(size: 14.5))
                    .foregroundStyle(Theme.text)
                    .lineLimit(2)
                    .truncationMode(.middle)
                    .textSelection(.enabled)
            }

            Spacer(minLength: 6)

            actions()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
    }

    private func metaLine(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 11.5))
                .foregroundStyle(Theme.text3)
            Spacer()
            Text(value)
                .font(Theme.mono(11.5))
                .foregroundStyle(Theme.text2)
        }
    }
}

// MARK: - 小图标按钮

struct MiniIconButtonStyle: ButtonStyle {
    var active: Bool = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 14.5, weight: .medium))
            .foregroundStyle(active ? Theme.inkOnBrass : Theme.text)
            .frame(width: 34, height: 34)
            .background(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(active ? AnyShapeStyle(Theme.brass) : AnyShapeStyle(Theme.surface))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .strokeBorder(active ? Color.clear : Theme.strokeStrong, lineWidth: 1)
            )
            .opacity(configuration.isPressed ? 0.75 : 1)
    }
}

// MARK: - 通用滚动容器

struct ZenScroll<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        ScrollView {
            content
                .padding(.horizontal, 16)
                .padding(.top, 10)
                .padding(.bottom, 40)
                .frame(maxWidth: 560)
                .frame(maxWidth: .infinity)
        }
    }
}
