import SwiftUI
import PhotosUI
import UIKit

// MARK: - 新建 / 编辑

struct ItemEditorView: View {
    enum Mode {
        case create
        case edit(VaultItem)

        var original: VaultItem? {
            if case .edit(let item) = self { return item }
            return nil
        }

        var isCreate: Bool {
            if case .create = self { return true }
            return false
        }
    }

    @ObservedObject var session: VaultSession
    let mode: Mode
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var settings: AppSettings

    @State private var title = ""
    @State private var username = ""
    @State private var password = ""
    @State private var url = ""
    @State private var notes = ""
    @State private var categoryID = "website"
    @State private var selectedTags: Set<String> = []
    @State private var newTag = ""
    @State private var isPinned = false
    @State private var customIcon: Data?
    @State private var showPassword = false
    @State private var iconItem: PhotosPickerItem?
    @State private var saving = false
    @State private var showCategoryEditor = false
    @State private var showDiscardConfirm = false
    /// 打开编辑页时的初始快照，用来判断有没有未保存的修改
    @State private var baseline: String?
    /// 上一次由名称自动填入的网址（用来判断网址有没有被手动改过）
    @State private var lastAutoURL: String?

    init(session: VaultSession, mode: Mode) {
        self.session = session
        self.mode = mode
    }

    private var trimmedTitle: String {
        title.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var canSave: Bool { !trimmedTitle.isEmpty && !saving }

    private var isDirty: Bool {
        guard let baseline else { return false }
        return baseline != makeSnapshot()
    }

    private func makeSnapshot() -> String {
        [
            title, username, password, url, notes, categoryID,
            selectedTags.sorted().joined(separator: ","),
            isPinned ? "1" : "0",
            String(customIcon?.count ?? 0)
        ].joined(separator: "\u{1F}")
    }

    private var allTags: [String] {
        Array(Set(session.allTags + Array(selectedTags))).sorted()
    }

    var body: some View {
        NavigationStack {
            ZStack {
                AuroraBackground()

                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        headerRow

                        sectionTitle("基本信息")
                        GlassCard(cornerRadius: 16, padding: 14) {
                            VStack(alignment: .leading, spacing: 12) {
                                HStack(spacing: 12) {
                                    BrandAvatarView(
                                        item: previewItem,
                                        size: 46,
                                        brand: BrandLibrary.info(
                                            for: previewItem,
                                            category: session.category(categoryID)
                                        ),
                                        allowRemoteIcon: settings.loadFavicons
                                    )
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(customIcon != nil ? "自定义图标" : "图标")
                                            .font(.system(size: 14, weight: .semibold))
                                            .foregroundStyle(Theme.text)
                                        Text(iconHint)
                                            .font(.system(size: 11.5))
                                            .foregroundStyle(Theme.text2)
                                            .fixedSize(horizontal: false, vertical: true)
                                    }
                                    Spacer(minLength: 0)
                                    PhotosPicker(selection: $iconItem, matching: .images) {
                                        Text("选图标")
                                            .font(.system(size: 12, weight: .semibold))
                                            .foregroundStyle(Theme.brass)
                                            .lineLimit(1)
                                            .fixedSize()
                                            .padding(.horizontal, 12)
                                            .padding(.vertical, 6)
                                            .background(Capsule().fill(Theme.brassSoft))
                                            .overlay(Capsule().strokeBorder(Theme.brass.opacity(0.45), lineWidth: 1))
                                    }
                                    if customIcon != nil {
                                        Button("清除") { customIcon = nil }
                                            .font(.system(size: 11.5))
                                            .foregroundStyle(Theme.text3)
                                    }
                                }

                                VStack(alignment: .leading, spacing: 6) {
                                    FieldLabel("名称", hint: "必填")
                                    TextField("", text: $title, prompt: Text("例如：淘宝").foregroundColor(Theme.placeholder))
                                        .modifier(EditorFieldStyle())
                                        .autocorrectionDisabled()
                                }
                            }
                        }

                        sectionTitle("账号与密码")
                        GlassCard(cornerRadius: 16, padding: 14) {
                            VStack(alignment: .leading, spacing: 12) {
                                VStack(alignment: .leading, spacing: 6) {
                                    FieldLabel("账号 / 用户名 / 邮箱")
                                    TextField("", text: $username, prompt: Text("name@example.com").foregroundColor(Theme.placeholder))
                                        .modifier(EditorFieldStyle())
                                        .textContentType(.username)
                                }

                                VStack(alignment: .leading, spacing: 6) {
                                    FieldLabel("密码", hint: "本机加密保存")
                                    HStack(spacing: 8) {
                                        Group {
                                            if showPassword {
                                                TextField("", text: $password, prompt: Text("密码").foregroundColor(Theme.placeholder))
                                            } else {
                                                SecureField("", text: $password, prompt: Text("密码").foregroundColor(Theme.placeholder))
                                            }
                                        }
                                        .modifier(EditorFieldStyle())

                                        Button {
                                            generatePassword()
                                        } label: {
                                            Image(systemName: "wand.and.stars")
                                        }
                                        .buttonStyle(IconButtonStyle(size: 44))
                                        .accessibilityLabel("生成随机密码")

                                        Button {
                                            showPassword.toggle()
                                        } label: {
                                            Image(systemName: showPassword ? "eye.slash" : "eye")
                                        }
                                        .buttonStyle(IconButtonStyle(size: 44))
                                        .accessibilityLabel(showPassword ? "隐藏密码" : "显示密码")
                                    }

                                    if !password.isEmpty {
                                        StrengthBar(password: password)
                                            .padding(.top, 2)
                                    }
                                }

                                VStack(alignment: .leading, spacing: 6) {
                                    FieldLabel("网址", hint: "用于识别图标")
                                    TextField("", text: $url, prompt: Text("https://example.com").foregroundColor(Theme.placeholder))
                                        .modifier(EditorFieldStyle())
                                        .keyboardType(.URL)
                                }
                            }
                        }

                        sectionTitle("分类")
                        GlassCard(cornerRadius: 16, padding: 14) {
                            VStack(alignment: .leading, spacing: 10) {
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 8) {
                                        ForEach(session.content.categories) { category in
                                            Button {
                                                categoryID = category.id
                                            } label: {
                                                Text(category.name)
                                            }
                                            .buttonStyle(PillStyle(selected: categoryID == category.id))
                                        }
                                        Button {
                                            showCategoryEditor = true
                                        } label: {
                                            Label("新分类", systemImage: "plus")
                                        }
                                        .buttonStyle(DashedPillStyle())
                                    }
                                }
                            }
                        }

                        sectionTitle("标签")
                        GlassCard(cornerRadius: 16, padding: 14) {
                            VStack(alignment: .leading, spacing: 10) {
                                if allTags.isEmpty {
                                    Text("还没有标签，输入后可在所有记录里复用")
                                        .font(.system(size: 11.5))
                                        .foregroundStyle(Theme.text3)
                                } else {
                                    ScrollView(.horizontal, showsIndicators: false) {
                                        HStack(spacing: 8) {
                                            ForEach(allTags, id: \.self) { tag in
                                                Button {
                                                    if selectedTags.contains(tag) {
                                                        selectedTags.remove(tag)
                                                    } else {
                                                        selectedTags.insert(tag)
                                                    }
                                                } label: {
                                                    Text("#\(tag)")
                                                }
                                                .buttonStyle(PillStyle(selected: selectedTags.contains(tag)))
                                            }
                                        }
                                    }
                                }

                                HStack(spacing: 8) {
                                    TextField("", text: $newTag, prompt: Text("输入新标签").foregroundColor(Theme.placeholder))
                                        .modifier(EditorFieldStyle())
                                    Button("添加") { addTag() }
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundStyle(Theme.violet2)
                                        .frame(width: 58, height: 44)
                                        .background(
                                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                .fill(Theme.surface2)
                                        )
                                }
                            }
                        }

                        sectionTitle("备注")
                        GlassCard(cornerRadius: 16, padding: 10) {
                            TextEditor(text: $notes)
                                .font(.system(size: 14))
                                .foregroundStyle(Theme.text)
                                .scrollContentBackground(.hidden)
                                .frame(minHeight: 92)
                                .padding(.horizontal, 3)
                                .overlay(
                                    Group {
                                        if notes.isEmpty {
                                            Text("例如：备用邮箱、二次验证方式…")
                                                .font(.system(size: 14))
                                                .foregroundStyle(Theme.placeholder)
                                                .padding(.leading, 8)
                                                .padding(.top, 8)
                                        }
                                    },
                                    alignment: .topLeading
                                )
                                .background(
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .fill(Theme.fieldBackground)
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .strokeBorder(Theme.strokeStrong, lineWidth: 1)
                                )
                        }

                        GlassCard(cornerRadius: 16, padding: 14) {
                            Toggle(isOn: $isPinned) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("置顶显示")
                                        .font(.system(size: 14, weight: .medium))
                                        .foregroundStyle(Theme.text)
                                    Text("固定在列表最上方")
                                        .font(.system(size: 11.5))
                                        .foregroundStyle(Theme.text2)
                                }
                            }
                            .tint(Theme.brass)
                        }
                        .padding(.top, 14)

                        Text("所有字段都会加密写入本机文件，不会发送到任何服务器。")
                            .font(.system(size: 11))
                            .foregroundStyle(Theme.text3)
                            .padding(.top, 14)
                            .frame(maxWidth: .infinity)
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 30)
                    .frame(maxWidth: 560)
                    .frame(maxWidth: .infinity)
                }
                .scrollDismissesKeyboard(.interactively)
            }
            .navigationTitle(mode.isCreate ? "新增账号" : "编辑账号")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") {
                        if isDirty { showDiscardConfirm = true } else { dismiss() }
                    }
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(Theme.violet2)
                }
                ToolbarItem(placement: .confirmationAction) {
                    if saving {
                        ProgressView().tint(Theme.violet2)
                    } else {
                        Button("保存") { save() }
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(canSave ? Theme.violet2 : Theme.text3)
                            .disabled(!canSave)
                    }
                }
            }
            .sheet(isPresented: $showCategoryEditor) {
                CategoryEditorView(session: session, category: nil)
            }
            .confirmationDialog("放弃未保存的修改？", isPresented: $showDiscardConfirm, titleVisibility: .visible) {
                Button("放弃", role: .destructive) { dismiss() }
                Button("继续编辑", role: .cancel) {}
            }
            .task {
                loadInitialValues()
                baseline = makeSnapshot()
            }
            .onChange(of: iconItem) { item in
                guard let item else { return }
                Task { await loadIcon(item) }
            }
            .onChange(of: title) { newTitle in
                autofillURL(forTitle: newTitle)
            }
            .onChange(of: url) { newURL in
                // 用户手动改了网址：之后不再用名称覆盖它
                if let lastAutoURL, newURL != lastAutoURL {
                    self.lastAutoURL = nil
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: VaultNotifications.didLock)) { _ in
                dismiss()
            }
        }
    }

    // MARK: 部件

    private var previewItem: VaultItem {
        VaultItem(
            id: mode.original?.id ?? UUID(),
            title: title,
            url: url,
            categoryID: categoryID,
            customIcon: customIcon
        )
    }

    private var iconHint: String {
        if customIcon != nil { return "使用自定义图标（随库加密保存）" }
        if !settings.loadFavicons { return "已关闭联网读取图标，显示内置图标" }
        let domain = BrandLibrary.domain(of: url)
        if !domain.isEmpty { return "按网址读取图标：\(domain)" }
        return "填写网址后自动识别图标，或手动上传"
    }

    /// 只填名称时，按内置品牌表自动补网址；网址一旦手动改过就不再覆盖。
    private func autofillURL(forTitle newTitle: String) {
        guard mode.isCreate else { return }
        let current = url.trimmingCharacters(in: .whitespacesAndNewlines)
        let urlIsEmpty = current.isEmpty
        let urlIsAuto = lastAutoURL != nil && current == lastAutoURL
        guard urlIsEmpty || urlIsAuto else { return }

        guard let hint = BrandLibrary.urlHint(forTitle: newTitle) else {
            // 名称改成识别不了的词时，把之前自动填的网址收回，不留下错误网址
            if urlIsAuto {
                url = ""
                lastAutoURL = nil
            }
            return
        }
        guard hint != current else { return }
        url = hint
        lastAutoURL = hint
        let domain = BrandLibrary.domain(of: hint)
        session.showToast("已按名称识别网址：\(domain)，图标同步更新", symbol: "link")
    }

    private func generatePassword() {
        let generated = PasswordGenerator.generate(length: 20)
        password = generated
        showPassword = true
        UIImpactFeedbackGenerator(style: .rigid).impactOccurred()
        session.showToast("已生成 20 位随机密码", symbol: "wand.and.stars")
    }

    private var headerRow: some View {
        EmptyView()
    }

    private func sectionTitle(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 11, weight: .bold))
            .tracking(1.1)
            .foregroundStyle(Theme.text3)
            .padding(.top, 18)
            .padding(.bottom, 8)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: 数据

    private func loadInitialValues() {
        guard let item = mode.original else {
            if let first = session.content.categories.first { categoryID = first.id }
            return
        }
        title = item.title
        username = item.username
        password = item.password
        url = item.url
        notes = item.notes
        categoryID = item.categoryID
        selectedTags = Set(item.tags)
        isPinned = item.isPinned
        customIcon = item.customIcon
    }

    private func addTag() {
        let parts = newTag
            .components(separatedBy: CharacterSet(charactersIn: ",，# \n\t"))
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        for part in parts { selectedTags.insert(part) }
        newTag = ""
    }

    @MainActor
    private func loadIcon(_ item: PhotosPickerItem) async {
        guard let data = try? await item.loadTransferable(type: Data.self),
              let image = UIImage(data: data) else {
            session.showToast("这个图片读不出来", symbol: "exclamationmark.triangle")
            return
        }
        customIcon = IconRenderer.squareIcon(from: image, side: 96)
    }

    private func save() {
        guard canSave else { return }
        saving = true
        addTag()

        var item = mode.original ?? VaultItem()
        item.title = trimmedTitle
        item.username = username.trimmingCharacters(in: .whitespacesAndNewlines)
        item.password = password
        item.url = url.trimmingCharacters(in: .whitespacesAndNewlines)
        item.notes = notes
        item.categoryID = categoryID
        item.tags = Array(selectedTags)
        item.isPinned = isPinned
        item.customIcon = customIcon
        item.updatedAt = Date()

        Task {
            await session.upsert(item)
            saving = false
            dismiss()
        }
    }
}

// MARK: - 输入框样式

struct EditorFieldStyle: ViewModifier {
    func body(content: Content) -> some View {
        content
            .font(.system(size: 14.5))
            .foregroundStyle(Theme.text)
            .autocorrectionDisabled()
            .textInputAutocapitalization(.never)
            .padding(.horizontal, 12)
            .frame(height: 44)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(Theme.fieldBackground)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(Theme.strokeStrong, lineWidth: 1)
            )
    }
}

// MARK: - 强度条

struct StrengthBar: View {
    var password: String

    private var strength: PasswordStrength { PasswordStrength.evaluate(password) }

    private var color: Color {
        switch strength {
        case .weak: return Theme.danger
        case .fair: return Theme.amber
        case .good: return Theme.brassBright
        case .strong: return Theme.mint
        }
    }

    var body: some View {
        HStack(spacing: 5) {
            ForEach(0..<3, id: \.self) { index in
                Capsule()
                    .fill(index <= strength.rawValue ? color : Color.white.opacity(0.1))
                    .frame(height: 4)
            }
            Text(strength.title)
                .font(.system(size: 10.5, weight: .semibold))
                .foregroundStyle(color)
                .frame(width: 34, alignment: .trailing)
        }
        .animation(.easeOut(duration: 0.2), value: strength)
    }
}

// MARK: - 随机密码生成器

enum PasswordGenerator {
    /// 去掉了容易看混的 0/O、1/l/I
    static let lowercase = Array("abcdefghijkmnopqrstuvwxyz")
    static let uppercase = Array("ABCDEFGHJKLMNPQRSTUVWXYZ")
    static let digits = Array("23456789")
    static let symbols = Array("!@#$%^&*-_=+?")

    static func generate(
        length: Int = 20,
        useUppercase: Bool = true,
        useDigits: Bool = true,
        useSymbols: Bool = true
    ) -> String {
        var pools: [[Character]] = [lowercase]
        if useUppercase { pools.append(uppercase) }
        if useDigits { pools.append(digits) }
        if useSymbols { pools.append(symbols) }

        let all = pools.flatMap { $0 }
        let target = max(length, pools.count)
        guard !all.isEmpty else { return "" }

        var generator = SystemRandomNumberGenerator()
        // 每个字符集先各取一个，保证满足复杂度要求
        var chars: [Character] = []
        for pool in pools {
            if let pick = pool.randomElement(using: &generator) {
                chars.append(pick)
            }
        }
        while chars.count < target {
            if let pick = all.randomElement(using: &generator) {
                chars.append(pick)
            }
        }
        chars.shuffle(using: &generator)
        return String(chars)
    }
}

// MARK: - 图标裁切

enum IconRenderer {
    static func squareIcon(from image: UIImage, side: CGFloat) -> Data? {
        let target = CGSize(width: side, height: side)
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        let renderer = UIGraphicsImageRenderer(size: target, format: format)
        let output = renderer.image { _ in
            let sourceSide = min(image.size.width, image.size.height)
            guard sourceSide > 0 else { return }
            let scale = side / sourceSide
            let drawSize = CGSize(width: image.size.width * scale, height: image.size.height * scale)
            let offsetX = (image.size.width - sourceSide) / 2 * scale
            let offsetY = (image.size.height - sourceSide) / 2 * scale
            image.draw(in: CGRect(x: -offsetX, y: -offsetY, width: drawSize.width, height: drawSize.height))
        }
        return output.pngData()
    }
}
