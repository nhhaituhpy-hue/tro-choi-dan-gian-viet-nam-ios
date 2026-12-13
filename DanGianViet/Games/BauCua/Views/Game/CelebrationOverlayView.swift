import SwiftUI

/// Lớp hiệu ứng hò reo rực rỡ (pháo sáng vàng, cánh hoa bay, bong bóng reo hò của trẻ con sân đình
/// và dải sắc phong đỏ vàng) khi xuất hiện 2 mặt hoặc 3 mặt giống nhau!
struct CelebrationOverlayView: View {
    let roll: RollResult
    let tier: OutcomeTier
    let token: UUID

    @State private var animateBurst = false

    private var isTriple: Bool {
        if case .tripleMatch = tier { return true }
        return false
    }

    private var kidBubbles: [(text: String, xRatio: CGFloat, yRatio: CGFloat, rot: Double)] {
        if isTriple {
            return [
                ("HOAN HÔ!", 0.20, 0.30, -8),
                ("BA MẶT LUÔN KÌA!", 0.80, 0.28, 6),
                ("ĐỈNH QUÁ ĐI!", 0.22, 0.66, 6),
                ("TAM BẢO RỒI!", 0.78, 0.64, -6)
            ]
        } else {
            return [
                ("HOAN HÔ!", 0.21, 0.32, -7),
                ("HAY QUÁ!", 0.79, 0.30, 6),
                ("RA ĐÔI RỒI!", 0.77, 0.62, -5)
            ]
        }
    }

    var body: some View {
        GeometryReader { geo in
            ZStack {
                // 1. Cánh hoa mai & tia sáng vàng bung tỏa từ đĩa sứ chính giữa chiếu
                let originX = geo.size.width * 0.50
                let originY = geo.size.height * 0.46
                let particleCount = isTriple ? 22 : 14

                ForEach(0..<particleCount, id: \.self) { idx in
                    let angle = (Double(idx) / Double(particleCount)) * 2.0 * .pi + Double(idx % 3) * 0.12
                    let distance = (isTriple ? 175.0 : 128.0) + Double((idx * 29) % 55)
                    let dx = cos(angle) * distance
                    let dy = sin(angle) * distance

                    Circle()
                        .fill(idx % 2 == 0 ? FolkTheme.brightGold : FolkTheme.emberRed)
                        .frame(width: idx % 3 == 0 ? 10 : 7, height: idx % 3 == 0 ? 10 : 7)
                        .position(x: originX, y: originY)
                        .offset(
                            x: animateBurst ? dx : 0,
                            y: animateBurst ? dy : 0
                        )
                        .scaleEffect(animateBurst ? 0.35 : 1.15)
                        .opacity(animateBurst ? 0.0 : 0.95)
                        .animation(
                            .easeOut(duration: isTriple ? 1.55 : 1.25).delay(Double(idx % 4) * 0.05),
                            value: animateBurst
                        )
                }

                // 2. Các bong bóng tiếng trẻ con sân đình reo hò rộn ràng
                ForEach(Array(kidBubbles.enumerated()), id: \.offset) { idx, bubble in
                    HStack(spacing: 5) {
                        Image(systemName: isTriple ? "party.popper.fill" : "sparkles")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(FolkTheme.brightGold)
                        Text(bubble.text)
                            .font(.system(size: isTriple ? 13 : 12, weight: .black, design: .serif))
                            .foregroundStyle(FolkTheme.brightGold)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(
                        Capsule()
                            .fill(FolkTheme.lacquerRed.opacity(0.92))
                            .overlay(Capsule().strokeBorder(FolkTheme.goldBorderGradient, lineWidth: 1.5))
                            .shadow(color: Color.black.opacity(0.45), radius: 8, y: 4)
                    )
                    .rotationEffect(.degrees(bubble.rot))
                    .position(
                        x: geo.size.width * bubble.xRatio,
                        y: geo.size.height * bubble.yRatio
                    )
                    .offset(y: animateBurst ? -16 : 12)
                    .scaleEffect(animateBurst ? 1.0 : 0.65)
                    .opacity(animateBurst ? 1.0 : 0.0)
                    .animation(
                        .spring(response: 0.45, dampingFraction: 0.66).delay(Double(idx) * 0.11),
                        value: animateBurst
                    )
                }

                // 3. Dải sắc phong công bố 2 mặt / 3 mặt giống nhau phía trên đĩa sứ
                VStack(spacing: 3) {
                    HStack(spacing: 8) {
                        Image(systemName: isTriple ? "crown.fill" : "star.fill")
                            .font(.system(size: isTriple ? 18 : 15, weight: .bold))
                            .foregroundStyle(FolkTheme.brightGold)
                        Text(roll.celebrationHeadline)
                            .font(.system(size: isTriple ? 22 : 18, weight: .black, design: .serif))
                            .foregroundStyle(FolkTheme.brightGold)
                        Image(systemName: isTriple ? "crown.fill" : "star.fill")
                            .font(.system(size: isTriple ? 18 : 15, weight: .bold))
                            .foregroundStyle(FolkTheme.brightGold)
                    }
                    Text(roll.celebrationSubtitle)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(FolkTheme.parchment)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [
                                    FolkTheme.lacquerRed.opacity(0.96),
                                    Color(red: 0.44, green: 0.08, blue: 0.06).opacity(0.96)
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .strokeBorder(FolkTheme.goldBorderGradient, lineWidth: 2.2)
                        )
                        .shadow(color: Color.black.opacity(0.55), radius: 14, y: 6)
                )
                .position(x: geo.size.width * 0.50, y: max(76, geo.size.height * 0.14))
                .scaleEffect(animateBurst ? 1.0 : 0.72)
                .opacity(animateBurst ? 1.0 : 0.0)
                .animation(.spring(response: 0.42, dampingFraction: 0.68), value: animateBurst)
            }
            .allowsHitTesting(false)
            .id(token)
            .onAppear {
                animateBurst = false
                DispatchQueue.main.async {
                    animateBurst = true
                }
            }
        }
    }
}
