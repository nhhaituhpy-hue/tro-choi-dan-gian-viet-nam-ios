import SwiftUI

/// Hình bóng quân Cá Ngựa truyền thống Việt Nam (đầu ngựa oai phong chạm khắc cổ điển).
struct CNHorseSilhouetteShape: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width
        let h = rect.height
        var p = Path()

        // Đế quân cờ
        p.move(to: CGPoint(x: w * 0.18, y: h * 0.92))
        p.addLine(to: CGPoint(x: w * 0.82, y: h * 0.92))
        p.addQuadCurve(to: CGPoint(x: w * 0.78, y: h * 0.80), control: CGPoint(x: w * 0.84, y: h * 0.84))
        // Lưng & bờm ngựa cong mềm mại
        p.addCurve(
            to: CGPoint(x: w * 0.68, y: h * 0.24),
            control1: CGPoint(x: w * 0.80, y: h * 0.56),
            control2: CGPoint(x: w * 0.82, y: h * 0.36)
        )
        // Tai ngựa dựng thẳng
        p.addLine(to: CGPoint(x: w * 0.58, y: h * 0.08))
        p.addLine(to: CGPoint(x: w * 0.48, y: h * 0.19))
        // Trán & mõm ngựa hướng sang trái
        p.addCurve(
            to: CGPoint(x: w * 0.16, y: h * 0.44),
            control1: CGPoint(x: w * 0.34, y: h * 0.22),
            control2: CGPoint(x: w * 0.20, y: h * 0.33)
        )
        p.addQuadCurve(to: CGPoint(x: w * 0.24, y: h * 0.54), control: CGPoint(x: w * 0.14, y: h * 0.52))
        // Cằm & cổ cong xuống ngực
        p.addQuadCurve(to: CGPoint(x: w * 0.45, y: h * 0.47), control: CGPoint(x: w * 0.36, y: h * 0.52))
        p.addCurve(
            to: CGPoint(x: w * 0.22, y: h * 0.80),
            control1: CGPoint(x: w * 0.42, y: h * 0.60),
            control2: CGPoint(x: w * 0.22, y: h * 0.66)
        )
        p.addQuadCurve(to: CGPoint(x: w * 0.18, y: h * 0.92), control: CGPoint(x: w * 0.16, y: h * 0.84))
        p.closeSubpath()
        return p
    }
}

/// Quân Cá Ngựa sơn mài 3D đặt trên bàn cờ, có hiệu ứng phát sáng khi tới lượt chọn & nhún nhảy parabol khi đi.
struct CNPieceView: View {
    let color: CNPlayerColor
    let size: CGFloat
    let isSelectable: Bool
    let isHopping: Bool
    let isHighlighted: Bool

    @State private var pulse = false

    var body: some View {
        ZStack {
            // Hào quang vàng nhấp nháy khi người chơi có thể chọn quân ngựa này
            if isSelectable {
                Circle()
                    .stroke(FolkTheme.brightGold, lineWidth: max(2.0, size * 0.11))
                    .frame(width: size * 1.26, height: size * 1.26)
                    .scaleEffect(pulse ? 1.16 : 0.94)
                    .opacity(pulse ? 0.35 : 0.98)
                    .shadow(color: FolkTheme.brightGold, radius: 5)
            } else if isHighlighted {
                Circle()
                    .stroke(FolkTheme.warmGold.opacity(0.85), lineWidth: max(1.6, size * 0.08))
                    .frame(width: size * 1.12, height: size * 1.12)
            }

            // Bóng đổ trên mặt bàn gỗ
            Ellipse()
                .fill(Color.black.opacity(isHopping ? 0.22 : 0.44))
                .frame(width: size * (isHopping ? 0.66 : 0.88), height: size * 0.32)
                .offset(y: size * 0.36)

            // Thân đế tròn sơn mài viền vàng
            ZStack {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [color.lightTint, color.primaryColor, color.deepColor],
                            center: UnitPoint(x: 0.32, y: 0.28),
                            startRadius: size * 0.05,
                            endRadius: size * 0.56
                        )
                    )
                    .frame(width: size * 0.92, height: size * 0.92)
                    .overlay(
                        Circle()
                            .strokeBorder(
                                LinearGradient(
                                    colors: [FolkTheme.brightGold, FolkTheme.warmGold, color.deepColor],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: max(1.4, size * 0.075)
                            )
                    )

                // Hình quân Cá Ngựa chạm khắc nổi ánh vàng ngà
                CNHorseSilhouetteShape()
                    .fill(
                        LinearGradient(
                            colors: [Color.white.opacity(0.96), FolkTheme.parchment, FolkTheme.warmGold.opacity(0.9)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .overlay(
                        CNHorseSilhouetteShape()
                            .stroke(color.deepColor.opacity(0.85), lineWidth: max(0.7, size * 0.032))
                    )
                    .frame(width: size * 0.66, height: size * 0.66)
                    .shadow(color: Color.black.opacity(0.35), radius: 1.5, y: 1)
            }
            .offset(y: isHopping ? -size * 0.44 : (isSelectable && pulse ? -size * 0.1 : 0))
            .scaleEffect(isHopping ? 1.18 : (isSelectable ? 1.07 : 1.0))
        }
        .frame(width: size * 1.25, height: size * 1.25)
        .onAppear {
            updatePulse(active: isSelectable)
        }
        .onChange(of: isSelectable) { active in
            updatePulse(active: active)
        }
    }

    private func updatePulse(active: Bool) {
        if active {
            pulse = false
            withAnimation(.easeInOut(duration: 0.68).repeatForever(autoreverses: true)) {
                pulse = true
            }
        } else {
            withAnimation(.easeOut(duration: 0.15)) {
                pulse = false
            }
        }
    }
}

/// Biểu tượng quân Cá Ngựa nhỏ gọn dùng cho Sảnh Chính & Bảng điểm.
struct CNMiniHorseIcon: View {
    let color: CNPlayerColor
    let size: CGFloat

    var body: some View {
        CNPieceView(
            color: color,
            size: size,
            isSelectable: false,
            isHopping: false,
            isHighlighted: false
        )
        .frame(width: size, height: size)
    }
}
