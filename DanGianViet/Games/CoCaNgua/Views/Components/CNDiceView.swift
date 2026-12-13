import SwiftUI

/// Viên xúc xắc ngà voi truyền thống Việt Nam (chấm 1 và 4 màu son đỏ, chấm 2-3-5-6 màu mực tàu).
struct CNDiceView: View {
    let value: Int
    let size: CGFloat
    let spinCount: Int
    let isRolling: Bool
    let isHighlightedForTap: Bool

    @State private var pulse = false

    var body: some View {
        let clamped = min(6, max(1, value))
        let corner = size * 0.22

        ZStack {
            // Hào quang nhắc người chơi bấm tung xúc xắc
            if isHighlightedForTap {
                RoundedRectangle(cornerRadius: corner + 5, style: .continuous)
                    .stroke(FolkTheme.brightGold, lineWidth: 3)
                    .frame(width: size + 12, height: size + 12)
                    .scaleEffect(pulse ? 1.08 : 0.96)
                    .opacity(pulse ? 0.35 : 0.95)
                    .shadow(color: FolkTheme.brightGold, radius: 8)
            }

            // Thân xúc xắc ngà voi
            RoundedRectangle(cornerRadius: corner, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 0.99, green: 0.97, blue: 0.92),
                            Color(red: 0.94, green: 0.89, blue: 0.78),
                            Color(red: 0.85, green: 0.78, blue: 0.65)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: size, height: size)
                .overlay(
                    RoundedRectangle(cornerRadius: corner, style: .continuous)
                        .strokeBorder(
                            LinearGradient(
                                colors: [Color.white.opacity(0.95), FolkTheme.warmGold.opacity(0.7), FolkTheme.inkBrown.opacity(0.45)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: max(1.6, size * 0.04)
                        )
                )
                .shadow(color: Color.black.opacity(0.45), radius: 6, y: 4)

            // Lưới 3×3 hiển thị chấm xúc xắc
            pipsView(for: clamped)
                .frame(width: size * 0.72, height: size * 0.72)
        }
        .rotationEffect(.degrees(isRolling ? Double((spinCount % 4) * 90 + (spinCount % 2 == 0 ? 18 : -18)) : 0))
        .scaleEffect(isRolling ? 1.08 : 1.0)
        .animation(.spring(response: 0.22, dampingFraction: 0.6), value: spinCount)
        .onAppear { updatePulse(active: isHighlightedForTap) }
        .onChange(of: isHighlightedForTap) { active in updatePulse(active: active) }
    }

    private func updatePulse(active: Bool) {
        if active {
            pulse = false
            withAnimation(.easeInOut(duration: 0.75).repeatForever(autoreverses: true)) {
                pulse = true
            }
        } else {
            withAnimation(.easeOut(duration: 0.15)) { pulse = false }
        }
    }

    @ViewBuilder
    private func pipsView(for face: Int) -> some View {
        // Quy ước truyền thống Á Đông: mặt 1 và mặt 4 chấm đỏ son!
        let isRedFace = (face == 1 || face == 4)
        let pipColor = isRedFace
            ? Color(red: 0.80, green: 0.11, blue: 0.11)
            : Color(red: 0.14, green: 0.10, blue: 0.08)
        let pipSize = face == 1 ? size * 0.25 : size * 0.165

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
                                    .fill(
                                        RadialGradient(
                                            colors: [pipColor.opacity(0.9), pipColor],
                                            center: .topLeading,
                                            startRadius: 1,
                                            endRadius: pipSize * 0.7
                                        )
                                    )
                                    .frame(width: pipSize, height: pipSize)
                                    .shadow(color: Color.white.opacity(0.4), radius: 0.5, y: 0.6)
                            }
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                }
            }
        }
    }
}
