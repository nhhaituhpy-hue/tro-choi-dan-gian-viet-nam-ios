import SwiftUI

/// Con cờ gỗ Lô Tô tròn chạm số nổi 3D (phong cách đồ gỗ truyền thống Việt Nam).
struct LTTokenView: View {
    let number: Int?
    let size: CGFloat
    var isRolling: Bool = false
    var pulseToken: Int = 0

    @State private var popScale: CGFloat = 1.0

    var body: some View {
        ZStack {
            // Bóng đổ mềm dưới con cờ
            Circle()
                .fill(Color.black.opacity(0.45))
                .frame(width: size, height: size)
                .offset(y: size * 0.06)
                .blur(radius: size * 0.06)

            // Vành gỗ ngoài tiện tròn
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            Color(red: 0.96, green: 0.85, blue: 0.62),
                            Color(red: 0.78, green: 0.57, blue: 0.30),
                            Color(red: 0.52, green: 0.33, blue: 0.14)
                        ],
                        center: UnitPoint(x: 0.34, y: 0.28),
                        startRadius: size * 0.06,
                        endRadius: size * 0.62
                    )
                )
                .frame(width: size, height: size)
                .overlay(
                    Circle()
                        .strokeBorder(FolkTheme.goldBorderGradient, lineWidth: max(2, size * 0.036))
                )

            // Rãnh khắc tròn bên trong mặt cờ gỗ
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            Color(red: 0.99, green: 0.94, blue: 0.80),
                            Color(red: 0.90, green: 0.77, blue: 0.52)
                        ],
                        center: UnitPoint(x: 0.38, y: 0.32),
                        startRadius: size * 0.04,
                        endRadius: size * 0.45
                    )
                )
                .frame(width: size * 0.80, height: size * 0.80)
                .overlay(
                    Circle()
                        .strokeBorder(FolkTheme.lacquerRed.opacity(0.68), lineWidth: max(1.4, size * 0.022))
                )

            // Số khắc son đỏ đậm nét (hoặc biểu tượng túi bốc khi chưa bốc số nào)
            if let number {
                Text("\(number)")
                    .font(.system(size: size * 0.40, weight: .black, design: .serif))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [
                                Color(red: 0.74, green: 0.12, blue: 0.10),
                                Color(red: 0.48, green: 0.06, blue: 0.06)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .shadow(color: Color.white.opacity(0.65), radius: 0.6, y: 0.8)
                    .minimumScaleFactor(0.7)
            } else {
                VStack(spacing: 1) {
                    Image(systemName: "sparkles")
                        .font(.system(size: size * 0.22, weight: .bold))
                        .foregroundStyle(FolkTheme.lacquerRed)
                    Text("1–90")
                        .font(.system(size: size * 0.16, weight: .black, design: .serif))
                        .foregroundStyle(FolkTheme.inkBrown)
                }
            }
        }
        .frame(width: size, height: size)
        .scaleEffect(popScale)
        .rotationEffect(.degrees(isRolling ? -8 : 0))
        .animation(.easeInOut(duration: 0.09), value: isRolling)
        .onChange(of: pulseToken) { _ in
            popScale = 1.14
            withAnimation(.spring(response: 0.34, dampingFraction: 0.56)) {
                popScale = 1.0
            }
        }
        .accessibilityLabel(number.map { "Con số \($0)" } ?? "Chưa bốc số")
    }
}

/// Biểu tượng thu nhỏ Lô Tô dùng cho thẻ Sảnh Chính và Menu (3 con cờ gỗ 18 • 68 • 90).
struct LTMiniTokensPreview: View {
    let tokenSize: CGFloat

    var body: some View {
        HStack(spacing: -tokenSize * 0.14) {
            LTTokenView(number: 18, size: tokenSize * 0.92)
                .rotationEffect(.degrees(-10))
            LTTokenView(number: 68, size: tokenSize * 1.08)
                .zIndex(2)
            LTTokenView(number: 90, size: tokenSize * 0.92)
                .rotationEffect(.degrees(10))
        }
    }
}
