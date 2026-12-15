import SwiftUI

/// Chiếc niêu đất dân gian vẽ vector 3D sinh động (Niêu Đất Đỏ, Niêu Vàng Kho Báu, Niêu Rơm Vui Nhộn).
struct DNPotView: View {
    let kind: DNPotKind
    let size: CGFloat
    var isTargeted: Bool = false

    var body: some View {
        ZStack {
            // Hào quang nhẹ khi gậy tre lướt đúng vùng trúng niêu (giúp bé lớp 2 dễ canh nhịp!)
            if isTargeted && kind.isRewardPot {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                (kind == .gold ? FolkTheme.brightGold : Color.yellow).opacity(0.55),
                                Color.clear
                            ],
                            center: .center,
                            startRadius: size * 0.12,
                            endRadius: size * 0.72
                        )
                    )
                    .frame(width: size * 1.38, height: size * 1.38)
            }

            VStack(spacing: -size * 0.08) {
                // Miệng & cổ niêu đất có dây thừng buộc quanh cổ
                ZStack {
                    Capsule()
                        .fill(rimGradient)
                        .frame(width: size * 0.56, height: size * 0.16)
                        .overlay(
                            Capsule().strokeBorder(rimBorderColor, lineWidth: max(1, size * 0.02))
                        )

                    // Dây thừng buộc cổ niêu
                    Capsule()
                        .fill(Color(red: 0.78, green: 0.62, blue: 0.34))
                        .frame(width: size * 0.48, height: size * 0.065)
                        .offset(y: size * 0.08)
                }
                .zIndex(2)

                // Thân niêu tròn bầu bĩnh
                ZStack {
                    Ellipse()
                        .fill(bodyGradient)
                        .frame(width: size * 0.88, height: size * 0.76)
                        .overlay(
                            Ellipse().strokeBorder(bodyBorderColor, lineWidth: max(1.4, size * 0.026))
                        )
                        .shadow(color: Color.black.opacity(0.38), radius: size * 0.08, y: size * 0.06)

                    // Ánh sáng nổi 3D trên thân gốm
                    Ellipse()
                        .fill(Color.white.opacity(kind == .gold ? 0.42 : 0.24))
                        .frame(width: size * 0.22, height: size * 0.36)
                        .rotationEffect(.degrees(-22))
                        .offset(x: -size * 0.20, y: -size * 0.08)

                    // Hoa văn đặc trưng từng loại niêu
                    potEmblem
                }
            }
        }
        .frame(width: size, height: size)
    }

    private var bodyGradient: RadialGradient {
        switch kind {
        case .clay:
            return RadialGradient(
                colors: [
                    Color(red: 0.88, green: 0.44, blue: 0.22),
                    Color(red: 0.68, green: 0.27, blue: 0.12),
                    Color(red: 0.44, green: 0.15, blue: 0.06)
                ],
                center: UnitPoint(x: 0.32, y: 0.28),
                startRadius: size * 0.04,
                endRadius: size * 0.54
            )
        case .gold:
            return RadialGradient(
                colors: [
                    Color(red: 1.00, green: 0.94, blue: 0.56),
                    Color(red: 0.94, green: 0.70, blue: 0.16),
                    Color(red: 0.64, green: 0.40, blue: 0.05)
                ],
                center: UnitPoint(x: 0.32, y: 0.28),
                startRadius: size * 0.04,
                endRadius: size * 0.54
            )
        case .straw:
            return RadialGradient(
                colors: [
                    Color(red: 0.84, green: 0.78, blue: 0.58),
                    Color(red: 0.64, green: 0.57, blue: 0.38),
                    Color(red: 0.42, green: 0.36, blue: 0.22)
                ],
                center: UnitPoint(x: 0.35, y: 0.30),
                startRadius: size * 0.04,
                endRadius: size * 0.54
            )
        }
    }

    private var rimGradient: LinearGradient {
        switch kind {
        case .clay:
            return LinearGradient(
                colors: [Color(red: 0.82, green: 0.38, blue: 0.18), Color(red: 0.52, green: 0.20, blue: 0.09)],
                startPoint: .top,
                endPoint: .bottom
            )
        case .gold:
            return LinearGradient(
                colors: [FolkTheme.brightGold, Color(red: 0.72, green: 0.48, blue: 0.08)],
                startPoint: .top,
                endPoint: .bottom
            )
        case .straw:
            return LinearGradient(
                colors: [Color(red: 0.78, green: 0.70, blue: 0.48), Color(red: 0.50, green: 0.44, blue: 0.28)],
                startPoint: .top,
                endPoint: .bottom
            )
        }
    }

    private var rimBorderColor: Color {
        switch kind {
        case .clay: return Color(red: 0.38, green: 0.12, blue: 0.05)
        case .gold: return Color(red: 0.55, green: 0.32, blue: 0.04)
        case .straw: return Color(red: 0.34, green: 0.28, blue: 0.16)
        }
    }

    private var bodyBorderColor: Color {
        switch kind {
        case .clay: return FolkTheme.warmGold.opacity(0.65)
        case .gold: return Color.white.opacity(0.82)
        case .straw: return Color(red: 0.36, green: 0.30, blue: 0.18)
        }
    }

    @ViewBuilder
    private var potEmblem: some View {
        switch kind {
        case .clay:
            // Dải giấy đỏ dán thân niêu (nét đặc trưng hội làng!)
            ZStack {
                RoundedRectangle(cornerRadius: size * 0.05, style: .continuous)
                    .fill(FolkTheme.lacquerRed)
                    .frame(width: size * 0.30, height: size * 0.30)
                    .rotationEffect(.degrees(45))
                    .overlay(
                        RoundedRectangle(cornerRadius: size * 0.05, style: .continuous)
                            .strokeBorder(FolkTheme.brightGold, lineWidth: max(1, size * 0.02))
                            .rotationEffect(.degrees(45))
                    )
                Text("10")
                    .font(.system(size: size * 0.17, weight: .black, design: .rounded))
                    .foregroundStyle(FolkTheme.brightGold)
            }

        case .gold:
            VStack(spacing: 0) {
                Image(systemName: "star.fill")
                    .font(.system(size: size * 0.22, weight: .black))
                    .foregroundStyle(FolkTheme.lacquerRed)
                Text("+25")
                    .font(.system(size: size * 0.16, weight: .black, design: .rounded))
                    .foregroundStyle(FolkTheme.lacquerRed)
            }

        case .straw:
            // Niêu rơm có dấu hiệu rõ ràng bằng sợi rơm đan chéo & chữ "RƠM" để bé nhận biết vui!
            VStack(spacing: 1) {
                Image(systemName: "leaf.fill")
                    .font(.system(size: size * 0.18, weight: .bold))
                    .foregroundStyle(Color(red: 0.32, green: 0.26, blue: 0.12))
                Text("RƠM")
                    .font(.system(size: size * 0.13, weight: .black, design: .rounded))
                    .foregroundStyle(Color(red: 0.28, green: 0.22, blue: 0.10))
            }
        }
    }
}

/// Tính toán đường cong vung gậy tre liên tục chuẩn 60/120fps (C∞ mượt mà, KHÔNG khựng tại điểm chạm niêu!).
enum DNStickSwingMotion {
    static let windupDuration: Double = 0.08
    static let strikeFollowDuration: Double = 0.26
    static let returnDuration: Double = 0.26
    static let totalDuration: Double = windupDuration + strikeFollowDuration + returnDuration // 0.60s

    /// Đúng khoảnh khắc đầu gậy lướt qua góc -14° (chạm TRỰC DIỆN thân niêu đất ở vận tốc tối đa!).
    static let impactTimestamp: Double = 0.235

    struct Pose {
        let angleDegrees: Double
        let verticalOffsetRatio: CGFloat
        let ribbonTrailingDegrees: Double
    }

    static func evaluate(elapsed t: Double?) -> Pose {
        guard let t, t >= 0, t < totalDuration else {
            return Pose(angleDegrees: 26.0, verticalOffsetRatio: 0.0, ribbonTrailingDegrees: 14.0)
        }

        // Pha 1 (0.00s -> 0.08s): Lấy đà mượt mà (+26° -> +38°)
        if t < windupDuration {
            let u = t / windupDuration
            let e = 0.5 * (1.0 - cos(Double.pi * u))
            return Pose(
                angleDegrees: 26.0 + 12.0 * e,
                verticalOffsetRatio: CGFloat(0.025 * e),
                ribbonTrailingDegrees: 14.0 - 12.0 * e
            )
        }

        // Pha 2 (0.08s -> 0.34s): Một đường cong vung liên tục xuyên thẳng qua thân niêu (-14° lúc 0.235s) tới -42°!
        let t2 = t - windupDuration
        if t2 < strikeFollowDuration {
            let u = t2 / strikeFollowDuration
            let e = 0.5 * (1.0 - cos(Double.pi * u))
            let speedFactor = sin(Double.pi * u) // đạt đỉnh đúng lúc chạm niêu!
            return Pose(
                angleDegrees: 38.0 - 80.0 * e,
                verticalOffsetRatio: CGFloat(0.025 - 0.065 * speedFactor),
                ribbonTrailingDegrees: 14.0 + 48.0 * speedFactor
            )
        }

        // Pha 3 (0.34s -> 0.60s): Thu gậy êm ái về tư thế chuẩn bị (-42° -> +26°)
        let t3 = t2 - strikeFollowDuration
        let u = min(1.0, t3 / returnDuration)
        let e = 0.5 * (1.0 - cos(Double.pi * u))
        return Pose(
            angleDegrees: -42.0 + 68.0 * e,
            verticalOffsetRatio: CGFloat(0.025 * (1.0 - e)),
            ribbonTrailingDegrees: 14.0 - 10.0 * sin(Double.pi * u)
        )
    }
}

/// Cây gậy tre cột nơ đỏ nhận góc xoay trực tiếp từng khung hình từ TimelineView (60/120fps siêu mượt, không giật!).
struct DNBambooStickView: View {
    let length: CGFloat
    let pose: DNStickSwingMotion.Pose

    var body: some View {
        let stickWidth = max(11, min(20, length * 0.068))

        ZStack(alignment: .top) {
            // Thân gậy tre dài chạm tới thân niêu, có các đốt tre tự nhiên
            RoundedRectangle(cornerRadius: stickWidth * 0.45, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 0.90, green: 0.82, blue: 0.46),
                            Color(red: 0.66, green: 0.59, blue: 0.25),
                            Color(red: 0.44, green: 0.39, blue: 0.15)
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .frame(width: stickWidth, height: length)
                .overlay(
                    RoundedRectangle(cornerRadius: stickWidth * 0.45, style: .continuous)
                        .strokeBorder(Color(red: 0.30, green: 0.25, blue: 0.09), lineWidth: 1.2)
                )
                .overlay(
                    VStack(spacing: length * 0.19) {
                        ForEach(0..<4, id: \.self) { _ in
                            Rectangle()
                                .fill(Color(red: 0.32, green: 0.28, blue: 0.10))
                                .frame(height: 2.2)
                        }
                    }
                )
                .shadow(color: Color.black.opacity(0.45), radius: 6, y: 3)

            // Tay cầm bọc vải đỏ ở gốc gậy tre
            RoundedRectangle(cornerRadius: stickWidth * 0.45, style: .continuous)
                .fill(FolkTheme.lacquerRed)
                .frame(width: stickWidth * 1.12, height: length * 0.18)
                .overlay(
                    RoundedRectangle(cornerRadius: stickWidth * 0.45, style: .continuous)
                        .strokeBorder(FolkTheme.warmGold.opacity(0.8), lineWidth: 1.1)
                )
                .offset(y: length * 0.82)

            // Hai dải ruy-băng đỏ phấp phới mượt theo vận tốc đầu gậy
            HStack(spacing: 2) {
                Capsule()
                    .fill(FolkTheme.lacquerRed)
                    .frame(width: max(4.5, stickWidth * 0.34), height: max(18, length * 0.11))
                    .rotationEffect(.degrees(pose.ribbonTrailingDegrees), anchor: .top)
                Capsule()
                    .fill(FolkTheme.emberRed)
                    .frame(width: max(4.5, stickWidth * 0.34), height: max(14, length * 0.09))
                    .rotationEffect(.degrees(pose.ribbonTrailingDegrees * 1.25 - 12.0), anchor: .top)
            }
            .offset(x: 4, y: length * 0.12)

            // Nút nơ đỏ vàng hội làng cột gần đầu gậy
            Circle()
                .fill(FolkTheme.lacquerRed)
                .frame(width: max(14, stickWidth * 1.15), height: max(14, stickWidth * 1.15))
                .overlay(Circle().strokeBorder(FolkTheme.brightGold, lineWidth: 1.6))
                .offset(y: length * 0.08)
        }
        .rotationEffect(.degrees(pose.angleDegrees), anchor: .bottom)
        .offset(y: length * pose.verticalOffsetRatio)
    }
}

/// Biểu tượng minh họa Đập Niêu Đất thu nhỏ dùng trên thẻ Sảnh Chính & Menu.
struct DNMiniPotPreview: View {
    let potSize: CGFloat

    var body: some View {
        HStack(spacing: 4) {
            DNPotView(kind: .clay, size: potSize * 0.92)
                .rotationEffect(.degrees(-8))
            DNPotView(kind: .gold, size: potSize * 1.12, isTargeted: true)
            DNPotView(kind: .clay, size: potSize * 0.92)
                .rotationEffect(.degrees(8))
        }
    }
}
