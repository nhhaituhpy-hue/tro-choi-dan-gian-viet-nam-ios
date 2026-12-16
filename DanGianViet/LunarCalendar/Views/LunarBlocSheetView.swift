import SwiftUI
#if os(iOS)
import UIKit
#endif

/// Bảng màu giấy bãi bằng & mực in typo cổ điển (Lịch Bloc Việt Nam thập niên 1980–1990).
enum VintageBlocPalette {
    /// Mực xanh chàm truyền thống cho Thứ Hai – Thứ Bảy.
    static let indigoInk = Color(red: 0.17, green: 0.24, blue: 0.44)
    /// Mực đỏ son cổ điển cho Chủ Nhật và các Ngày Lễ lớn.
    static let vermilionInk = Color(red: 0.64, green: 0.14, blue: 0.12)
    /// Màu giấy in nổi ngược trên nền dải mực.
    static let reversePaper = Color(red: 0.90, green: 0.82, blue: 0.66)
    /// Tông giấy bãi bằng ấm cổ điển.
    static let paperTop = Color(red: 0.89, green: 0.81, blue: 0.66)
    static let paperMid = Color(red: 0.85, green: 0.75, blue: 0.58)
    static let paperBottom = Color(red: 0.81, green: 0.69, blue: 0.50)
    static let creaseShadow = Color(red: 0.36, green: 0.25, blue: 0.13)

    static func ink(for info: VietnameseCalendarDayInfo) -> Color {
        info.isRedDay ? vermilionInk : indigoInk
    }
}

/// Tờ Lịch Bloc Việt Nam cổ điển (giấy bãi bằng, mực xanh chàm / đỏ son, dải Tháng Việt–Anh + số ngày trong năm,
/// số ngày Dương lịch cực lớn, dải Thứ chữ T có trục chữ Hán dọc 星期一..日, cột Âm lịch tiếng Việt & chữ Hán cổ điển)
/// kèm hiệu ứng xé/lật tờ 3D mượt mà.
struct LunarBlocSheetView: View {
    let dayInfo: VietnameseCalendarDayInfo
    let isToday: Bool
    let offsetFromToday: Int
    let compact: Bool
    let onStepDay: (Int) -> Void

    @State private var departingInfo: VietnameseCalendarDayInfo? = nil
    @State private var flipProgress: CGFloat = 0
    @State private var flipDirection: Int = 1 // +1: xé/lật lên xem ngày tới, -1: gập xuống xem ngày trước
    @State private var dragProgress: CGFloat = 0
    @State private var isAnimatingFlip = false

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height

            ZStack(alignment: .top) {
                // Tờ nền nằm ngay dưới (lộ ra khi tờ trên bị xé lật lên)
                vintageBlocLeaf(
                    info: (isAnimatingFlip && flipDirection < 0 && departingInfo != nil)
                        ? (departingInfo ?? dayInfo)
                        : dayInfo,
                    width: w,
                    height: h,
                    isUnderneath: isAnimatingFlip || dragProgress > 0.02,
                    showOffsetStamp: !isToday
                )

                // Tờ đang lật 3D quanh mép rãnh xé phía trên
                if isAnimatingFlip, let animInfo = (flipDirection > 0 ? departingInfo : Optional(dayInfo)) {
                    let angle: Double = flipDirection > 0
                        ? Double(flipProgress) * 108.0
                        : Double(1.0 - flipProgress) * 108.0
                    let opacityVal: Double = flipDirection > 0
                        ? max(0.0, 1.0 - Double(max(0, flipProgress - 0.55)) * 2.2)
                        : min(1.0, Double(flipProgress) * 2.4 + 0.18)

                    vintageBlocLeaf(
                        info: animInfo,
                        width: w,
                        height: h,
                        isUnderneath: false,
                        showOffsetStamp: false
                    )
                    .overlay(
                        LinearGradient(
                            colors: [
                                Color.black.opacity(0.0),
                                Color.black.opacity(0.24 * Double(sin(min(1.0, flipProgress) * .pi)))
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                        .allowsHitTesting(false)
                    )
                    .rotation3DEffect(
                        .degrees(angle),
                        axis: (x: 1, y: 0.05, z: 0),
                        anchor: .top,
                        anchorZ: 0,
                        perspective: 0.44
                    )
                    .opacity(opacityVal)
                    .allowsHitTesting(false)
                } else if dragProgress > 0.005 {
                    // Tờ lịch đang được tay kéo lật trực tiếp
                    vintageBlocLeaf(
                        info: dayInfo,
                        width: w,
                        height: h,
                        isUnderneath: false,
                        showOffsetStamp: !isToday
                    )
                    .rotation3DEffect(
                        .degrees(Double(dragProgress) * 60.0),
                        axis: (x: 1, y: 0.05, z: 0),
                        anchor: .top,
                        anchorZ: 0,
                        perspective: 0.45
                    )
                    .shadow(color: Color.black.opacity(0.30 * Double(dragProgress)), radius: 10, y: 8)
                    .allowsHitTesting(false)
                }
            }
            .frame(width: w, height: h)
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
            .shadow(color: Color.black.opacity(0.55), radius: 14, y: 7)
        }
        .onChange(of: dayInfo.solar.julianDay) { _ in
            if !isAnimatingFlip {
                departingInfo = nil
            }
        }
    }

    func triggerAnimatedStep(_ delta: Int) {
        guard delta != 0, !isAnimatingFlip else { return }
        #if os(iOS)
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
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

    // MARK: - Tờ Lịch Bloc Giấy Bãi Bằng Cổ Điển

    private func vintageBlocLeaf(
        info: VietnameseCalendarDayInfo,
        width: CGFloat,
        height: CGFloat,
        isUnderneath: Bool,
        showOffsetStamp: Bool
    ) -> some View {
        let ink = VintageBlocPalette.ink(for: info)
        let reverse = VintageBlocPalette.reversePaper
        let padX: CGFloat = max(4, min(10, width * 0.025))
        let topBarH: CGFloat = max(compact ? 21 : 28, min(compact ? 27 : 38, height * 0.095))
        let midBarH: CGFloat = max(compact ? 22 : 29, min(compact ? 28 : 39, height * 0.098))
        let pillarW: CGFloat = max(compact ? 22 : 29, min(compact ? 28 : 38, width * 0.115))
        let bigNumSize: CGFloat = max(compact ? 56 : 86, min(compact ? 86 : 138, height * 0.34))
        let lunarNumSize: CGFloat = max(compact ? 24 : 34, min(compact ? 36 : 52, height * 0.135))
        let hanziBigSize: CGFloat = max(compact ? 22 : 31, min(compact ? 33 : 48, height * 0.125))
        let bottomSectionH: CGFloat = max(compact ? 74 : 112, height * 0.325)

        return ZStack(alignment: .top) {
            // Nền giấy bãi bằng có vân giấy, nếp gấp nhẹ & vết thời gian tinh tế
            VintageNewsprintPaperBackground(seed: info.solar.julianDay)

            // Rãnh xé răng cưa tinh tế ở mép trên tờ lịch
            VStack(spacing: 0) {
                HStack(spacing: 3) {
                    ForEach(0..<34, id: \.self) { _ in
                        Circle()
                            .fill(VintageBlocPalette.creaseShadow.opacity(0.28))
                            .frame(width: 2.2, height: 2.2)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 2.5)
                .padding(.bottom, 2)

                // 1. DẢI NGANG TRÊN: THÁNG VIỆT • (SỐ NGÀY TRONG NĂM) • ENGLISH MONTH
                ZStack {
                    // Dải mực đặc + viền kẻ mảnh trên dưới kiểu in typo cũ
                    VStack(spacing: 1.5) {
                        Rectangle().fill(ink.opacity(0.85)).frame(height: 1)
                        Rectangle().fill(ink.opacity(0.92)).frame(height: max(14, topBarH - 5))
                        Rectangle().fill(ink.opacity(0.85)).frame(height: 1)
                    }

                    HStack(spacing: 0) {
                        Text(info.solar.vietnameseMonthWordsUppercase)
                            .font(.system(size: compact ? 9.5 : 13.5, weight: .heavy, design: .rounded))
                            .tracking(0.4)
                            .foregroundStyle(reverse)
                            .lineLimit(1)
                            .minimumScaleFactor(0.65)
                            .frame(maxWidth: .infinity)

                        // Huy hiệu tròn trắng giấy ở chính giữa ghi số thứ tự ngày trong năm (VD: 251)
                        ZStack {
                            Circle()
                                .fill(VintageBlocPalette.paperTop)
                                .frame(width: topBarH * 0.94, height: topBarH * 0.94)
                                .overlay(
                                    Circle().strokeBorder(ink, lineWidth: 1.4)
                                )
                                .overlay(
                                    Circle().strokeBorder(ink.opacity(0.55), lineWidth: 0.6).padding(2.2)
                                )

                            Text("\(info.solar.dayOfYear)")
                                .font(.system(size: compact ? 8.5 : 11.5, weight: .black, design: .rounded))
                                .foregroundStyle(ink)
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)
                        }
                        .frame(width: topBarH * 1.1)

                        Text(info.solar.englishMonthUppercase)
                            .font(.system(size: compact ? 9.5 : 13.5, weight: .heavy, design: .rounded))
                            .tracking(0.5)
                            .foregroundStyle(reverse)
                            .lineLimit(1)
                            .minimumScaleFactor(0.65)
                            .frame(maxWidth: .infinity)
                    }
                    .padding(.horizontal, 4)
                }
                .frame(height: topBarH)

                // 2. PHẦN TRÊN GIỮA: SỐ NGÀY DƯƠNG LỊCH CỰC LỚN + THÔNG TIN TIẾT KHÍ / SỰ KIỆN / GIỜ TỐT
                ZStack(alignment: .topLeading) {
                    VStack(spacing: compact ? 1 : 3) {
                        Spacer(minLength: 0)

                        // Số ngày Dương lịch khổng lồ đậm nét như chữ in chì trên tờ lịch cũ
                        Text("\(info.solar.day)")
                            .font(.system(size: bigNumSize, weight: .black, design: .rounded))
                            .foregroundStyle(ink.opacity(0.92))
                            .shadow(color: ink.opacity(0.14), radius: 1, y: 1)
                            .lineLimit(1)
                            .minimumScaleFactor(0.55)
                            .padding(.vertical, compact ? -6 : -10)
                            .contentTransition(.numericText(countsDown: flipDirection < 0))

                        // Dải thông tin giữa tờ lịch (Tiết khí / Ngày lễ / Ca dao / Hoàng đạo)
                        VStack(spacing: compact ? 1.5 : 2.5) {
                            Text(middleHeadline(for: info))
                                .font(.system(size: compact ? 9 : 12, weight: .black, design: .serif))
                                .tracking(0.6)
                                .foregroundStyle(ink.opacity(0.92))
                                .lineLimit(1)
                                .minimumScaleFactor(0.72)

                            Text(middleDescription(for: info))
                                .font(.system(size: compact ? 8 : 10.5, weight: .medium, design: .serif))
                                .foregroundStyle(ink.opacity(0.86))
                                .multilineTextAlignment(.center)
                                .lineLimit(2)
                                .minimumScaleFactor(0.74)
                                .padding(.horizontal, compact ? 8 : 14)

                            // Dòng chân khối giữa (tương tự dòng NƯỚC LỚN • Vũng Tàu trong ảnh mẫu)
                            HStack(spacing: 4) {
                                Text(info.auspiciousStatus.isHoangDao ? "HOÀNG ĐẠO" : "HẮC ĐẠO")
                                    .font(.system(size: compact ? 7.5 : 9.5, weight: .black, design: .serif))
                                Text("•")
                                Text(topGoodHoursSummary(info))
                                    .font(.system(size: compact ? 7.5 : 9.5, weight: .semibold, design: .serif))
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.72)
                            }
                            .foregroundStyle(ink.opacity(0.84))
                            .padding(.horizontal, compact ? 6 : 12)
                        }

                        Spacer(minLength: compact ? 2 : 4)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                    // Con dấu mực nhỏ góc trên trái khi người dùng đang lật xem trước/sau ngày hôm nay
                    if showOffsetStamp && offsetFromToday != 0 {
                        Text(offsetFromToday > 0 ? "+\(offsetFromToday) NGÀY" : "\(offsetFromToday) NGÀY")
                            .font(.system(size: compact ? 7.5 : 9.5, weight: .black, design: .rounded))
                            .foregroundStyle(VintageBlocPalette.vermilionInk)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 2)
                            .overlay(
                                RoundedRectangle(cornerRadius: 4, style: .continuous)
                                    .strokeBorder(VintageBlocPalette.vermilionInk.opacity(0.8), lineWidth: 1.1)
                            )
                            .rotationEffect(.degrees(-7))
                            .padding(.top, compact ? 4 : 7)
                            .padding(.leading, compact ? 6 : 10)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                // 3. DẢI NGANG GIỮA (CHỮ T): THỨ TIẾNG VIỆT • BIỂU TƯỢNG CỔ ĐIỂN • ENGLISH WEEKDAY
                ZStack {
                    Rectangle()
                        .fill(ink.opacity(0.92))

                    HStack(spacing: 0) {
                        Text(info.solar.weekdayName.uppercased())
                            .font(.system(size: compact ? 11.5 : 16, weight: .black, design: .rounded))
                            .tracking(0.6)
                            .foregroundStyle(reverse)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                            .frame(maxWidth: .infinity)

                        // Biểu tượng sách mở & mặt trời / bánh xe cổ điển ngay đỉnh trụ chữ T (giống ảnh mẫu!)
                        VintageCalendarCenterEmblem(size: midBarH * 0.86, ink: ink, paper: reverse)
                            .frame(width: pillarW)

                        Text(info.solar.englishWeekdayUppercase)
                            .font(.system(size: compact ? 11.5 : 16, weight: .black, design: .rounded))
                            .tracking(0.6)
                            .foregroundStyle(reverse)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                            .frame(maxWidth: .infinity)
                    }
                    .padding(.horizontal, 4)
                }
                .frame(height: midBarH)

                // 4. PHẦN DƯỚI CHIA 2 CỘT BỞI TRỤ CHỮ HÁN DỌC (星期一 ... 星期日)
                HStack(alignment: .stretch, spacing: 0) {
                    // CỘT TRÁI: ÂM LỊCH TIẾNG VIỆT
                    VStack(spacing: compact ? 1 : 2.5) {
                        Text(info.lunar.vintageMonthHeaderUppercase)
                            .font(.system(size: compact ? 8.5 : 11.5, weight: .black, design: .rounded))
                            .foregroundStyle(ink.opacity(0.92))
                            .lineLimit(1)
                            .minimumScaleFactor(0.68)

                        Text("Tháng \(info.monthCanChi)")
                            .font(.system(size: compact ? 8 : 10.5, weight: .semibold, design: .serif))
                            .foregroundStyle(ink.opacity(0.86))
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)

                        Spacer(minLength: 0)

                        // Con giáp ngày (in mực đơn sắc) + Số ngày Âm lịch cỡ lớn
                        HStack(alignment: .center, spacing: compact ? 4 : 7) {
                            VintageZodiacInkSeal(
                                chiIndex: info.dayChiIndex,
                                inkColor: ink,
                                size: compact ? 22 : 30
                            )

                            Text("\(info.lunar.day)")
                                .font(.system(size: lunarNumSize, weight: .black, design: .rounded))
                                .foregroundStyle(ink.opacity(0.94))
                                .lineLimit(1)
                                .minimumScaleFactor(0.65)
                                .contentTransition(.numericText(countsDown: flipDirection < 0))
                        }

                        Spacer(minLength: 0)

                        VStack(spacing: compact ? 0.5 : 1.5) {
                            Text("Giờ \(info.firstHourCanChi)")
                                .font(.system(size: compact ? 7.5 : 10, weight: .semibold, design: .serif))
                            Text("Ngày \(info.dayCanChi)")
                                .font(.system(size: compact ? 7.5 : 10, weight: .semibold, design: .serif))
                            Text("Năm \(info.yearCanChi.uppercased())")
                                .font(.system(size: compact ? 8 : 10.5, weight: .black, design: .rounded))
                        }
                        .foregroundStyle(ink.opacity(0.90))
                        .lineLimit(1)
                        .minimumScaleFactor(0.72)
                    }
                    .padding(.vertical, compact ? 4 : 7)
                    .padding(.horizontal, compact ? 3 : 6)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                    // TRỤ MỰC DỌC Ở CHÍNH GIỮA: 星期一 ... 星期日 (nối liền với dải Thứ phía trên thành chữ T!)
                    VStack(spacing: compact ? 2 : 5) {
                        Spacer(minLength: 0)
                        ForEach(Array(info.solar.hanziWeekdayChars.enumerated()), id: \.offset) { _, ch in
                            Text(ch)
                                .font(CTCalligraphyFont.hanThu(size: compact ? 14 : 20))
                                .foregroundStyle(reverse)
                                .lineLimit(1)
                        }
                        Spacer(minLength: 0)
                    }
                    .frame(width: pillarW)
                    .frame(maxHeight: .infinity)
                    .background(ink.opacity(0.92))

                    // CỘT PHẢI: ÂM LỊCH CHỮ HÁN CỔ ĐIỂN (đọc từ phải sang trái y như tờ lịch 1990!)
                    VStack(spacing: compact ? 1 : 2.5) {
                        Text(info.hanziYearMonthLineRTL)
                            .font(.system(size: compact ? 8.5 : 11.5, weight: .bold, design: .serif))
                            .tracking(0.4)
                            .foregroundStyle(ink.opacity(0.92))
                            .lineLimit(1)
                            .minimumScaleFactor(0.68)

                        Text(info.hanziMonthCanChiLineRTL)
                            .font(.system(size: compact ? 8 : 10.5, weight: .semibold, design: .serif))
                            .tracking(0.5)
                            .foregroundStyle(ink.opacity(0.86))
                            .lineLimit(1)

                        Spacer(minLength: 0)

                        // Ngày âm lịch bằng nét bút lông Hán Thư cỡ lớn (VD: 十二 / 八初)
                        Text(info.hanziLunarDayRTL)
                            .font(CTCalligraphyFont.hanThu(size: hanziBigSize))
                            .foregroundStyle(ink.opacity(0.94))
                            .lineLimit(1)
                            .minimumScaleFactor(0.62)

                        Spacer(minLength: 0)

                        VStack(spacing: compact ? 1 : 2) {
                            Text(info.hanziHourAndDayLineRTL)
                                .font(.system(size: compact ? 7.5 : 10, weight: .bold, design: .serif))
                                .lineLimit(1)
                                .minimumScaleFactor(0.68)

                            Text(info.hanziSolarTermsFooterRTL)
                                .font(.system(size: compact ? 7 : 9.2, weight: .semibold, design: .serif))
                                .lineLimit(1)
                                .minimumScaleFactor(0.62)
                        }
                        .foregroundStyle(ink.opacity(0.88))
                    }
                    .padding(.vertical, compact ? 4 : 7)
                    .padding(.horizontal, compact ? 3 : 6)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                .frame(height: bottomSectionH)
            }
            .padding(.horizontal, padX)
            .padding(.bottom, compact ? 5 : 8)
            .frame(width: width, height: height)

            // Đường gập giấy ngang cổ điển ở giữa tờ lịch (rất nhẹ, tạo chiều sâu tờ giấy thật)
            VStack(spacing: 0) {
                Spacer()
                Rectangle()
                    .fill(
                        LinearGradient(
                            colors: [
                                Color.clear,
                                VintageBlocPalette.creaseShadow.opacity(0.14),
                                Color.white.opacity(0.16),
                                Color.clear
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(height: 6)
                Spacer()
            }
            .allowsHitTesting(false)

            // Góc giấy khẽ cong lên ở góc phải dưới gợi ý xé/lật tờ
            VStack {
                Spacer()
                HStack {
                    Spacer()
                    PaperCornerCurlShape()
                        .fill(
                            LinearGradient(
                                colors: [
                                    VintageBlocPalette.paperBottom.opacity(0.9),
                                    VintageBlocPalette.paperTop
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: compact ? 15 : 22, height: compact ? 15 : 22)
                        .shadow(color: Color.black.opacity(0.24), radius: 2, x: -1, y: -1)
                        .opacity(isUnderneath ? 0.25 : 0.92)
                }
            }
            .allowsHitTesting(false)
        }
        .frame(width: width, height: height)
        .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .strokeBorder(VintageBlocPalette.creaseShadow.opacity(0.35), lineWidth: 1)
        )
        .brightness(isUnderneath ? -0.05 : 0)
    }

    private func middleHeadline(for info: VietnameseCalendarDayInfo) -> String {
        if let holiday = info.primaryHoliday {
            return holiday.title.uppercased()
        }
        if info.isSolarTermStartDay {
            return "TIẾT \(info.solarTerm.uppercased())"
        }
        return info.solarTerm.uppercased()
    }

    private func middleDescription(for info: VietnameseCalendarDayInfo) -> String {
        if let holiday = info.primaryHoliday {
            return "Tiết \(info.solarTerm) • “\(info.proverb)”"
        }
        return "“\(info.proverb)”"
    }

    private func topGoodHoursSummary(_ info: VietnameseCalendarDayInfo) -> String {
        let hours = info.auspiciousHours.prefix(3).map { "\($0.chiName) (\($0.timeRange))" }.joined(separator: ", ")
        return "Giờ tốt: \(hours)"
    }
}

// MARK: - Nền Giấy Bãi Bằng Cổ Điển (Procedural Newsprint Texture)

private struct VintageNewsprintPaperBackground: View {
    let seed: Int

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    VintageBlocPalette.paperTop,
                    VintageBlocPalette.paperMid,
                    VintageBlocPalette.paperBottom
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            // Hạt giấy & sợi giấy bãi bằng tái tạo bằng Canvas (nhẹ, sắc nét ở mọi độ phân giải)
            Canvas { ctx, size in
                var rng = UInt64(bitPattern: Int64(seed &* 2654435761))
                func nextUnit() -> Double {
                    rng = rng &* 6364136223846793005 &+ 1442695040888963407
                    return Double((rng >> 33) & 0xFFFF) / 65535.0
                }

                // Sợi giấy mảnh
                for _ in 0..<55 {
                    let x = nextUnit() * size.width
                    let y = nextUnit() * size.height
                    let len = 4.0 + nextUnit() * 14.0
                    let angle = nextUnit() * .pi * 2.0
                    var p = Path()
                    p.move(to: CGPoint(x: x, y: y))
                    p.addLine(to: CGPoint(x: x + cos(angle) * len, y: y + sin(angle) * len))
                    let isLight = nextUnit() > 0.55
                    let color = isLight
                        ? Color.white.opacity(0.11)
                        : VintageBlocPalette.creaseShadow.opacity(0.08)
                    ctx.stroke(p, with: .color(color), lineWidth: 0.65)
                }

                // Hạt lấm tấm đặc trưng của giấy in báo / giấy bãi bằng xưa
                for _ in 0..<90 {
                    let x = nextUnit() * size.width
                    let y = nextUnit() * size.height
                    let r = 0.5 + nextUnit() * 1.1
                    let rect = CGRect(x: x, y: y, width: r, height: r)
                    ctx.fill(
                        Path(ellipseIn: rect),
                        with: .color(VintageBlocPalette.creaseShadow.opacity(0.07 + nextUnit() * 0.06))
                    )
                }
            }
            .allowsHitTesting(false)

            // Ánh tối nhẹ viền giấy tạo cảm giác tờ lịch cũ cầm trên tay
            RadialGradient(
                colors: [Color.clear, VintageBlocPalette.creaseShadow.opacity(0.16)],
                center: .center,
                startRadius: 30,
                endRadius: 280
            )
            .allowsHitTesting(false)
        }
    }
}

// MARK: - Biểu Tượng Cổ Điển Ở Trục Chữ T (Quyển Sách & Vòng Mặt Trời)

private struct VintageCalendarCenterEmblem: View {
    let size: CGFloat
    let ink: Color
    let paper: Color

    var body: some View {
        VStack(spacing: 0.5) {
            Image(systemName: "sun.max.fill")
                .font(.system(size: max(7, size * 0.44), weight: .bold))
                .foregroundStyle(paper)
            Image(systemName: "book.fill")
                .font(.system(size: max(7, size * 0.42), weight: .bold))
                .foregroundStyle(paper)
        }
        .frame(width: size, height: size)
        .background(
            Circle()
                .fill(ink)
                .overlay(Circle().strokeBorder(paper.opacity(0.7), lineWidth: 0.9))
        )
    }
}

// MARK: - Ấn Triện Con Giáp Đơn Sắc Kiểu Khắc Gỗ Cổ (Cho Cột Âm Lịch Trái)

private struct VintageZodiacInkSeal: View {
    let chiIndex: Int
    let inkColor: Color
    let size: CGFloat

    private var chiHanzi: String {
        let safeIdx = ((chiIndex % 12) + 12) % 12
        return VietnameseLunarCalendar.diaChiHanzi[safeIdx]
    }

    private var vietnameseName: String {
        let safeIdx = ((chiIndex % 12) + 12) % 12
        return VietnameseLunarCalendar.diaChi[safeIdx]
    }

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.22, style: .continuous)
                .strokeBorder(inkColor.opacity(0.88), lineWidth: 1.3)
                .background(
                    RoundedRectangle(cornerRadius: size * 0.22, style: .continuous)
                        .fill(inkColor.opacity(0.08))
                )

            VStack(spacing: -1) {
                Text(chiHanzi)
                    .font(CTCalligraphyFont.hanThu(size: size * 0.52))
                    .foregroundStyle(inkColor.opacity(0.92))
                Text(vietnameseName.uppercased())
                    .font(.system(size: max(5.5, size * 0.21), weight: .black, design: .rounded))
                    .foregroundStyle(inkColor.opacity(0.85))
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
            .padding(.horizontal, 1.5)
        }
        .frame(width: size, height: size)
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

/// Biểu tượng tờ Lịch Bloc giấy bãi bằng thu nhỏ đặt trên Thẻ Lịch Âm ở Sảnh Chính (`HubHomeView`).
struct LunarMiniBlocPreview: View {
    let dayInfo: VietnameseCalendarDayInfo
    let compact: Bool

    var body: some View {
        let w: CGFloat = compact ? 54 : 70
        let h: CGFloat = compact ? 64 : 84
        let ink = VintageBlocPalette.ink(for: dayInfo)
        let reverse = VintageBlocPalette.reversePaper

        VStack(spacing: 0) {
            // Dải tháng trên cùng
            HStack(spacing: 2) {
                Text("T\(dayInfo.solar.month)")
                    .font(.system(size: compact ? 6.5 : 8, weight: .black, design: .rounded))
                    .foregroundStyle(reverse)
                Text("\(dayInfo.solar.dayOfYear)")
                    .font(.system(size: compact ? 5.5 : 7, weight: .black, design: .rounded))
                    .foregroundStyle(ink)
                    .padding(.horizontal, 3)
                    .background(Circle().fill(VintageBlocPalette.paperTop))
                Text(String(dayInfo.solar.englishMonthUppercase.prefix(3)))
                    .font(.system(size: compact ? 6.5 : 8, weight: .black, design: .rounded))
                    .foregroundStyle(reverse)
            }
            .frame(width: w, height: compact ? 13 : 16)
            .background(ink)

            // Số ngày Dương lịch lớn
            Text("\(dayInfo.solar.day)")
                .font(.system(size: compact ? 22 : 29, weight: .black, design: .rounded))
                .foregroundStyle(ink)
                .frame(width: w, height: compact ? 27 : 36)

            // Dải Thứ chữ T
            Text(dayInfo.solar.weekdayName.uppercased())
                .font(.system(size: compact ? 5.8 : 7.2, weight: .black, design: .rounded))
                .foregroundStyle(reverse)
                .frame(width: w, height: compact ? 10 : 12)
                .background(ink)

            // Chân lịch chia đôi Âm lịch + chữ Hán
            HStack(spacing: 0) {
                Text("\(dayInfo.lunar.day)/\(dayInfo.lunar.month)")
                    .font(.system(size: compact ? 6.5 : 8.5, weight: .black, design: .rounded))
                    .foregroundStyle(ink)
                    .frame(maxWidth: .infinity)
                Rectangle().fill(ink).frame(width: compact ? 5 : 6)
                Text(dayInfo.hanziLunarDayRTL)
                    .font(CTCalligraphyFont.hanThu(size: compact ? 7.5 : 9.5))
                    .foregroundStyle(ink)
                    .frame(maxWidth: .infinity)
            }
            .frame(width: w, height: compact ? 14 : 20)
        }
        .background(
            LinearGradient(
                colors: [VintageBlocPalette.paperTop, VintageBlocPalette.paperBottom],
                startPoint: .top,
                endPoint: .bottom
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .strokeBorder(FolkTheme.warmGold.opacity(0.75), lineWidth: 1.2)
        )
        .shadow(color: Color.black.opacity(0.45), radius: 5, y: 3)
    }
}
