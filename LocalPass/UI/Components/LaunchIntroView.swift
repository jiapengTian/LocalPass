import SwiftUI

/// 启动过渡页：与锁屏、首页同一枚保险柜表盘。
struct LaunchIntroView: View {
    @State private var dialRemaining = 60

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(hex: "#0C171A")!, Color(hex: "#060B0D")!],
                startPoint: .top,
                endPoint: .bottom
            )

            RadialGradient(
                colors: [Theme.brass.opacity(0.12), .clear],
                center: UnitPoint(x: 0.3, y: 0.22),
                startRadius: 4,
                endRadius: 260
            )

            VStack(spacing: 16) {
                VaultDial(remaining: $dialRemaining, size: 96)

                Text("私钥库")
                    .font(Theme.display(24, weight: .bold))
                    .foregroundStyle(Theme.titleGradient)
                    .tracking(2)

                Text("只存在本机的密码")
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.text3)
            }
        }
        .ignoresSafeArea()
    }
}