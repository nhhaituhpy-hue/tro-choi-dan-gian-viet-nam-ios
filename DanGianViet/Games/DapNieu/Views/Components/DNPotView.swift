import SwiftUI

/// Chiếc niêu đất nung đỏ truyền thống Việt Nam — TẤT CẢ các niêu treo đều đồng nhất màu sắc & kiểu dáng,
/// không có ký hiệu hay số bên ngoài để tạo sự bất ngờ hồi hộp mỗi khi đập vỡ!
struct DNPotView: View {
    let size: CGFloat

    var body: some View {
        ZStack {
            VStack(spacing: -size * 0.08) {
                // Miệng & cổ niêu đất có dây thừng gai buộc quanh cổ
                ZStack {
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color(red: 0.80, green: 0.37, blue: 0.17),
                                    Color(red: 0.50, green: 0.19, blue: 0.08)
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .frame(width: size * 0.56, height: size * 0.16)
                        .overlay(
                            Capsule().strokeBorder(Color(red: 0.36, green: 0.12, blue: 0.05), lineWidth: max(1, size * 0.02))
                        )

                    // Dây thừng buộc cổ niêu
                    Capsule()
                        .fill(Color(red: 0.78, green: 0.62, blue: 0.34))
                        .frame(width: size * 0.48, height: size * 0.065)
                        .offset(y: size * 0.08)
                }
                .zIndex(2)

                // Thân niêu đất nung tròn bầu bĩnh, bề mặt đất nung mộc mạc không ký hiệu
                ZStack {
                    Ellipse()
                        .fill(
                            RadialGradient(
                                colors: [
                                    Color(red: 0.88, green: 0.44, blue: 0.22),
                                    Color(red: 0.67, green: 0.27, blue: 0.12),
                                    Color(red: 0.42, green: 0.14, blue: 0.06)
                                ],
                                center: UnitPoint(x: 0.32, y: 0.28),
                                startRadius: size * 0.04,
                                endRadius: size * 0.54
                            )
                        )
                        .frame(width: size * 0.88, height: size * 0.76)
                        .overlay(
                            Ellipse().strokeBorder(Color(red: 0.38, green: 0.13, blue: 0.05), lineWidth: max(1.4, size * 0.025))
                        )
                        .shadow(color: Color.black.opacity(0.40), radius: size * 0.08, y: size * 0.06)

                    // Đường vân gốm bàn xoay mộc mạc ngang thân niêu
                    Capsule()
                        .fill(Color(red: 0.38, green: 0.12, blue: 0.04).opacity(0.28))
                        .frame(width: size * 0.74, height: max(1.5, size * 0.024))
                        .offset(y: -size * 0.06)

                    Capsule()
                        .fill(Color(red: 0.96, green: 0.64, blue: 0.42).opacity(0.22))
                        .frame(width: size * 0.68, height: max(1.2, size * 0.018))
                        .offset(y: size * 0.04)

                    // Ánh sáng nổi 3D tự nhiên trên mặt đất nung
                    Ellipse()
                        .fill(Color.white.opacity(0.24))
                        .frame(width: size * 0.22, height: size * 0.36)
                        .rotationEffect(.degrees(-22))
                        .offset(x: -size * 0.20, y: -size * 0.08)
                }
            }
        }
        .frame(width: size, height: size)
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

/// Biểu tượng minh họa Đập Niêu Đất thu nhỏ dùng trên thẻ Sảnh Chính & Menu (3 niêu đất nung đồng bộ).
struct DNMiniPotPreview: View {
    let potSize: CGFloat

    var body: some View {
        HStack(spacing: 4) {
            DNPotView(size: potSize * 0.92)
                .rotationEffect(.degrees(-8))
            DNPotView(size: potSize * 1.12)
            DNPotView(size: potSize * 0.92)
                .rotationEffect(.degrees(8))
        }
    }
}
