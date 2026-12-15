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

/// Cây gậy tre cột nơ đỏ dùng để vung đập niêu (kèm vòng vung mạnh & nơ đỏ phấp phới).
struct DNBambooStickView: View {
    let height: CGFloat
    let isSwinging: Bool

    var body: some View {
        ZStack(alignment: .top) {
            // Thân gậy tre có đốt tre xanh vàng ấm
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 0.88, green: 0.80, blue: 0.44),
                            Color(red: 0.64, green: 0.58, blue: 0.24),
                            Color(red: 0.44, green: 0.40, blue: 0.16)
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .frame(width: max(11, height * 0.14), height: height)
                .overlay(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .strokeBorder(Color(red: 0.30, green: 0.26, blue: 0.10), lineWidth: 1.2)
                )
                .overlay(
                    VStack(spacing: height * 0.24) {
                        Rectangle().fill(Color(red: 0.34, green: 0.30, blue: 0.12)).frame(height: 2)
                        Rectangle().fill(Color(red: 0.34, green: 0.30, blue: 0.12)).frame(height: 2)
                    }
                )
                .shadow(color: Color.black.opacity(0.45), radius: 5, y: 3)

            // Hai dải ruy-băng đỏ phấp phới theo lực vung gậy
            HStack(spacing: 2) {
                Capsule()
                    .fill(FolkTheme.lacquerRed)
                    .frame(width: max(5, height * 0.055), height: max(18, height * 0.22))
                    .rotationEffect(.degrees(isSwinging ? 38 : 16), anchor: .top)
                Capsule()
                    .fill(FolkTheme.emberRed)
                    .frame(width: max(5, height * 0.055), height: max(15, height * 0.18))
                    .rotationEffect(.degrees(isSwinging ? 52 : -14), anchor: .top)
            }
            .offset(x: isSwinging ? 6 : 2, y: height * 0.20)

            // Nút nơ đỏ hội làng cột đầu gậy
            Circle()
                .fill(FolkTheme.lacquerRed)
                .frame(width: max(15, height * 0.21), height: max(15, height * 0.21))
                .overlay(Circle().strokeBorder(FolkTheme.brightGold, lineWidth: 1.6))
                .offset(y: height * 0.14)
        }
        .scaleEffect(isSwinging ? 1.09 : 1.0, anchor: .bottom)
        .rotationEffect(.degrees(isSwinging ? -44 : 18), anchor: .bottom)
        .offset(y: isSwinging ? -height * 0.58 : 0)
        .animation(.spring(response: 0.16, dampingFraction: 0.50), value: isSwinging)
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
