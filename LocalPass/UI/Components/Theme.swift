import SwiftUI
import UIKit

// MARK: - 颜色工具

extension Color {
    init?(hex: String) {
        var s = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        if s.hasPrefix("#") { s.removeFirst() }
        guard s.count == 6 || s.count == 8 else { return nil }
        guard let v = UInt64(s, radix: 16) else { return nil }
        let r, g, b, a: Double
        if s.count == 6 {
            r = Double((v >> 16) & 0xFF) / 255
            g = Double((v >> 8) & 0xFF) / 255
            b = Double(v & 0xFF) / 255
            a = 1
        } else {
            r = Double((v >> 24) & 0xFF) / 255
            g = Double((v >> 16) & 0xFF) / 255
            b = Double((v >> 8) & 0xFF) / 255
            a = Double(v & 0xFF) / 255
        }
        self.init(.sRGB, red: r, green: g, blue: b, opacity: a)
    }
}

// MARK: - 设计系统（铸铁与黄铜保险柜）

enum Theme {
    // 底色：近黑墨绿
    static let ink0 = Color(hex: "#06090B")!
    static let ink1 = Color(hex: "#0B1518")!
    static let ink2 = Color(hex: "#101C20")!
    static let inkOnBrass = Color(hex: "#161006")!

    // 面板
    static let surface = Color.white.opacity(0.045)
    static let surface2 = Color.white.opacity(0.075)
    static let surface3 = Color.white.opacity(0.11)
    static let stroke = Color(hex: "#F4EFE6")!.opacity(0.10)
    static let strokeStrong = Color(hex: "#F4EFE6")!.opacity(0.19)

    // 文字：暖象牙 + 青灰
    static let text = Color(hex: "#F4EFE6")!
    static let text2 = Color(hex: "#9BA8A6")!
    static let text3 = Color(hex: "#74837F")!
    /// 输入框占位文字（保证在深色输入框上清楚可读）
    static let placeholder = Color(hex: "#93A3A1")!
    static let fieldBackground = Color(hex: "#040A0B")!.opacity(0.55)

    // 品牌：单一强调色黄铜
    static let brass = Color(hex: "#D8A657")!
    static let brassBright = Color(hex: "#E7C27F")!
    static let brassSoft = Color(hex: "#D8A657")!.opacity(0.16)
    static let teal = Color(hex: "#58A8A0")!

    // 兼容旧命名（含义已映射到新色板）
    static let violet = Color(hex: "#D8A657")!
    static let violet2 = Color(hex: "#E7C27F")!
    static let cyan = Color(hex: "#58A8A0")!
    static let mint = Color(hex: "#6FCF97")!
    static let pink = Color(hex: "#E0705F")!
    static let amber = Color(hex: "#D8A657")!
    static let amberText = Color(hex: "#EBC98C")!
    static let danger = Color(hex: "#E0705F")!

    static var brandGradient: LinearGradient {
        LinearGradient(
            colors: [Color(hex: "#D8A657")!, Color(hex: "#E7C27F")!],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    static var cardGradient: LinearGradient {
        LinearGradient(
            colors: [Color.white.opacity(0.055), Color.white.opacity(0.02)],
            startPoint: .top,
            endPoint: .bottom
        )
    }

    static var titleGradient: LinearGradient {
        LinearGradient(
            colors: [Color(hex: "#F4EFE6")!, Color(hex: "#F4EFE6")!.opacity(0.86)],
            startPoint: .top,
            endPoint: .bottom
        )
    }

    /// 标题宋体（设备没有宋体时回退系统字体），只用于大标题与品牌名。
    static func display(_ size: CGFloat, weight: Font.Weight = .bold) -> Font {
        let name: String
        switch weight {
        case .black, .heavy: name = "STSongti-SC-Black"
        case .bold: name = "STSongti-SC-Bold"
        default: name = "STSongti-SC-Regular"
        }
        if UIFont(name: name, size: size) != nil {
            return .custom(name, size: size)
        }
        return .system(size: size, weight: weight, design: .serif)
    }

    /// 等宽字体（密码、盐值、字节数）。
    static func mono(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .monospaced)
    }

    static func aurora(_ size: CGSize) -> some View {
        ZStack {
            LinearGradient(
                colors: [Color(hex: "#0C171A")!, Color(hex: "#081012")!, Color(hex: "#060B0D")!],
                startPoint: .top,
                endPoint: .bottom
            )
            RadialGradient(
                colors: [Theme.brass.opacity(0.13), .clear],
                center: UnitPoint(x: 0.12, y: 0.02),
                startRadius: 8,
                endRadius: max(size.width, size.height) * 0.62
            )
            RadialGradient(
                colors: [Theme.teal.opacity(0.20), .clear],
                center: UnitPoint(x: 0.94, y: 0.16),
                startRadius: 4,
                endRadius: max(size.width, size.height) * 0.6
            )
            // 保险柜刻线底纹
            VStack(spacing: 27) {
                ForEach(0..<40, id: \.self) { _ in
                    Rectangle()
                        .fill(Color(hex: "#F4EFE6")!.opacity(0.022))
                        .frame(height: 1)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
        .ignoresSafeArea()
    }
}

// MARK: - 卡片

struct GlassCard<Content: View>: View {
    var cornerRadius: CGFloat = 16
    var padding: CGFloat = 14
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(Theme.cardGradient)
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(Theme.stroke, lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.35), radius: 14, x: 0, y: 8)
    }
}

struct AuroraBackground: View {
    var body: some View {
        GeometryReader { proxy in
            Theme.aurora(proxy.size)
        }
    }
}

// MARK: - 按钮

struct PrimaryButtonStyle: ButtonStyle {
    var enabled: Bool = true

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15, weight: .bold))
            .tracking(0.4)
            .foregroundStyle(Theme.inkOnBrass)
            .frame(maxWidth: .infinity)
            .frame(height: 48)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Theme.brandGradient)
                    .opacity(enabled ? (configuration.isPressed ? 0.86 : 1) : 0.4)
            )
            .shadow(color: Theme.brass.opacity(enabled ? 0.28 : 0), radius: 14, x: 0, y: 7)
            .scaleEffect(configuration.isPressed ? 0.975 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

struct GlassButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 14.5, weight: .semibold))
            .foregroundStyle(Theme.text)
            .frame(maxWidth: .infinity)
            .frame(height: 48)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Theme.surface2)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(Theme.strokeStrong, lineWidth: 1)
            )
            .opacity(configuration.isPressed ? 0.75 : 1)
    }
}

struct SolidWhiteButtonStyle: ButtonStyle {
    var enabled: Bool = true

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15, weight: .bold))
            .foregroundStyle(Theme.inkOnBrass)
            .frame(maxWidth: .infinity)
            .frame(height: 48)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Theme.brass.opacity(enabled ? 1 : 0.45))
            )
            .scaleEffect(configuration.isPressed ? 0.985 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

struct IconButtonStyle: ButtonStyle {
    var accent: Bool = false
    var size: CGFloat = 40

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: size * 0.42, weight: .semibold))
            .foregroundStyle(accent ? Theme.inkOnBrass : Theme.text)
            .frame(width: size, height: size)
            .background(
                RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
                    .fill(accent ? AnyShapeStyle(Theme.brandGradient) : AnyShapeStyle(Theme.surface))
            )
            .overlay(
                RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
                    .strokeBorder(accent ? Color.clear : Theme.strokeStrong, lineWidth: 1)
            )
            .scaleEffect(configuration.isPressed ? 0.93 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

// MARK: - 胶囊 / 标签

struct PillStyle: ButtonStyle {
    var selected: Bool = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 12.5, weight: selected ? .semibold : .medium))
            .foregroundStyle(selected ? Theme.brass : Theme.text2)
            .padding(.horizontal, 14)
            .frame(height: 32)
            .background(
                Capsule(style: .continuous)
                    .fill(selected ? AnyShapeStyle(Theme.brassSoft) : AnyShapeStyle(Color.clear))
            )
            .overlay(
                Capsule(style: .continuous)
                    .strokeBorder(selected ? Theme.brass.opacity(0.55) : Theme.strokeStrong, lineWidth: 1)
            )
            .opacity(configuration.isPressed ? 0.8 : 1)
    }
}

struct DashedPillStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 12.5, weight: .semibold))
            .foregroundStyle(Theme.brass)
            .padding(.horizontal, 13)
            .frame(height: 32)
            .background(
                Capsule(style: .continuous)
                    .strokeBorder(Theme.brass.opacity(0.5), style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
            )
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

// MARK: - 图标色块

struct CategoryBadge: View {
    var category: VaultCategory
    var size: CGFloat = 40

    var body: some View {
        Image(systemName: category.symbol)
            .font(.system(size: size * 0.42, weight: .semibold))
            .foregroundStyle(category.color)
            .frame(width: size, height: size)
            .background(
                RoundedRectangle(cornerRadius: size * 0.3, style: .continuous)
                    .fill(category.color.opacity(0.16))
            )
            .overlay(
                RoundedRectangle(cornerRadius: size * 0.3, style: .continuous)
                    .strokeBorder(category.color.opacity(0.26), lineWidth: 1)
            )
    }
}

struct StatPill: View {
    var symbol: String
    var value: String
    var label: String

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: symbol)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Theme.brass)
                .frame(width: 26, height: 26)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(Theme.brassSoft)
                )
            VStack(alignment: .leading, spacing: 1) {
                Text(value)
                    .font(Theme.mono(14, weight: .bold))
                    .foregroundStyle(Theme.text)
                Text(label)
                    .font(.system(size: 10.5))
                    .foregroundStyle(Theme.text2)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 9)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Theme.surface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(Theme.stroke, lineWidth: 1)
        )
    }
}

// MARK: - 表单标签

/// 输入框上方的常驻标签：打字后仍能知道这一栏是什么。
struct FieldLabel: View {
    let title: String
    var hint: String? = nil

    init(_ title: String, hint: String? = nil) {
        self.title = title
        self.hint = hint
    }

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Text(title)
                .font(.system(size: 12))
                .foregroundStyle(Theme.text2)
            Spacer(minLength: 0)
            if let hint {
                Text(hint)
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.text3)
            }
        }
        .padding(.horizontal, 2)
    }
}

// MARK: - 动态表盘（首页 / 锁屏）

/// 保险柜转盘：白色秒针跟着真实时间走，黄铜针倒数自动锁定时间；点一下整圈转动。
struct VaultDial: View {
    @Binding var remaining: Int
    var size: CGFloat = 78
    var onSpin: (() -> Void)? = nil

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var spinAngle: Double = 0
    @State private var pulse = false

    private var countAngle: Double {
        let clamped = Double(min(max(remaining, 0), 60))
        return (60 - clamped) / 60.0 * 360.0
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: reduceMotion ? 1.0 : 1.0 / 30.0, paused: reduceMotion)) { context in
            let sweep = reduceMotion
                ? 0
                : context.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 60) * 6

            ZStack {
                Circle()
                    .stroke(Theme.brass.opacity(0.28), lineWidth: 1)
                    .frame(width: size * 0.92, height: size * 0.92)
                Circle()
                    .fill(Theme.brass.opacity(0.06))
                    .overlay(Circle().stroke(Theme.brass.opacity(0.45), lineWidth: 1))
                    .frame(width: size * 0.74, height: size * 0.74)

                ForEach(0..<8, id: \.self) { index in
                    Capsule()
                        .fill(Theme.text.opacity(0.5))
                        .frame(width: 1, height: size * 0.064)
                        .offset(y: -(size * 0.5 - size * 0.032))
                        .rotationEffect(.degrees(Double(index) * 45))
                }

                // 倒计时黄铜针
                ZStack {
                    Capsule()
                        .fill(Theme.brass)
                        .frame(width: 2.2, height: size * 0.26)
                        .offset(y: -(size * 0.13))
                    Circle()
                        .fill(Theme.brass)
                        .frame(width: 5, height: 5)
                        .offset(y: -(size * 0.26))
                }
                .rotationEffect(.degrees(countAngle))
                .animation(reduceMotion ? nil : .spring(response: 0.55, dampingFraction: 0.72), value: remaining)

                // 秒针
                if !reduceMotion {
                    Capsule()
                        .fill(Theme.text.opacity(0.82))
                        .frame(width: 1.2, height: size * 0.36)
                        .offset(y: -(size * 0.18))
                        .rotationEffect(.degrees(sweep))
                        .shadow(color: Theme.text.opacity(0.35), radius: 2)
                }

                Circle()
                    .fill(Theme.brass)
                    .frame(width: size * 0.115, height: size * 0.115)
                Circle()
                    .fill(Theme.inkOnBrass)
                    .frame(width: size * 0.045, height: size * 0.045)
            }
            .frame(width: size, height: size)
            .rotationEffect(.degrees(spinAngle))
            .overlay(
                Circle()
                    .stroke(Theme.brass.opacity(pulse ? 0.55 : 0), lineWidth: 1)
                    .frame(width: size + 12, height: size + 12)
                    .shadow(color: Theme.brass.opacity(pulse ? 0.35 : 0), radius: 14)
            )
        }
        .frame(width: size, height: size)
        .contentShape(Circle())
        .onTapGesture { spin() }
        .accessibilityElement()
        .accessibilityLabel("保险柜表盘，自动锁定倒计时")
        .accessibilityValue(remaining > 0 ? "剩余 \(remaining) 秒" : "已锁定")
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { spin() }
    }

    private func spin() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.85)) {
            spinAngle += 360
        }
        withAnimation(.easeOut(duration: 0.2)) { pulse = true }
        onSpin?()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.65) {
            withAnimation(.easeOut(duration: 0.35)) { pulse = false }
        }
    }
}

// MARK: - 头像（随网址变化）

struct BrandAvatarView: View {
    var item: VaultItem
    var size: CGFloat
    var brand: BrandInfo
    /// 关闭后不再向网址域名请求 favicon.ico，只显示内置品牌图标。
    var allowRemoteIcon: Bool = true

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.26, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [brand.color.opacity(0.24), brand.color.opacity(0.06)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            Image(systemName: brand.symbol)
                .font(.system(size: size * 0.44, weight: .semibold))
                .foregroundStyle(brand.color)

            // 手动上传的图标
            if let data = item.customIcon, let image = UIImage(data: data) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .padding(size * 0.16)
            } else if allowRemoteIcon, let url = brand.faviconURL {
                AsyncImage(url: url) { phase in
                    if case .success(let image) = phase {
                        image
                            .resizable()
                            .scaledToFit()
                            .padding(size * 0.18)
                    } else {
                        Color.clear
                    }
                }
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: size * 0.26, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: size * 0.26, style: .continuous)
                .strokeBorder(brand.color.opacity(0.26), lineWidth: 1)
        )
    }
}

// MARK: - 提示条

struct ToastView: View {
    var message: ToastMessage
    var onDismiss: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: message.symbol)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Theme.brassBright)
            Text(message.text)
                .font(.system(size: 13.5, weight: .medium))
                .foregroundStyle(Theme.text)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            Button(action: onDismiss) {
                Image(systemName: "xmark")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(Theme.text2)
                    .padding(6)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color(hex: "#1B2B2E")!.opacity(0.96))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(Theme.strokeStrong, lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.5), radius: 24, x: 0, y: 12)
        .padding(.horizontal, 18)
    }
}