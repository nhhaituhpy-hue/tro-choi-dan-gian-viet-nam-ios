import SwiftUI

/// Viên xúc xắc ngà gỗ cổ truyền Việt Nam (mặt 1 và 4 chấm đỏ son ta, mặt 2-3-5-6 chấm mực tàu)
/// với hiệu ứng xoay lật mượt mà 60fps, không bao giờ hiện vòng xoay loading.
struct CNDiceView: View {
    let value: Int
    let size: CGFloat
    let spinCount: Int
    let isRolling: Bool
    let isHighlightedForTap: Bool

    @State private var pulse = false

    var body: some View {
        let clamped = min(6, max(1, value))
        let corner = size * 0.21
        let tiltAngle: Double = isRolling ? Double((spinCount % 2 == 0 ? 16 : -16)) : 0
        let spinDegrees: Double = isRolling ? Double(spinCount * 68) : 0

        ZStack {
            // Hào quang vàng nhắc bấm tung xúc xắc khi tới lượt bạn
            if isHighlightedForTap {
                RoundedRectangle(cornerRadius: corner + 5, style: .continuous)
                    .stroke(FolkTheme.brightGold, lineWidth: 2.8)
                    .frame(width: size + 12, height: size + 12)
                    .scaleEffect(pulse ? 1.07 : 0.96)
                    .opacity(pulse ? 0.35 : 0.95)
                    .shadow(color: FolkTheme.brightGold.opacity(0.85), radius: 7)
            }

            // Đế bóng gỗ trầm
            RoundedRectangle(cornerRadius: corner, style: .continuous)
                .fill(Color.black.opacity(isRolling ? 0.25 : 0.45))
                .frame(width: size * 0.94, height: size * 0.94)
                .offset(y: isRolling ? 9 : 4)
                .blur(radius: isRolling ? 4 : 2)

            // Khối xúc xắc ngà cổ chạm khắc mờ (matte antique bone/ivory, không bóng nhựa)
            ZStack {
                RoundedRectangle(cornerRadius: corner, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 0.96, green: 0.92, blue: 0.83),
                                Color(red: 0.90, green: 0.83, blue: 0.70),
                                Color(red: 0.80, green: 0.71, blue: 0.56)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .overlay(
                        // Mặt chạm lõm tinh tế ở tâm viên xúc xắc gỗ ngà
                        Circle()
                            .fill(Color(red: 0.97, green: 0.93, blue: 0.85).opacity(0.45))
                            .padding(size * 0.08)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: corner, style: .continuous)
                            .strokeBorder(
                                LinearGradient(
                                    colors: [FolkTheme.parchment, FolkTheme.warmGold.opacity(0.75), FolkTheme.inkBrown.opacity(0.55)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: max(1.6, size * 0.042)
                            )
                    )

                pipsView(for: clamped)
                    .frame(width: size * 0.72, height: size * 0.72)
            }
            .frame(width: size, height: size)
            .rotation3DEffect(.degrees(tiltAngle), axis: (x: 1, y: 0.6, z: 0))
            .rotationEffect(.degrees(spinDegrees))
            .scaleEffect(isRolling ? 1.07 : 1.0)
            .offset(y: isRolling ? -4 : 0)
            .animation(.interactiveSpring(response: 0.14, dampingFraction: 0.72), value: spinCount)
            .animation(.spring(response: 0.22, dampingFraction: 0.62), value: isRolling)
        }
        .onAppear { updatePulse(active: isHighlightedForTap) }
        .onChange(of: isHighlightedForTap) { active in updatePulse(active: active) }
    }

    private func updatePulse(active: Bool) {
        if active {
            pulse = false
            withAnimation(.easeInOut(duration: 0.72).repeatForever(autoreverses: true)) {
                pulse = true
            }
        } else {
            withAnimation(.easeOut(duration: 0.14)) { pulse = false }
        }
    }

    @ViewBuilder
    private func pipsView(for face: Int) -> some View {
        // Xúc xắc dân gian Á Đông: mặt 1 & 4 khắc son đỏ, các mặt khác khắc mực tàu trầm
        let isRedFace = (face == 1 || face == 4)
        let pipColor = isRedFace
            ? Color(red: 0.68, green: 0.12, blue: 0.10)
            : Color(red: 0.18, green: 0.11, blue: 0.07)
        let pipSize = face == 1 ? size * 0.26 : size * 0.165

        let activePositions: Set<Int> = {
            switch face {
            case 1: return [4]
            case 2: return [2, 6]
            case 3: return [2, 4, 6]
            case 4: return [0, 2, 6, 8]
            case 5: return [0, 2, 4, 6, 8]
            default: return [0, 2, 3, 5, 6, 8]
            }
        }()

        VStack(spacing: 0) {
            ForEach(0..<3, id: \.self) { row in
                HStack(spacing: 0) {
                    ForEach(0..<3, id: \.self) { col in
                        let idx = row * 3 + col
                        ZStack {
                            if activePositions.contains(idx) {
                                Circle()
                                    .fill(pipColor)
                                    .overlay(
                                        Circle()
                                            .strokeBorder(Color.black.opacity(0.25), lineWidth: 0.7)
                                    )
                                    .frame(width: pipSize, height: pipSize)
                            }
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                }
            }
        }
    }
}
