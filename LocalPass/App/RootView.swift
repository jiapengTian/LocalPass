import SwiftUI

// MARK: - 根视图

struct RootView: View {
    @ObservedObject var session: VaultSession
    let settings: AppSettings
    @Environment(\.scenePhase) private var scenePhase

    @State private var backgroundedAt: Date?

    var body: some View {
        ZStack {
            content

            if let toast = session.toast {
                VStack {
                    Spacer()
                    ToastView(message: toast) {
                        session.dismissToast()
                    }
                    .padding(.bottom, 22)
                }
                .ignoresSafeArea(.keyboard)
                .animation(.spring(response: 0.32, dampingFraction: 0.85), value: toast.id)
                .zIndex(10)
            }

            PrivacyCoverView(isVisible: isPrivacyCovered)
                .zIndex(5)
        }
        .environmentObject(settings)
        // 整个 App 固定深色：否则手机处于浅色模式时，导航标题、工具栏按钮、
        // 输入框占位符、开关等系统控件会按浅色配色渲染，压在深色背景上看不清。
        .preferredColorScheme(.dark)
        .task {
            await session.bootstrap()
            autoLockTick()
        }
        .onChange(of: scenePhase) { newPhase in
            handleScenePhase(newPhase)
        }
    }

    @ViewBuilder
    private var content: some View {
        switch session.phase {
        case .loading:
            ZStack {
                AuroraBackground()
                ProgressView().tint(Theme.violet2)
            }
        case .needSetup:
            SetupWizardView(session: session)
                .id(session.setupToken)
        case .locked:
            LockScreenView(session: session)
        case .unlocked:
            HomeView(session: session)
        }
    }

    private var isPrivacyCovered: Bool {
        // 只要不是前台（含 .inactive：控制中心、通知下拉、来电、App 切换器过渡）就遮罩，
        // 避免系统拍摄多任务快照时把列表内容拍进去。
        scenePhase != .active
    }

    private func handleScenePhase(_ newPhase: ScenePhase) {
        switch newPhase {
        case .background:
            backgroundedAt = Date()
        case .active:
            autoLockTick()
        default:
            break
        }
    }

    private func autoLockTick() {
        guard session.phase == .unlocked else {
            backgroundedAt = nil
            return
        }
        if let backgroundedAt,
           let delay = settings.lockAfterSeconds,
           Date().timeIntervalSince(backgroundedAt) >= Double(delay) {
            session.lock()
        }
        backgroundedAt = nil
    }
}

// MARK: - 防偷窥遮罩

struct PrivacyCoverView: View {
    var isVisible: Bool

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(hex: "#0C171A")!, Color(hex: "#060B0D")!],
                startPoint: .top,
                endPoint: .bottom
            )
            VStack(spacing: 14) {
                Image(systemName: "lock.shield.fill")
                    .font(.system(size: 40, weight: .semibold))
                    .foregroundStyle(Theme.brass)
                    .frame(width: 86, height: 86)
                    .background(
                        Circle().fill(Theme.brassSoft)
                    )
                    .overlay(
                        Circle().strokeBorder(Theme.brass.opacity(0.4), lineWidth: 1)
                    )
                Text("私钥库")
                    .font(Theme.display(21, weight: .bold))
                    .foregroundStyle(Theme.text)
                    .tracking(1.5)
                Text("内容已隐藏")
                    .font(.system(size: 12.5))
                    .foregroundStyle(Theme.text3)
            }
        }
        .ignoresSafeArea()
        .opacity(isVisible ? 1 : 0)
        .allowsHitTesting(isVisible)
        // 出现必须是瞬时的（慢一拍就会被系统拍进多任务快照），只在解除遮罩时做淡出
        .animation(isVisible ? nil : .linear(duration: 0.12), value: isVisible)
    }
}
