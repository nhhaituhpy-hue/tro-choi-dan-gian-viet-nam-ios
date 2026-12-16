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
    static let reversePaper = Color(red: 0.92, green: 0.82, blue: 0.58)
    /// Tông giấy bãi bằng ngả vàng cổ điển (thập niên 1980–1990).
    static let paperTop = Color(red: 0.89, green: 0.78, blue: 0.55)
    static let paperMid = Color(red: 0.84, green: 0.71, blue: 0.46)
    static let paperBottom = Color(red: 0.78, green: 0.63, blue: 0.38)
    static let creaseShadow = Color(red: 0.38, green: 0.25, blue: 0.11)

    static func ink(for info: VietnameseCalendarDayInfo) -> Color {
        info.isRedDay ? vermilionInk : indigoInk
    }
}

/// Hiệu ứng xoay tờ lịch 3D nội suy mượt ở mọi khung hình (60/120Hz) quanh rãnh xé mép trên.
private struct BlocPageFlipModifier: ViewModifier, Animatable {
    var angle: Double

    var animatableData: Double {
        get { angle }
        set { angle = newValue }
    }

    func body(content: Content) -> some View {
        let clamped = max(0.0, min(115.0, angle))
        let curlDarkness = sin(min(1.0, clamped / 95.0) * .pi) * 0.22
        let fadeAlpha = clamped <= 74.0 ? 1.0 : max(0.0, 1.0 - (clamped - 74.0) / 38.0)

        return content
            .overlay(
                LinearGradient(
                    colors: [Color.clear, Color.black.opacity(curlDarkness)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .allowsHitTesting(false)
            )
            .rotation3DEffect(
                .degrees(clamped),
                axis: (x: 1, y: 0.04, z: 0),
                anchor: .top,
                anchorZ: 0,
                perspective: 0.42
            )
            .opacity(fadeAlpha)
    }
}

/// Tờ Lịch Bloc Việt Nam cổ điển (giấy bãi bằng, mực xanh chàm / đỏ son, dải Tháng Việt–Anh + số ngày trong năm,
/// số ngày Dương lịch cực lớn, dải Thứ chữ T có trục chữ Hán dọc 星期一..日, cột Âm lịch tiếng Việt & chữ Hán cổ điển)
/// với hiệu ứng vuốt lật 3D mượt mà cả hai chiều lên (ngày mai) và xuống (hôm qua).
struct LunarBlocSheetView: View {
    private enum FlipMode: Equatable {
        case idle
        case forward   // Vuốt lên / bấm tới -> xé tờ hiện tại lên trên để lộ ngày hôm sau bên dưới
        case backward  // Vuốt xuống / bấm lùi -> gập tờ ngày hôm trước từ trên xuống phủ lên tờ hiện tại
    }

    let dayInfo: VietnameseCalendarDayInfo
    let isToday: Bool
    let offsetFromToday: Int
    let compact: Bool
    let externalFlipTrigger: Int
    let externalFlipDelta: Int
    let onStepDay: (Int) -> Void

    @State private var flipMode: FlipMode = .idle
    @State private var flipAngle: Double = 0.0
    @State private var isCommitting: Bool = false
    @State private var cachedNextInfo: VietnameseCalendarDayInfo? = nil
    @State private var cachedPrevInfo: VietnameseCalendarDayInfo? = nil
    @State private var pendingWorkItem: DispatchWorkItem? = nil

    init(
        dayInfo: VietnameseCalendarDayInfo,
        isToday: Bool,
        offsetFromToday: Int,
        compact: Bool,
        externalFlipTrigger: Int = 0,
        externalFlipDelta: Int = 0,
        onStepDay: @escaping (Int) -> Void
    ) {
        self.dayInfo = dayInfo
        self.isToday = isToday
        self.offsetFromToday = offsetFromToday
        self.compact = compact
        self.externalFlipTrigger = externalFlipTrigger
        self.externalFlipDelta = externalFlipDelta
        self.onStepDay = onStepDay
    }

    private var nextInfo: VietnameseCalendarDayInfo {
        let targetJD = dayInfo.solar.julianDay + 1
        if let cached = cachedNextInfo, cached.solar.julianDay == targetJD {
            return cached
        }
        return VietnameseLunarCalendar.dayInfo(for: dayInfo.solar.addingDays(1))
    }

    private var prevInfo: VietnameseCalendarDayInfo {
        let targetJD = dayInfo.solar.julianDay - 1
        if let cached = cachedPrevInfo, cached.solar.julianDay == targetJD {
            return cached
        }
        return VietnameseLunarCalendar.dayInfo(for: dayInfo.solar.addingDays(-1))
    }

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let resolvedNextInfo = nextInfo
            let resolvedPrevInfo = prevInfo

            ZStack(alignment: .top) {
                // 1. TỜ NGÀY MAI NẰM SẴN BÊN DƯỚI (luôn chuẩn bị sẵn đúng ngày +1 để lộ ra ngay khi vuốt lên dù chỉ 1 chút)
                VintageBlocLeafView(
                    info: resolvedNextInfo,
                    width: w,
                    height: h,
                    compact: compact,
                    offsetStampValue: offsetFromToday + 1,
                    isUnderneath: true
                )
                .equatable()
                .opacity(flipMode == .forward ? 1 : 0)
                .transaction { $0.animation = nil }
                .allowsHitTesting(false)
                .zIndex(0)

                // 2. TỜ NGÀY HIỆN TẠI (đứng yên khi idle, xoay 3D lật lên khi vuốt tới, hoặc làm nền tối nhẹ khi gập tờ hôm qua xuống)
                VintageBlocLeafView(
                    info: dayInfo,
                    width: w,
                    height: h,
                    compact: compact,
                    offsetStampValue: offsetFromToday,
                    isUnderneath: flipMode == .backward
                )
                .equatable()
                .modifier(BlocPageFlipModifier(angle: flipMode == .forward ? flipAngle : 0.0))
                .allowsHitTesting(false)
                .zIndex(1)

                // 3. TỜ NGÀY HÔM QUA GẬP TỪ TRÊN XUỐNG (chỉ hiện khi vuốt xuống / bấm Hôm trước)
                if flipMode == .backward {
                    VintageBlocLeafView(
                        info: resolvedPrevInfo,
                        width: w,
                        height: h,
                        compact: compact,
                        offsetStampValue: offsetFromToday - 1,
                        isUnderneath: false
                    )
                    .equatable()
                    .modifier(BlocPageFlipModifier(angle: flipAngle))
                    .allowsHitTesting(false)
                    .zIndex(2)
                }
            }
            .frame(width: w, height: h)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 6)
                    .onChanged { value in
                        guard !isCommitting else { return }
                        pendingWorkItem?.cancel()
                        pendingWorkItem = nil

                        let dy = -value.translation.height // > 0: vuốt lên sang ngày mai
                        let dx = -value.translation.width  // > 0: vuốt sang trái sang ngày mai
                        let primary = abs(dy) >= abs(dx) ? dy : dx
                        let dragSpan = max(140.0, Double(h) * 0.56)

                        if primary > 1 {
                            if flipMode != .forward {
                                flipMode = .forward
                            }
                            let ratio = min(1.0, max(0.0, Double(primary) / dragSpan))
                            flipAngle = ratio * 84.0
                        } else if primary < -1 {
                            if flipMode != .backward {
                                flipMode = .backward
                            }
                            let ratio = min(1.0, max(0.0, Double(-primary) / dragSpan))
                            flipAngle = max(6.0, 110.0 - ratio * 104.0)
                        } else if flipMode == .forward {
                            flipAngle = 0.0
                        }
                    }
                    .onEnded { value in
                        guard !isCommitting else { return }
                        let dy = -value.translation.height
                        let dx = -value.translation.width
                        let primary = abs(dy) >= abs(dx) ? dy : dx
                        let predDy = -value.predictedEndTranslation.height
                        let predDx = -value.predictedEndTranslation.width
                        let predictedPrimary = abs(predDy) >= abs(predDx) ? predDy : predDx

                        switch flipMode {
                        case .forward:
                            if flipAngle >= 20.0 || primary > 36 || predictedPrimary > 85 {
                                finishForwardFlip(fromCurrentAngle: flipAngle)
                            } else {
                                cancelFlipBackToIdle(targetAngle: 0.0)
                            }

                        case .backward:
                            if flipAngle <= 90.0 || primary < -36 || predictedPrimary < -85 {
                                finishBackwardFlip(fromCurrentAngle: flipAngle)
                            } else {
                                cancelFlipBackToIdle(targetAngle: 112.0)
                            }

                        case .idle:
                            if primary > 32 || predictedPrimary > 85 {
                                startProgrammaticFlip(delta: 1)
                            } else if primary < -32 || predictedPrimary < -85 {
                                startProgrammaticFlip(delta: -1)
                            }
                        }
                    }
            )
            .shadow(color: Color.black.opacity(0.55), radius: 14, y: 7)
        }
        .onAppear {
            prefetchAdjacentDays(around: dayInfo.solar)
        }
        .onChange(of: dayInfo.solar.julianDay) { _ in
            prefetchAdjacentDays(around: dayInfo.solar)
        }
        .onChange(of: externalFlipTrigger) { _ in
            guard externalFlipDelta != 0 else { return }
            startProgrammaticFlip(delta: externalFlipDelta)
        }
    }

    // MARK: - Pre-compute ngày kế tiếp / ngày trước (0 độ trễ khi bắt đầu vuốt)

    private func prefetchAdjacentDays(around solar: SolarDate) {
        cachedNextInfo = VietnameseLunarCalendar.dayInfo(for: solar.addingDays(1))
        cachedPrevInfo = VietnameseLunarCalendar.dayInfo(for: solar.addingDays(-1))
    }

    // MARK: - Động cơ hoàn tất lật tờ (nối tiếp mượt từ góc tay kéo hiện tại, không giật ngược về 0!)

    private func startProgrammaticFlip(delta: Int) {
        guard delta != 0, !isCommitting else { return }
        pendingWorkItem?.cancel()

        if delta > 0 {
            var t = Transaction()
            t.disablesAnimations = true
            withTransaction(t) {
                flipMode = .forward
                flipAngle = 0.0
            }
            DispatchQueue.main.async {
                finishForwardFlip(fromCurrentAngle: 0.0)
            }
        } else {
            var t = Transaction()
            t.disablesAnimations = true
            withTransaction(t) {
                flipMode = .backward
                flipAngle = 110.0
            }
            DispatchQueue.main.async {
                finishBackwardFlip(fromCurrentAngle: 110.0)
            }
        }
    }

    private func finishForwardFlip(fromCurrentAngle current: Double) {
        guard !isCommitting else { return }
        isCommitting = true
        pendingWorkItem?.cancel()
        playFlipFeedback()

        let remainingRatio = max(0.25, min(1.0, (112.0 - current) / 112.0))
        let duration = 0.16 + 0.18 * remainingRatio

        withAnimation(.easeOut(duration: duration)) {
            flipAngle = 112.0
        }

        let newCurrent = nextInfo
        let oldCurrent = dayInfo
        let work = DispatchWorkItem {
            var t = Transaction()
            t.disablesAnimations = true
            withTransaction(t) {
                cachedPrevInfo = oldCurrent
                cachedNextInfo = VietnameseLunarCalendar.dayInfo(for: newCurrent.solar.addingDays(1))
                onStepDay(1)
                flipMode = .idle
                flipAngle = 0.0
                isCommitting = false
            }
        }
        pendingWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + duration + 0.015, execute: work)
    }

    private func finishBackwardFlip(fromCurrentAngle current: Double) {
        guard !isCommitting else { return }
        isCommitting = true
        pendingWorkItem?.cancel()
        playFlipFeedback()

        let remainingRatio = max(0.25, min(1.0, current / 110.0))
        let duration = 0.16 + 0.18 * remainingRatio

        withAnimation(.easeOut(duration: duration)) {
            flipAngle = 0.0
        }

        let newCurrent = prevInfo
        let oldCurrent = dayInfo
        let work = DispatchWorkItem {
            var t = Transaction()
            t.disablesAnimations = true
            withTransaction(t) {
                cachedNextInfo = oldCurrent
                cachedPrevInfo = VietnameseLunarCalendar.dayInfo(for: newCurrent.solar.addingDays(-1))
                onStepDay(-1)
                flipMode = .idle
                flipAngle = 0.0
                isCommitting = false
            }
        }
        pendingWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + duration + 0.015, execute: work)
    }

    private func cancelFlipBackToIdle(targetAngle: Double) {
        pendingWorkItem?.cancel()
        withAnimation(.easeOut(duration: 0.20)) {
            flipAngle = targetAngle
        }
        let work = DispatchWorkItem {
            var t = Transaction()
            t.disablesAnimations = true
            withTransaction(t) {
                flipMode = .idle
                flipAngle = 0.0
            }
        }
        pendingWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.21, execute: work)
    }

    private func playFlipFeedback() {
        #if os(iOS)
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        #endif
        HubFluteBGMPlayer.shared.playUITap()
    }
}

// MARK: - Tờ Lịch Bloc Tĩnh Được Rasterize Trên GPU (Equatable + drawingGroup)

private struct VintageBlocLeafView: View, Equatable {
    let info: VietnameseCalendarDayInfo
    let width: CGFloat
    let height: CGFloat
    let compact: Bool
    let offsetStampValue: Int
    let isUnderneath: Bool

    static func == (lhs: VintageBlocLeafView, rhs: VintageBlocLeafView) -> Bool {
        lhs.info.solar.julianDay == rhs.info.solar.julianDay
            && lhs.offsetStampValue == rhs.offsetStampValue
            && lhs.compact == rhs.compact
            && lhs.isUnderneath == rhs.isUnderneath
            && abs(lhs.width - rhs.width) < 0.5
            && abs(lhs.height - rhs.height) < 0.5
    }

    var body: some View {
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

        ZStack(alignment: .top) {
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

                        Text("\(info.solar.day)")
                            .font(.system(size: bigNumSize, weight: .black, design: .rounded))
                            .foregroundStyle(ink.opacity(0.92))
                            .shadow(color: ink.opacity(0.14), radius: 1, y: 1)
                            .lineLimit(1)
                            .minimumScaleFactor(0.55)
                            .padding(.vertical, compact ? -6 : -10)

                        VStack(spacing: compact ? 1.5 : 2.5) {
                            Text(middleHeadline)
                                .font(.system(size: compact ? 9 : 12, weight: .black, design: .serif))
                                .tracking(0.6)
                                .foregroundStyle(ink.opacity(0.92))
                                .lineLimit(1)
                                .minimumScaleFactor(0.72)

                            Text(middleDescription)
                                .font(.system(size: compact ? 8 : 10.5, weight: .medium, design: .serif))
                                .foregroundStyle(ink.opacity(0.86))
                                .multilineTextAlignment(.center)
                                .lineLimit(2)
                                .minimumScaleFactor(0.74)
                                .padding(.horizontal, compact ? 8 : 14)

                            HStack(spacing: 4) {
                                Text(info.auspiciousStatus.isHoangDao ? "HOÀNG ĐẠO" : "HẮC ĐẠO")
                                    .font(.system(size: compact ? 7.5 : 9.5, weight: .black, design: .serif))
                                Text("•")
                                Text(topGoodHoursSummary)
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

                    if offsetStampValue != 0 {
                        Text(offsetStampValue > 0 ? "+\(offsetStampValue) NGÀY" : "\(offsetStampValue) NGÀY")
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
                HStack(alignment: .center, spacing: 0) {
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

                    // TRỤ MỰC DỌC Ở CHÍNH GIỮA: 星期一 ... 星期日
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

                    // CỘT PHẢI: ÂM LỊCH CHỮ HÁN CỔ ĐIỂN (đọc từ phải sang trái)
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

            // Đường gập giấy ngang cổ điển ở giữa tờ lịch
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
        .brightness(isUnderneath ? -0.04 : 0)
        // Hợp nhất toàn bộ tờ giấy (Canvas + chữ + con dấu) thành 1 texture Metal trên GPU -> xoay 3D mượt tuyệt đối!
        .drawingGroup()
    }

    private var middleHeadline: String {
        if let holiday = info.primaryHoliday {
            return holiday.title.uppercased()
        }
        if info.isSolarTermStartDay {
            return "TIẾT \(info.solarTerm.uppercased())"
        }
        return info.solarTerm.uppercased()
    }

    private var middleDescription: String {
        if let holiday = info.primaryHoliday {
            return "Tiết \(info.solarTerm) • “\(info.proverb)”"
        }
        return "“\(info.proverb)”"
    }

    private var topGoodHoursSummary: String {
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

            Canvas { ctx, size in
                var rng = UInt64(bitPattern: Int64(seed &* 2654435761))
                func nextUnit() -> Double {
                    rng = rng &* 6364136223846793005 &+ 1442695040888963407
                    return Double((rng >> 33) & 0xFFFF) / 65535.0
                }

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

            RadialGradient(
                colors: [Color.clear, VintageBlocPalette.creaseShadow.opacity(0.21)],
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

            Text("\(dayInfo.solar.day)")
                .font(.system(size: compact ? 22 : 29, weight: .black, design: .rounded))
                .foregroundStyle(ink)
                .frame(width: w, height: compact ? 27 : 36)

            Text(dayInfo.solar.weekdayName.uppercased())
                .font(.system(size: compact ? 5.8 : 7.2, weight: .black, design: .rounded))
                .foregroundStyle(reverse)
                .frame(width: w, height: compact ? 10 : 12)
                .background(ink)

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
