import SwiftUI

/// Quân Cờ Tướng gỗ tiện chạm khắc truyền thống Việt Nam (gỗ hương/gỗ trắc mờ ấm, viền tiện đồng tâm,
/// khắc chữ Hán son ta / mực tàu hoặc chữ Việt tùy chọn — hoàn toàn không bóng nhựa!).
struct CTPieceView: View {
    let piece: CTPiece
    let size: CGFloat
    let scriptStyle: CTPieceScriptStyle
    let isSelected: Bool
    let isLastMoved: Bool
    let isInCheck: Bool
    let isCapturableTarget: Bool

    @State private var checkPulse = false

    var body: some View {
        let ink = piece.side.inkColor
        let woodEdge = piece.side == .red
            ? Color(red: 0.48, green: 0.23, blue: 0.11)
            : Color(red: 0.25, green: 0.17, blue: 0.11)

        ZStack {
            // Hào quang cảnh báo đỏ khi Tướng đang bị Chiếu!
            if isInCheck {
                Circle()
                    .stroke(FolkTheme.emberRed, lineWidth: max(2.6, size * 0.10))
                    .frame(width: size * 1.24, height: size * 1.24)
                    .scaleEffect(checkPulse ? 1.14 : 0.96)
                    .opacity(checkPulse ? 0.35 : 0.98)
                    .shadow(color: Color.red.opacity(0.9), radius: 6)
            } else if isSelected {
                Circle()
                    .stroke(FolkTheme.brightGold, lineWidth: max(2.4, size * 0.085))
                    .frame(width: size * 1.16, height: size * 1.16)
                    .shadow(color: FolkTheme.brightGold.opacity(0.9), radius: 6)
            } else if isCapturableTarget {
                Circle()
                    .stroke(FolkTheme.emberRed, style: StrokeStyle(lineWidth: max(2.2, size * 0.08), dash: [4, 2.5]))
                    .frame(width: size * 1.16, height: size * 1.16)
            } else if isLastMoved {
                Circle()
                    .stroke(FolkTheme.warmGold.opacity(0.85), lineWidth: max(1.6, size * 0.06))
                    .frame(width: size * 1.10, height: size * 1.10)
            }

            // Bóng đổ tự nhiên trên mặt bàn gỗ
            Ellipse()
                .fill(Color.black.opacity(isSelected ? 0.30 : 0.46))
                .frame(width: size * 0.96, height: size * 0.86)
                .offset(y: isSelected ? size * 0.16 : size * 0.09)

            // Khối quân cờ gỗ tiện dày dặn
            ZStack {
                // Đế tiện gỗ gụ sẫm tạo độ dày quân cờ thật
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [woodEdge, FolkTheme.darkWood],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(width: size, height: size)
                    .offset(y: max(1.4, size * 0.055))

                // Mặt gỗ tiện màu vàng ngà cổ điển (matte antique boxwood, hoàn toàn không bóng nhựa)
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                Color(red: 0.95, green: 0.89, blue: 0.74),
                                Color(red: 0.88, green: 0.78, blue: 0.59),
                                Color(red: 0.76, green: 0.63, blue: 0.43)
                            ],
                            center: UnitPoint(x: 0.38, y: 0.32),
                            startRadius: size * 0.04,
                            endRadius: size * 0.58
                        )
                    )
                    .frame(width: size, height: size)
                    .overlay(
                        Circle()
                            .strokeBorder(woodEdge, lineWidth: max(1.4, size * 0.05))
                    )

                // Vòng tiện khắc âm đồng tâm màu son ta / mực tàu
                Circle()
                    .strokeBorder(ink.opacity(0.84), lineWidth: max(1.2, size * 0.042))
                    .frame(width: size * 0.82, height: size * 0.82)

                Circle()
                    .strokeBorder(ink.opacity(0.28), lineWidth: 0.65)
                    .frame(width: size * 0.74, height: size * 0.74)

                // Chữ chạm khắc trên mặt quân cờ
                labelContent(ink: ink)
            }
            .offset(y: isSelected ? -size * 0.09 : 0)
            .scaleEffect(isSelected ? 1.07 : 1.0)
        }
        .frame(width: size * 1.12, height: size * 1.12)
        .onAppear { updatePulse(active: isInCheck) }
        .onChange(of: isInCheck) { active in updatePulse(active: active) }
    }

    @ViewBuilder
    private func labelContent(ink: Color) -> some View {
        switch scriptStyle {
        case .traditionalHan:
            Text(piece.type.hanCharacter(for: piece.side))
                .font(.system(size: max(12, size * 0.50), weight: .bold, design: .serif))
                .foregroundStyle(ink)
                .shadow(color: Color.white.opacity(0.35), radius: 0.4, y: 0.6)

        case .hanWithVietnameseSub:
            VStack(spacing: -max(1, size * 0.04)) {
                Text(piece.type.hanCharacter(for: piece.side))
                    .font(.system(size: max(11, size * 0.42), weight: .bold, design: .serif))
                    .foregroundStyle(ink)
                Text(piece.type.vietnameseShortName)
                    .font(.system(size: max(6.5, size * 0.17), weight: .heavy, design: .serif))
                    .foregroundStyle(ink.opacity(0.88))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }

        case .pureVietnamese:
            Text(piece.type.vietnameseUpperBadge)
                .font(.system(size: max(7.5, size * 0.24), weight: .black, design: .serif))
                .foregroundStyle(ink)
                .lineLimit(1)
                .minimumScaleFactor(0.65)
                .frame(width: size * 0.68)
        }
    }

    private func updatePulse(active: Bool) {
        if active {
            checkPulse = false
            withAnimation(.easeInOut(duration: 0.55).repeatForever(autoreverses: true)) {
                checkPulse = true
            }
        } else {
            withAnimation(.easeOut(duration: 0.14)) { checkPulse = false }
        }
    }
}

/// Quân Cờ Tướng gỗ nhỏ gọn dùng cho Sảnh Chính & Khay quân đã ăn.
struct CTMiniPieceView: View {
    let side: CTSide
    let type: CTPieceType
    let size: CGFloat
    var scriptStyle: CTPieceScriptStyle = .traditionalHan

    var body: some View {
        CTPieceView(
            piece: CTPiece(id: 0, side: side, type: type),
            size: size,
            scriptStyle: scriptStyle,
            isSelected: false,
            isLastMoved: false,
            isInCheck: false,
            isCapturableTarget: false
        )
        .frame(width: size, height: size)
    }
}
