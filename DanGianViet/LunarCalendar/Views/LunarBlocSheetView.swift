import SwiftUI
#if os(iOS)
import UIKit
#endif

/// Tờ Lịch Bloc Treo Tường Việt Nam với hiệu ứng lật tờ 3D chân thực (xé/lật lên xem ngày tới, gập xuống xem ngày trước).
struct LunarBlocSheetView: View {
    let dayInfo: VietnameseCalendarDayInfo
    let isToday: Bool
    let offsetFromToday: Int
    let compact: Bool
    let onStepDay: (Int) -> Void

    @State private var departingInfo: VietnameseCalendarDayInfo? = nil
    @State private var flipProgress: CGFloat = 0
    @State private var flipDirection: Int = 1 // +1: lật tới (xé lên), -1: lật lùi (gập xuống)
    @State private var dragProgress: CGFloat = 0
    @State private var isAnimatingFlip = false

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let headerH = max(compact ? 40 : 54, min(compact ? 48 : 66, h * 0.165))
            let sheetH = max(120, h - headerH)

            VStack(spacing: 0) {
                // Đốc lịch gỗ sơn mài đỏ viền vàng đồng + đinh tán đồng
                blocHeader(width: w, height: headerH)

                // Phần tờ giấy xé lịch có rãnh răng cưa và hiệu ứng lật 3D
                ZStack(alignment: .top) {
                    // Tờ nền nằm dưới (lộ ra khi xé tờ trên lên)
                    paperLeaf(
                        info: (isAnimatingFlip && flipDirection < 0 && departingInfo != nil)
                            ? (departingInfo ?? dayInfo)
                            : dayInfo,
                        width: w,
                        height: sheetH,
                        isUnderneath: isAnimatingFlip || dragProgress > 0.02
                    )

                    // Tờ lịch đang lật (khi bấm nút lật tới / lùi)
                    if isAnimatingFlip, let animInfo = (flipDirection > 0 ? departingInfo : Optional(dayInfo)) {
                        let angle: Double = flipDirection > 0
                            ? Double(flipProgress) * 108.0
                            : Double(1.0 - flipProgress) * 108.0
                        let opacityVal: Double = flipDirection > 0
                            ? max(0.0, 1.0 - Double(max(0, flipProgress - 0.55)) * 2.2)
                            : min(1.0, Double(flipProgress) * 2.4 + 0.18)

                        paperLeaf(info: animInfo, width: w, height: sheetH, isUnderneath: false)
                            .overlay(
                                LinearGradient(
                                    colors: [
                                        Color.black.opacity(0.0),
                                        Color.black.opacity(0.22 * Double(sin(min(1.0, flipProgress) * .pi)))
                                    ],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                                .allowsHitTesting(false)
                            )
                            .rotation3DEffect(
                                .degrees(angle),
                                axis: (x: 1, y: 0.06, z: 0),
                                anchor: .top,
                                anchorZ: 0,
                                perspective: 0.44
                            )
                            .opacity(opacityVal)
                            .allowsHitTesting(false)
                    } else if dragProgress > 0.005 {
                        // Tờ lịch đang được tay người dùng kéo lật trực tiếp
                        paperLeaf(info: dayInfo, width: w, height: sheetH, isUnderneath: false)
                            .rotation3DEffect(
                                .degrees(Double(dragProgress) * 62.0),
                                axis: (x: 1, y: 0.05, z: 0),
                                anchor: .top,
                                anchorZ: 0,
                                perspective: 0.45
                            )
                            .shadow(color: Color.black.opacity(0.28 * Double(dragProgress)), radius: 10, y: 8)
                            .allowsHitTesting(false)
                    }
                }
                .frame(width: w, height: sheetH)
                .clipped()
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 16)
                        .onChanged { value in
                            guard !isAnimatingFlip else { return }
                            let dy = -value.translation.height
                            let dx = -value.translation.width
                            let primary = abs(dy) >= abs(dx) ? dy : dx
                            if primary > 0 {
                                dragProgress = min(1.0, max(0.0, primary / 130.0))
                            } else {
                                dragProgress = 0
                            }
                        }
                        .onEnded { value in
                            guard !isAnimatingFlip else { return }
                            let dy = -value.translation.height
                            let dx = -value.translation.width
                            let primary = abs(dy) >= abs(dx) ? dy : dx
                            withAnimation(.easeOut(duration: 0.16)) {
                                dragProgress = 0
                            }
                            if primary > 42 {
                                triggerAnimatedStep(1)
                            } else if primary < -42 {
                                triggerAnimatedStep(-1)
                            }
                        }
                )
            }
            .frame(width: w, height: h)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(FolkTheme.goldBorderGradient, lineWidth: 2.2)
            )
            .shadow(color: Color.black.opacity(0.5), radius: 14, y: 6)
        }
        .onChange(of: dayInfo.solar.julianDay) { _ in
            // Nếu ngày đổi từ bên ngoài (chọn ô lịch tháng / nút điều hướng) mà chưa chạy animation -> vẫn đồng bộ sạch
            if !isAnimatingFlip {
                departingInfo = nil
            }
        }
    }

    /// Kích hoạt hiệu ứng lật tờ lịch 3D (gọi từ gesture hoặc từ bên ngoài qua `onStepDay`).
    func triggerAnimatedStep(_ delta: Int) {
        guard delta != 0, !isAnimatingFlip else { return }
        #if os(iOS)
        let haptic = UIImpactFeedbackGenerator(style: .light)
        haptic.impactOccurred()
        #endif
        HubFluteBGMPlayer.shared.playUITap()

        departingInfo = dayInfo
        flipDirection = delta > 0 ? 1 : -1
        flipProgress = 0
        isAnimatingFlip = true

        onStepDay(delta)

        withAnimation(.timingCurve(0.24, 0.84, 0.34, 1.0, duration: 0.42)) {
            flipProgress = 1.0
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.44) {
            isAnimatingFlip = false
            departingInfo = nil
            flipProgress = 0
        }
    }

    // MARK: - Header Gỗ Sơn Mài Đỏ

    private func blocHeader(width: CGFloat, height: CGFloat) -> some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.68, green: 0.12, blue: 0.10),
                    Color(red: 0.46, green: 0.07, blue: 0.06)
                ],
                startPoint: .top,
                endPoint: .bottom
            )

            // Hai đinh tán đồng giữ gáy lịch bloc
            HStack {
                rivetView
                Spacer()
                rivetView
            }
            .padding(.horizontal, compact ? 14 : 20)

            VStack(spacing: compact ? 1 : 2) {
                HStack(spacing: 5) {
                    Text("THÁNG \(dayInfo.solar.month) • \(String(dayInfo.solar.year))")
                        .font(.system(size: compact ? 11 : 13.5, weight: .black, design: .serif))
                        .tracking(1.0)
                        .foregroundStyle(FolkTheme.brightGold)

                    if !isToday {
                        Text(offsetFromToday > 0 ? "+\(offsetFromToday)N" : "\(offsetFromToday)N")
                            .font(.system(size: compact ? 8.5 : 10, weight: .black, design: .rounded))
                            .foregroundStyle(FolkTheme.lacquerRed)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 1.5)
                            .background(Capsule().fill(FolkTheme.brightGold))
                    }
                }

                Text("Năm \(dayInfo.yearCanChi) \(dayInfo.zodiacSymbol)")
                    .font(.system(size: compact ? 9.5 : 11.5, weight: .semibold))
                    .foregroundStyle(FolkTheme.parchment.opacity(0.92))
                    .lineLimit(1)
            }
            .padding(.horizontal, 34)
        }
        .frame(width: width, height: height)
        .overlay(alignment: .bottom) {
            // Đường răng cưa xé lịch truyền thống
            HStack(spacing: 4) {
                ForEach(0..<26, id: \.self) { _ in
                    Capsule()
                        .fill(FolkTheme.brightGold.opacity(0.55))
                        .frame(width: 4, height: 1.5)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 8)
            .padding(.bottom, 1)
        }
    }

    private var rivetView: some View {
        Circle()
            .fill(
                RadialGradient(
                    colors: [FolkTheme.brightGold, FolkTheme.warmGold, FolkTheme.darkWood],
                    center: .topLeading,
                    startRadius: 1,
                    endRadius: 8
                )
            )
            .frame(width: compact ? 9 : 11, height: compact ? 9 : 11)
            .overlay(Circle().strokeBorder(Color.black.opacity(0.35), lineWidth: 0.8))
    }

    // MARK: - Tờ Giấy Lịch

    private func paperLeaf(
        info: VietnameseCalendarDayInfo,
        width: CGFloat,
        height: CGFloat,
        isUnderneath: Bool
    ) -> some View {
        let dayColor = info.isRedDay ? FolkTheme.lacquerRed : FolkTheme.inkBrown
        let bigNumSize: CGFloat = compact ? max(46, min(68, height * 0.34)) : max(68, min(98, height * 0.35))

        return ZStack(alignment: .bottomTrailing) {
            LinearGradient(
                colors: [
                    Color(red: 0.99, green: 0.96, blue: 0.89),
                    Color(red: 0.95, green: 0.89, blue: 0.77)
                ],
                startPoint: .top,
                endPoint: .bottom
            )

            // Khung viền hoa văn mảnh truyền thống trên giấy dó
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(FolkTheme.lacquerRed.opacity(0.20), lineWidth: 1)
                .padding(compact ? 6 : 9)

            VStack(spacing: compact ? 3 : 6) {
                // Dòng Thứ + Huy hiệu Hoàng Đạo / Hắc Đạo
                HStack(spacing: 6) {
                    Text(info.solar.weekdayName.uppercased())
                        .font(.system(size: compact ? 11 : 13.5, weight: .black, design: .serif))
                        .tracking(1.1)
                        .foregroundStyle(dayColor)

                    Spacer(minLength: 4)

                    HStack(spacing: 3) {
                        Circle()
                            .fill(info.auspiciousStatus.isHoangDao ? FolkTheme.jadeGreen : FolkTheme.subtleInk.opacity(0.7))
                            .frame(width: 6, height: 6)
                        Text(info.auspiciousStatus.isHoangDao ? "Hoàng Đạo" : "Hắc Đạo")
                            .font(.system(size: compact ? 9 : 10.5, weight: .bold))
                            .foregroundStyle(info.auspiciousStatus.isHoangDao ? FolkTheme.jadeGreen : FolkTheme.subtleInk)
                    }
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2.5)
                    .background(
                        Capsule()
                            .fill(
                                (info.auspiciousStatus.isHoangDao ? FolkTheme.jadeGreen : FolkTheme.subtleInk)
                                    .opacity(0.12)
                            )
                    )
                }
                .padding(.horizontal, compact ? 12 : 16)
                .padding(.top, compact ? 7 : 10)

                // Ngày lễ nổi bật (nếu có)
                if let holiday = info.primaryHoliday {
                    HStack(spacing: 4) {
                        Image(systemName: holiday.isLunar ? "sparkles" : "star.fill")
                            .font(.system(size: compact ? 8.5 : 10))
                        Text(holiday.title)
                            .font(.system(size: compact ? 9.5 : 11, weight: .bold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }
                    .foregroundStyle(FolkTheme.brightGold)
                    .padding(.horizontal, 9)
                    .padding(.vertical, compact ? 2.5 : 3.5)
                    .background(Capsule().fill(FolkTheme.lacquerRed))
                    .padding(.horizontal, 12)
                }

                Spacer(minLength: 0)

                // Số ngày Dương lịch lớn
                Text("\(info.solar.day)")
                    .font(.system(size: bigNumSize, weight: .black, design: .serif))
                    .foregroundStyle(dayColor)
                    .shadow(color: dayColor.opacity(0.12), radius: 2, y: 2)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .contentTransition(.numericText(countsDown: flipDirection < 0))

                // Khối Âm Lịch trung tâm (nổi bật đỏ son – vàng đồng)
                HStack(spacing: compact ? 8 : 12) {
                    VStack(spacing: 1) {
                        Text("\(info.lunar.day)")
                            .font(.system(size: compact ? 20 : 28, weight: .black, design: .serif))
                            .foregroundStyle(FolkTheme.lacquerRed)
                        Text(info.lunar.isMung1 ? "Mùng 1" : (info.lunar.isRam ? "Rằm" : "Âm lịch"))
                            .font(.system(size: compact ? 8 : 9.5, weight: .bold))
                            .foregroundStyle(FolkTheme.lacquerRed.opacity(0.85))
                    }
                    .frame(minWidth: compact ? 42 : 54)
                    .padding(.vertical, compact ? 3 : 5)
                    .padding(.horizontal, compact ? 6 : 8)
                    .background(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(FolkTheme.lacquerRed.opacity(0.09))
                            .overlay(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .strokeBorder(FolkTheme.lacquerRed.opacity(0.38), lineWidth: 1)
                            )
                    )

                    VStack(alignment: .leading, spacing: compact ? 1.5 : 2.5) {
                        Text("\(info.lunar.vietnameseMonthName) (\(info.lunar.isFullMonth ? "Đủ" : "Thiếu"))")
                            .font(.system(size: compact ? 10.5 : 13, weight: .bold, design: .serif))
                            .foregroundStyle(FolkTheme.inkBrown)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)

                        Text("Ngày \(info.dayCanChi) • Tháng \(info.monthCanChi)")
                            .font(.system(size: compact ? 9 : 11, weight: .semibold))
                            .foregroundStyle(FolkTheme.subtleInk)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)

                        Text("Tiết \(info.solarTerm)\(info.isSolarTermStartDay ? " (Giao tiết)" : "")")
                            .font(.system(size: compact ? 8.5 : 10, weight: .medium))
                            .foregroundStyle(FolkTheme.lacquerRed.opacity(0.85))
                            .lineLimit(1)
                    }
                }
                .padding(.horizontal, compact ? 12 : 16)

                Spacer(minLength: 0)

                // Ca dao – Tục ngữ cuối tờ lịch
                VStack(spacing: compact ? 2 : 3) {
                    Rectangle()
                        .fill(FolkTheme.warmGold.opacity(0.45))
                        .frame(height: 0.8)
                        .padding(.horizontal, compact ? 16 : 24)

                    Text("“\(info.proverb)”")
                        .font(.system(size: compact ? 9.5 : 11.5, weight: .medium, design: .serif))
                        .italic()
                        .foregroundStyle(FolkTheme.subtleInk)
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                        .minimumScaleFactor(0.78)
                        .padding(.horizontal, compact ? 14 : 20)
                }
                .padding(.bottom, compact ? 8 : 12)
            }
            .frame(width: width, height: height)

            // Góc giấy khẽ cong lên ở góc phải dưới gợi ý "lật tờ lịch"
            PaperCornerCurlShape()
                .fill(
                    LinearGradient(
                        colors: [Color(red: 0.85, green: 0.77, blue: 0.62), Color(red: 0.98, green: 0.95, blue: 0.87)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: compact ? 20 : 26, height: compact ? 20 : 26)
                .shadow(color: Color.black.opacity(0.22), radius: 2, x: -1, y: -1)
                .opacity(isUnderneath ? 0.35 : 0.95)
        }
        .frame(width: width, height: height)
        .brightness(isUnderneath ? -0.04 : 0)
    }
}

/// Hình tam giác góc giấy khẽ vểnh lên cho tờ Lịch Bloc.
struct PaperCornerCurlShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.addQuadCurve(
            to: CGPoint(x: rect.maxX, y: rect.minY),
            control: CGPoint(x: rect.minX + rect.width * 0.25, y: rect.minY + rect.height * 0.25)
        )
        path.closeSubpath()
        return path
    }
}

/// Biểu tượng tờ Lịch Bloc thu nhỏ đặt trên Thẻ Lịch Âm ở Sảnh Chính (`HubHomeView`).
struct LunarMiniBlocPreview: View {
    let dayInfo: VietnameseCalendarDayInfo
    let compact: Bool

    var body: some View {
        let w: CGFloat = compact ? 52 : 68
        let h: CGFloat = compact ? 58 : 76

        VStack(spacing: 0) {
            Text("THÁNG \(dayInfo.solar.month)")
                .font(.system(size: compact ? 6.5 : 8, weight: .black, design: .serif))
                .foregroundStyle(FolkTheme.brightGold)
                .frame(width: w, height: compact ? 15 : 19)
                .background(FolkTheme.lacquerRed)

            VStack(spacing: 1) {
                Text("\(dayInfo.solar.day)")
                    .font(.system(size: compact ? 20 : 26, weight: .black, design: .serif))
                    .foregroundStyle(dayInfo.isRedDay ? FolkTheme.lacquerRed : FolkTheme.inkBrown)
                    .lineLimit(1)
                Text(dayInfo.lunar.shortBadgeText)
                    .font(.system(size: compact ? 6.5 : 8, weight: .bold))
                    .foregroundStyle(FolkTheme.lacquerRed)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            .frame(width: w, height: h - (compact ? 15 : 19))
            .background(FolkTheme.parchmentGradient)
        }
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(FolkTheme.goldBorderGradient, lineWidth: 1.4)
        )
        .shadow(color: Color.black.opacity(0.45), radius: 5, y: 3)
    }
}
