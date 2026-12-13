import CoreText
import SwiftUI

/// Bộ nạp font Hán Thư viết tay (`CTHanThuBrush.ttf` — Yuji Boku brush calligraphy) đảm bảo hiển thị chuẩn trên mọi thiết bị iOS.
enum CTCalligraphyFont {
    private static let postScriptName = "YujiBoku-Regular"
    private static var didAttemptRegister = false

    static func registerIfNeeded() {
        guard !didAttemptRegister else { return }
        didAttemptRegister = true
        let candidates = [
            Bundle.main.url(forResource: "CTHanThuBrush", withExtension: "ttf", subdirectory: "Fonts"),
            Bundle.main.url(forResource: "CTHanThuBrush", withExtension: "ttf")
        ].compactMap { $0 }

        for url in candidates {
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
    }

    static func hanThu(size: CGFloat) -> Font {
        registerIfNeeded()
        return .custom(postScriptName, size: size)
    }
}

/// Quân Cờ Tướng 3D tiện gỗ trắc/gỗ hương khắc chìm chuyên nghiệp với nét chữ Hán Thư viết tay sinh động.
struct CTPieceView: View {
    let piece: CTPiece
    let size: CGFloat
    let scriptStyle: CTPieceScriptStyle
    let isSelected: Bool
    let isMoving: Bool
    let isLastMoved: Bool
    let isInCheck: Bool
    let isCapturableTarget: Bool

    @State private var checkPulse = false

    var body: some View {
        let ink = piece.side.inkColor
        let isLifted = isSelected || isMoving
        let cylinderThickness = max(3.4, size * 0.125)
        let liftOffset: CGFloat = isMoving ? -size * 0.20 : (isSelected ? -size * 0.13 : 0)

        let sideRimLight = piece.side == .red
            ? Color(red: 0.56, green: 0.24, blue: 0.12)
            : Color(red: 0.34, green: 0.25, blue: 0.17)
        let sideRimDark = piece.side == .red
            ? Color(red: 0.24, green: 0.08, blue: 0.04)
            : Color(red: 0.13, green: 0.09, blue: 0.06)

        ZStack {
            // Hào quang cảnh báo đỏ khi Tướng bị Chiếu, hoặc hào quang vàng khi được chọn
            if isInCheck {
                Circle()
                    .stroke(FolkTheme.emberRed, lineWidth: max(2.8, size * 0.10))
                    .frame(width: size * 1.28, height: size * 1.28)
                    .scaleEffect(checkPulse ? 1.18 : 0.96)
                    .opacity(checkPulse ? 0.30 : 0.98)
                    .shadow(color: Color.red.opacity(0.95), radius: 8)
            } else if isSelected {
                Circle()
                    .stroke(FolkTheme.brightGold, lineWidth: max(2.4, size * 0.085))
                    .frame(width: size * 1.18, height: size * 1.18)
                    .shadow(color: FolkTheme.brightGold.opacity(0.95), radius: 7)
            } else if isCapturableTarget {
                Circle()
                    .stroke(FolkTheme.emberRed, style: StrokeStyle(lineWidth: max(2.4, size * 0.08), dash: [4, 2.5]))
                    .frame(width: size * 1.18, height: size * 1.18)
            } else if isLastMoved {
                Circle()
                    .stroke(FolkTheme.warmGold.opacity(0.88), lineWidth: max(1.8, size * 0.06))
                    .frame(width: size * 1.12, height: size * 1.12)
            }

            // 1. Bóng đổ 3D thực tế trên mặt bàn gỗ (tách xa và mờ dần khi quân được nhấc lên di chuyển!)
            Ellipse()
                .fill(Color.black.opacity(isLifted ? 0.34 : 0.54))
                .frame(width: size * (isLifted ? 1.04 : 0.98), height: size * (isLifted ? 0.88 : 0.92))
                .blur(radius: isLifted ? 4.5 : 2.0)
                .offset(
                    x: isLifted ? size * 0.06 : size * 0.03,
                    y: isLifted ? cylinderThickness + size * 0.14 : cylinderThickness + size * 0.05
                )

            // 2. Thân trụ 3D + Mặt gỗ tiện khắc chìm
            ZStack {
                // Thành trụ gỗ 3D phía dưới tạo chiều dày quân cờ thật (Cylinder Side Wall)
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [sideRimLight, sideRimDark, Color(red: 0.14, green: 0.07, blue: 0.03)],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: size, height: size)
                    .overlay(
                        Circle()
                            .strokeBorder(Color.black.opacity(0.45), lineWidth: 0.8)
                    )
                    .offset(y: cylinderThickness)

                // Lớp chuyển tiếp thân gỗ giữa (tạo vát cạnh tròn mềm mại như tiện máy gỗ thật)
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 0.72, green: 0.52, blue: 0.29),
                                sideRimLight,
                                sideRimDark
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: size, height: size)
                    .offset(y: cylinderThickness * 0.52)

                // Mặt trên vát cạnh ngoài (Beveled Lathe Rim bắt sáng đèn lồng từ trên-trái)
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 0.97, green: 0.90, blue: 0.74),
                                Color(red: 0.85, green: 0.72, blue: 0.49),
                                Color(red: 0.62, green: 0.45, blue: 0.24)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: size, height: size)
                    .overlay(
                        Circle()
                            .strokeBorder(sideRimDark.opacity(0.75), lineWidth: max(1.0, size * 0.032))
                    )

                // Lòng mặt gỗ tiện lõm nhẹ vào trong (Concave Medallion Dish — ánh sáng ngược ở dưới-phải!)
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                Color(red: 0.95, green: 0.88, blue: 0.71),
                                Color(red: 0.89, green: 0.79, blue: 0.59),
                                Color(red: 0.77, green: 0.63, blue: 0.42)
                            ],
                            center: UnitPoint(x: 0.58, y: 0.60),
                            startRadius: size * 0.04,
                            endRadius: size * 0.48
                        )
                    )
                    .frame(width: size * 0.86, height: size * 0.86)
                    .overlay(
                        // Bóng lõm nhẹ trên-trái + bắt sáng ấm dưới-phải tạo cảm giác khắc chìm thật
                        Circle()
                            .strokeBorder(
                                LinearGradient(
                                    colors: [
                                        Color.black.opacity(0.32),
                                        Color.clear,
                                        Color.white.opacity(0.45)
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: max(1.2, size * 0.04)
                            )
                    )

                // Vòng vân gỗ mịn đồng tâm kiểu gỗ tiện thủ công
                Circle()
                    .strokeBorder(Color(red: 0.52, green: 0.34, blue: 0.16).opacity(0.14), lineWidth: 0.7)
                    .frame(width: size * 0.64, height: size * 0.64)

                // Viền hoa văn khắc chìm (Debossed Groove Ring) màu son ta / mực tàu
                ZStack {
                    // Cạnh bắt sáng dưới-phải của rãnh khắc
                    Circle()
                        .strokeBorder(Color.white.opacity(0.42), lineWidth: max(1.0, size * 0.038))
                        .offset(x: 0.6, y: 0.7)
                    // Rãnh màu chính
                    Circle()
                        .strokeBorder(ink.opacity(0.88), lineWidth: max(1.2, size * 0.042))
                }
                .frame(width: size * 0.79, height: size * 0.79)

                Circle()
                    .strokeBorder(ink.opacity(0.32), lineWidth: 0.65)
                    .frame(width: size * 0.71, height: size * 0.71)

                // Chữ Hán Thư viết tay / Chữ Việt khắc chìm 3D trên lòng gỗ!
                engravedLabel(ink: ink)
            }
            .offset(y: liftOffset)
            .scaleEffect(isMoving ? 1.12 : (isSelected ? 1.08 : 1.0))
        }
        .frame(width: size * 1.16, height: size * 1.20)
        .onAppear {
            CTCalligraphyFont.registerIfNeeded()
            updatePulse(active: isInCheck)
        }
        .onChange(of: isInCheck) { active in updatePulse(active: active) }
    }

    @ViewBuilder
    private func engravedLabel(ink: Color) -> some View {
        switch scriptStyle {
        case .traditionalHan:
            let ch = piece.type.hanCharacter(for: piece.side)
            let fontSize = max(13, size * 0.54)
            ZStack {
                // Cạnh sáng khắc chìm (bottom-right wood catchlight)
                Text(ch)
                    .font(CTCalligraphyFont.hanThu(size: fontSize))
                    .foregroundStyle(Color(red: 0.99, green: 0.95, blue: 0.85).opacity(0.68))
                    .offset(x: 0.7, y: 0.9)
                // Bóng rãnh khắc sâu (top-left inner shadow)
                Text(ch)
                    .font(CTCalligraphyFont.hanThu(size: fontSize))
                    .foregroundStyle(Color.black.opacity(0.36))
                    .offset(x: -0.45, y: -0.5)
                // Mực son ta / mực tàu đổ đầy nét khắc thư pháp
                Text(ch)
                    .font(CTCalligraphyFont.hanThu(size: fontSize))
                    .foregroundStyle(ink)
            }
            .offset(y: -size * 0.02)

        case .hanWithVietnameseSub:
            let ch = piece.type.hanCharacter(for: piece.side)
            let fontSize = max(12, size * 0.44)
            VStack(spacing: -max(1.5, size * 0.05)) {
                ZStack {
                    Text(ch)
                        .font(CTCalligraphyFont.hanThu(size: fontSize))
                        .foregroundStyle(Color.white.opacity(0.55))
                        .offset(x: 0.5, y: 0.7)
                    Text(ch)
                        .font(CTCalligraphyFont.hanThu(size: fontSize))
                        .foregroundStyle(ink)
                }
                Text(piece.type.vietnameseShortName)
                    .font(.system(size: max(6.5, size * 0.165), weight: .heavy, design: .serif))
                    .foregroundStyle(ink.opacity(0.9))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }

        case .pureVietnamese:
            let label = piece.type.vietnameseUpperBadge
            let fontSize = max(7.5, size * 0.24)
            ZStack {
                Text(label)
                    .font(.system(size: fontSize, weight: .black, design: .serif))
                    .foregroundStyle(Color.white.opacity(0.55))
                    .offset(x: 0.5, y: 0.7)
                Text(label)
                    .font(.system(size: fontSize, weight: .black, design: .serif))
                    .foregroundStyle(ink)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.65)
            .frame(width: size * 0.66)
        }
    }

    private func updatePulse(active: Bool) {
        if active {
            checkPulse = false
            withAnimation(.easeInOut(duration: 0.52).repeatForever(autoreverses: true)) {
                checkPulse = true
            }
        } else {
            withAnimation(.easeOut(duration: 0.14)) { checkPulse = false }
        }
    }
}

/// Quân Cờ Tướng gỗ 3D nhỏ gọn dùng cho Sảnh Chính & Khay quân đã ăn.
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
            isMoving: false,
            isLastMoved: false,
            isInCheck: false,
            isCapturableTarget: false
        )
        .frame(width: size, height: size)
    }
}
