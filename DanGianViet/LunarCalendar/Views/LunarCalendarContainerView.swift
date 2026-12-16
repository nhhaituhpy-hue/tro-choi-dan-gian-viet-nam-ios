import SwiftUI
#if canImport(WidgetKit)
import WidgetKit
#endif
#if os(iOS)
import UIKit
#endif

/// Màn hình Lịch Âm Việt Nam toàn diện (tối ưu chuẩn Landscape iPhone SE -> iPad Pro 13"):
/// - Cột trái: Tờ Lịch Bloc Treo Tường 3D (vuốt hoặc bấm lật tờ lịch từng ngày)
/// - Cột phải: 3 tab [Lịch Tháng] • [Chi Tiết & Đổi Ngày] • [Gadget Màn Hình Chính]
struct LunarCalendarContainerView: View {
    enum RightTab: String, CaseIterable, Identifiable {
        case monthGrid = "Lịch Tháng"
        case detailsAndConvert = "Đổi Ngày"
        case widgetStudio = "Gadget"

        var id: String { rawValue }

        var iconName: String {
            switch self {
            case .monthGrid: return "calendar"
            case .detailsAndConvert: return "arrow.left.arrow.right.circle.fill"
            case .widgetStudio: return "rectangle.3.group.fill"
            }
        }
    }

    enum ConverterDirection: String, CaseIterable, Identifiable {
        case solarToLunar = "Dương → Âm"
        case lunarToSolar = "Âm → Dương"

        var id: String { rawValue }
    }

    enum WidgetPreviewSize: String, CaseIterable, Identifiable {
        case small = "Nhỏ (2×2)"
        case medium = "Vừa (4×2)"
        case large = "Lớn (4×4)"

        var id: String { rawValue }
    }

    let initialDayOffset: Int
    let onReturnToHub: () -> Void

    @State private var todaySolar: SolarDate = SolarDate.from(date: Date())
    @State private var selectedSolar: SolarDate
    @State private var displayedMonth: Int
    @State private var displayedYear: Int
    @State private var activeTab: RightTab = .monthGrid

    // Converter state
    @State private var converterDirection: ConverterDirection = .solarToLunar
    @State private var convDay: Int = 1
    @State private var convMonth: Int = 1
    @State private var convYear: Int = 2026
    @State private var convIsLeap: Bool = false

    // Interactive Home Screen Widget Preview state (cho người dùng thử hiệu ứng lật tờ lịch ngay trong app!)
    @State private var previewWidgetSize: WidgetPreviewSize = .medium
    @State private var previewWidgetOffset: Int = 0
    @State private var previewWidgetDirection: Int = 1
    @State private var previewWidgetFlipCount: Int = 0
    @State private var showReloadToast: Bool = false

    // Animation trigger cho nút lật tờ trên Bloc Calendar
    @State private var blocFlipTrigger: Int = 0
    @State private var blocFlipDelta: Int = 0

    init(initialDayOffset: Int = 0, onReturnToHub: @escaping () -> Void) {
        let today = SolarDate.from(date: Date())
        let startSolar = today.addingDays(initialDayOffset)
        self.initialDayOffset = initialDayOffset
        self.onReturnToHub = onReturnToHub
        _todaySolar = State(initialValue: today)
        _selectedSolar = State(initialValue: startSolar)
        _displayedMonth = State(initialValue: startSolar.month)
        _displayedYear = State(initialValue: startSolar.year)
        _convDay = State(initialValue: startSolar.day)
        _convMonth = State(initialValue: startSolar.month)
        _convYear = State(initialValue: startSolar.year)
    }

    private var selectedInfo: VietnameseCalendarDayInfo {
        VietnameseLunarCalendar.dayInfo(for: selectedSolar)
    }

    private var offsetFromToday: Int {
        selectedSolar.julianDay - todaySolar.julianDay
    }

    private var isSelectedToday: Bool {
        selectedSolar == todaySolar
    }

    var body: some View {
        GeometryReader { geo in
            let isCompactH = geo.size.height < 460
            let hPad = max(12, min(26, geo.size.width * 0.024))
            let vPad: CGFloat = isCompactH ? 8 : 14
            let colSpacing: CGFloat = isCompactH ? 12 : 18
            let usableW = max(320, geo.size.width - hPad * 2)
            let leftW = floor(usableW * (isCompactH ? 0.39 : 0.40))
            let rightW = max(200, usableW - leftW - colSpacing)

            VStack(spacing: isCompactH ? 7 : 12) {
                topBar(compact: isCompactH)

                HStack(alignment: .top, spacing: colSpacing) {
                    // Cột trái: Lịch Bloc Treo Tường 3D + Thanh Lật tờ lịch
                    leftBlocColumn(width: leftW, compact: isCompactH)

                    // Cột phải: Bảng Lịch Tháng / Chi Tiết & Đổi Ngày / Gadget Màn Hình Chính
                    rightFeatureColumn(width: rightW, compact: isCompactH)
                }
                .frame(maxHeight: .infinity)
            }
            .padding(.horizontal, hPad)
            .padding(.vertical, vPad)
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .background {
            ZStack {
                Image("oaq_bg_menu")
                    .resizable()
                    .scaledToFill()
                LinearGradient(
                    colors: [
                        FolkTheme.deepEarth.opacity(0.84),
                        FolkTheme.darkWood.opacity(0.74),
                        Color.black.opacity(0.86)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            }
            .clipped()
            .ignoresSafeArea()
        }
        .onAppear {
            let freshToday = SolarDate.from(date: Date())
            todaySolar = freshToday
            if initialDayOffset != 0 {
                selectSolar(freshToday.addingDays(initialDayOffset))
            }
        }
        .statusBarHidden(true)
    }

    // MARK: - Top Navigation Bar

    private func topBar(compact: Bool) -> some View {
        HStack(spacing: 10) {
            Button {
                HubFluteBGMPlayer.shared.playUITap()
                onReturnToHub()
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: compact ? 12 : 14, weight: .black))
                    Text("Sảnh Chính")
                        .font(.system(size: compact ? 12 : 13.5, weight: .bold))
                }
                .foregroundStyle(FolkTheme.parchment)
                .padding(.horizontal, compact ? 11 : 14)
                .frame(minHeight: compact ? 32 : 38)
            }
            .buttonStyle(FolkActionButtonStyle(variant: .subtlePill))

            VStack(alignment: .leading, spacing: 1) {
                Text("Lịch Âm Việt Nam")
                    .font(.system(size: compact ? 17 : 23, weight: .black, design: .serif))
                    .foregroundStyle(FolkTheme.brightGold)
                    .lineLimit(1)

                Text(tetCountdownLabel(info: selectedInfo))
                    .font(.system(size: compact ? 9.5 : 11.5, weight: .semibold))
                    .foregroundStyle(FolkTheme.parchment.opacity(0.86))
                    .lineLimit(1)
            }

            Spacer(minLength: 8)

            if !isSelectedToday {
                Button {
                    HubFluteBGMPlayer.shared.playUITap()
                    withAnimation(.spring(response: 0.34, dampingFraction: 0.82)) {
                        selectSolar(todaySolar)
                    }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "arrow.uturn.backward.circle.fill")
                        Text("Hôm nay")
                    }
                    .font(.system(size: compact ? 11 : 12.5, weight: .bold))
                    .foregroundStyle(FolkTheme.brightGold)
                    .padding(.horizontal, compact ? 10 : 13)
                    .frame(minHeight: compact ? 32 : 38)
                }
                .buttonStyle(FolkActionButtonStyle(variant: .primaryRed))
            }

            Button {
                HubFluteBGMPlayer.shared.playUITap()
                withAnimation(.easeInOut(duration: 0.2)) {
                    activeTab = .widgetStudio
                }
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "plus.rectangle.on.rectangle")
                    Text(compact ? "Gadget" : "Thêm ra Màn hình chính")
                }
                .font(.system(size: compact ? 11 : 12.5, weight: .bold))
                .foregroundStyle(FolkTheme.brightGold)
                .padding(.horizontal, compact ? 10 : 14)
                .frame(minHeight: compact ? 32 : 38)
            }
            .buttonStyle(FolkActionButtonStyle(variant: activeTab == .widgetStudio ? .jadeAccent : .subtlePill))
        }
    }

    private func tetCountdownLabel(info: VietnameseCalendarDayInfo) -> String {
        if info.daysUntilTet == 0 {
            return "Chúc Mừng Năm Mới \(info.yearCanChi) • Mùng 1 Tết Nguyên Đán!"
        }
        let nextYearCanChi = VietnameseLunarCalendar.canChiYear(lunarYear: info.lunar.year + 1)
        return "Năm \(info.yearCanChi) • Còn \(info.daysUntilTet) ngày tới Tết \(nextYearCanChi)"
    }

    // MARK: - Left Column: 3D Bloc Calendar + Flip Controls

    private func leftBlocColumn(width: CGFloat, compact: Bool) -> some View {
        VStack(spacing: compact ? 6 : 10) {
            AnimatedBlocContainer(
                dayInfo: selectedInfo,
                isToday: isSelectedToday,
                offsetFromToday: offsetFromToday,
                compact: compact,
                externalFlipTrigger: blocFlipTrigger,
                externalFlipDelta: blocFlipDelta,
                onStepDay: { delta in
                    selectSolar(selectedSolar.addingDays(delta))
                }
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            // Thanh nút lật tờ lịch (Hôm trước / Hôm nay / Lật tờ tới)
            HStack(spacing: compact ? 6 : 8) {
                Button {
                    triggerExternalBlocFlip(-1)
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "chevron.left")
                        Text(compact ? "Lùi" : "Hôm trước")
                    }
                    .font(.system(size: compact ? 11 : 12.5, weight: .bold))
                    .foregroundStyle(FolkTheme.parchment)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, compact ? 7 : 9)
                }
                .buttonStyle(FolkActionButtonStyle(variant: .secondaryWood))

                Button {
                    triggerExternalBlocFlip(1)
                } label: {
                    HStack(spacing: 4) {
                        Text(compact ? "Lật tờ tới" : "Lật tờ ngày tới")
                        Image(systemName: "arrow.turn.right.up")
                    }
                    .font(.system(size: compact ? 11 : 12.5, weight: .bold))
                    .foregroundStyle(FolkTheme.brightGold)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, compact ? 7 : 9)
                }
                .buttonStyle(FolkActionButtonStyle(variant: .primaryRed))
            }
        }
        .frame(width: width)
    }

    private func triggerExternalBlocFlip(_ delta: Int) {
        blocFlipDelta = delta
        blocFlipTrigger &+= 1
    }

    // MARK: - Right Column: Tabbed Almanac & Widget Studio

    private func rightFeatureColumn(width: CGFloat, compact: Bool) -> some View {
        VStack(spacing: compact ? 6 : 10) {
            // Thanh chuyển 3 tab
            HStack(spacing: compact ? 6 : 8) {
                ForEach(RightTab.allCases) { tab in
                    let isActive = activeTab == tab
                    Button {
                        HubFluteBGMPlayer.shared.playUITap()
                        withAnimation(.easeInOut(duration: 0.2)) {
                            activeTab = tab
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: tab.iconName)
                                .font(.system(size: compact ? 11 : 12.5, weight: .bold))
                            Text(tab.rawValue)
                                .font(.system(size: compact ? 11 : 13, weight: .bold, design: .serif))
                                .lineLimit(1)
                        }
                        .foregroundStyle(isActive ? FolkTheme.brightGold : FolkTheme.parchment.opacity(0.78))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, compact ? 6.5 : 9)
                        .background(
                            RoundedRectangle(cornerRadius: 11, style: .continuous)
                                .fill(isActive ? FolkTheme.lacquerRed : FolkTheme.darkWood.opacity(0.75))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                                        .strokeBorder(
                                            isActive ? FolkTheme.brightGold : FolkTheme.warmGold.opacity(0.4),
                                            lineWidth: isActive ? 1.4 : 0.9
                                        )
                                )
                        )
                    }
                    .buttonStyle(.plain)
                }
            }

            // Nội dung từng tab trong khung gỗ sơn mài
            Group {
                switch activeTab {
                case .monthGrid:
                    monthGridPanel(compact: compact)
                case .detailsAndConvert:
                    detailsAndConverterPanel(compact: compact)
                case .widgetStudio:
                    widgetStudioPanel(compact: compact)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(compact ? 8 : 13)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(FolkTheme.darkWood.opacity(0.88))
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .strokeBorder(FolkTheme.warmGold.opacity(0.55), lineWidth: 1.4)
                    )
            )
        }
        .frame(width: width)
    }

    // MARK: - Tab 1: Lịch Tháng Âm Dương

    private func monthGridPanel(compact: Bool) -> some View {
        let cells = VietnameseLunarCalendar.monthGrid(month: displayedMonth, year: displayedYear)
        let rowCount = max(5, cells.count / 7)
        let weekdays = ["T2", "T3", "T4", "T5", "T6", "T7", "CN"]

        return VStack(spacing: compact ? 5 : 8) {
            // Điều hướng Tháng / Năm
            HStack {
                Button {
                    HubFluteBGMPlayer.shared.playUITap()
                    stepDisplayedMonth(by: -1)
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: compact ? 12 : 14, weight: .black))
                        .foregroundStyle(FolkTheme.brightGold)
                        .frame(width: compact ? 30 : 36, height: compact ? 26 : 32)
                }
                .buttonStyle(FolkActionButtonStyle(variant: .secondaryWood))

                Spacer()

                VStack(spacing: 1) {
                    Text("Tháng \(displayedMonth) / \(String(displayedYear))")
                        .font(.system(size: compact ? 14 : 18, weight: .black, design: .serif))
                        .foregroundStyle(FolkTheme.brightGold)
                    let midMonthLunar = VietnameseLunarCalendar.convertSolarToLunar(
                        day: 15, month: displayedMonth, year: displayedYear
                    )
                    Text("\(midMonthLunar.vietnameseMonthName) • Năm \(VietnameseLunarCalendar.canChiYear(lunarYear: midMonthLunar.year))")
                        .font(.system(size: compact ? 9.5 : 11, weight: .medium))
                        .foregroundStyle(FolkTheme.parchment.opacity(0.8))
                }

                Spacer()

                Button {
                    HubFluteBGMPlayer.shared.playUITap()
                    stepDisplayedMonth(by: 1)
                } label: {
                    Image(systemName: "chevron.right")
                        .font(.system(size: compact ? 12 : 14, weight: .black))
                        .foregroundStyle(FolkTheme.brightGold)
                        .frame(width: compact ? 30 : 36, height: compact ? 26 : 32)
                }
                .buttonStyle(FolkActionButtonStyle(variant: .secondaryWood))
            }

            // Hàng tiêu đề T2..CN
            HStack(spacing: 4) {
                ForEach(weekdays, id: \.self) { label in
                    Text(label)
                        .font(.system(size: compact ? 10 : 12, weight: .black, design: .serif))
                        .foregroundStyle(label == "CN" ? FolkTheme.emberRed : FolkTheme.warmGold)
                        .frame(maxWidth: .infinity)
                }
            }

            // Lưới ngày (tự co giãn đều theo chiều cao còn lại, không bao giờ tràn!)
            GeometryReader { gridGeo in
                let vSpacing: CGFloat = compact ? 3 : 5
                let hSpacing: CGFloat = compact ? 3 : 5
                let cellH = max(24, floor((gridGeo.size.height - vSpacing * CGFloat(rowCount - 1)) / CGFloat(rowCount)))

                VStack(spacing: vSpacing) {
                    ForEach(0..<rowCount, id: \.self) { row in
                        HStack(spacing: hSpacing) {
                            ForEach(0..<7, id: \.self) { col in
                                let idx = row * 7 + col
                                if idx < cells.count {
                                    monthCellView(cell: cells[idx], height: cellH, compact: compact)
                                }
                            }
                        }
                    }
                }
            }

            // Chú thích nhỏ cuối bảng
            HStack(spacing: 12) {
                legendDot(color: FolkTheme.lacquerRed, text: "Mùng 1 / Lễ")
                legendDot(color: FolkTheme.brightGold, text: "Rằm (15)")
                legendDot(color: FolkTheme.jadeGreen, text: "Hoàng Đạo")
                Spacer()
            }
            .font(.system(size: compact ? 8.5 : 10, weight: .semibold))
            .foregroundStyle(FolkTheme.parchment.opacity(0.8))
        }
    }

    private func monthCellView(cell: VietnameseLunarCalendar.MonthGridCell, height: CGFloat, compact: Bool) -> some View {
        let isSelected = cell.solar == selectedSolar
        let isTodayCell = cell.solar == todaySolar
        let isSpecialLunar = cell.lunar.isMung1 || cell.lunar.isRam
        let solarColor: Color = {
            if isSelected { return FolkTheme.brightGold }
            if !cell.isCurrentMonth { return FolkTheme.parchment.opacity(0.32) }
            if cell.solar.isSunday || cell.hasMajorHoliday { return Color(red: 1.0, green: 0.48, blue: 0.42) }
            return FolkTheme.parchment
        }()

        let lunarColor: Color = {
            if isSelected { return FolkTheme.parchment }
            if !cell.isCurrentMonth { return FolkTheme.parchment.opacity(0.25) }
            if cell.lunar.isMung1 || cell.hasMajorHoliday { return Color(red: 1.0, green: 0.52, blue: 0.45) }
            if cell.lunar.isRam { return FolkTheme.brightGold }
            return FolkTheme.parchment.opacity(0.7)
        }()

        return Button {
            HubFluteBGMPlayer.shared.playUITap()
            withAnimation(.spring(response: 0.28, dampingFraction: 0.82)) {
                selectSolar(cell.solar)
            }
        } label: {
            ZStack(alignment: .topTrailing) {
                VStack(spacing: compact ? 0 : 1) {
                    Text("\(cell.solar.day)")
                        .font(.system(size: compact ? 12 : 15, weight: isSelected || isTodayCell ? .black : .bold, design: .serif))
                        .foregroundStyle(solarColor)
                        .lineLimit(1)

                    Text(cell.lunar.compactGridLabel)
                        .font(.system(size: compact ? 8 : 9.5, weight: isSpecialLunar ? .black : .medium))
                        .foregroundStyle(lunarColor)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                }
                .frame(maxWidth: .infinity, minHeight: height, maxHeight: height)
                .background(
                    RoundedRectangle(cornerRadius: compact ? 7 : 9, style: .continuous)
                        .fill(
                            isSelected
                                ? FolkTheme.lacquerRed
                                : (isTodayCell ? FolkTheme.warmWood.opacity(0.85) : FolkTheme.pitInteriorDark.opacity(cell.isCurrentMonth ? 0.65 : 0.30))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: compact ? 7 : 9, style: .continuous)
                                .strokeBorder(
                                    isSelected
                                        ? FolkTheme.brightGold
                                        : (isTodayCell ? FolkTheme.brightGold.opacity(0.8) : FolkTheme.warmGold.opacity(cell.isCurrentMonth ? 0.22 : 0.08)),
                                    lineWidth: isSelected || isTodayCell ? 1.5 : 0.7
                                )
                        )
                )

                // Chấm nhỏ Hoàng Đạo góc phải trên
                if cell.isCurrentMonth && cell.isHoangDao {
                    Circle()
                        .fill(isSelected ? FolkTheme.brightGold : FolkTheme.jadeGreen)
                        .frame(width: compact ? 4 : 5, height: compact ? 4 : 5)
                        .padding(compact ? 3 : 4)
                }
            }
        }
        .buttonStyle(.plain)
    }

    private func legendDot(color: Color, text: String) -> some View {
        HStack(spacing: 4) {
            Circle().fill(color).frame(width: 6, height: 6)
            Text(text)
        }
    }

    // MARK: - Tab 2: Chi Tiết Ngày & Đổi Ngày Âm ↔ Dương

    private func detailsAndConverterPanel(compact: Bool) -> some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: compact ? 8 : 12) {
                // 1. Giờ Hoàng Đạo
                VStack(alignment: .leading, spacing: compact ? 5 : 7) {
                    sectionTitle("Giờ Hoàng Đạo (Tốt Trong Ngày)", icon: "clock.badge.checkmark.fill", compact: compact)

                    LazyVGrid(
                        columns: [
                            GridItem(.flexible(), spacing: 6),
                            GridItem(.flexible(), spacing: 6),
                            GridItem(.flexible(), spacing: 6)
                        ],
                        spacing: 6
                    ) {
                        ForEach(selectedInfo.auspiciousHours) { hour in
                            VStack(spacing: 1) {
                                Text(hour.canChiName)
                                    .font(.system(size: compact ? 10.5 : 12, weight: .bold, design: .serif))
                                    .foregroundStyle(FolkTheme.brightGold)
                                Text(hour.timeRange)
                                    .font(.system(size: compact ? 9 : 10.5, weight: .medium))
                                    .foregroundStyle(FolkTheme.parchment.opacity(0.85))
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, compact ? 5 : 7)
                            .background(
                                RoundedRectangle(cornerRadius: 9, style: .continuous)
                                    .fill(FolkTheme.pitInteriorWarm.opacity(0.85))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                                            .strokeBorder(FolkTheme.warmGold.opacity(0.35), lineWidth: 0.9)
                                    )
                            )
                        }
                    }
                }

                // 2. Thông tin Can Chi & Tiết Khí
                VStack(alignment: .leading, spacing: compact ? 4 : 6) {
                    sectionTitle("Can Chi & Tiết Khí", icon: "sparkles", compact: compact)

                    HStack(spacing: 6) {
                        infoChip(title: "Can Chi Ngày", value: selectedInfo.dayCanChi, compact: compact)
                        infoChip(title: "Giờ Đầu (Tý)", value: selectedInfo.firstHourCanChi, compact: compact)
                        infoChip(title: "Sao / Trực", value: selectedInfo.auspiciousStatus.starName, compact: compact)
                    }
                }

                // 3. Công cụ Đổi ngày Âm ↔ Dương
                VStack(alignment: .leading, spacing: compact ? 6 : 8) {
                    HStack {
                        sectionTitle("Đổi Ngày Âm ↔ Dương", icon: "arrow.triangle.2.circlepath", compact: compact)
                        Spacer()
                        HStack(spacing: 4) {
                            ForEach(ConverterDirection.allCases) { dir in
                                let active = converterDirection == dir
                                Button {
                                    HubFluteBGMPlayer.shared.playUITap()
                                    converterDirection = dir
                                    syncConverterDefaults(for: dir)
                                } label: {
                                    Text(dir.rawValue)
                                        .font(.system(size: compact ? 9.5 : 11, weight: .bold))
                                        .foregroundStyle(active ? FolkTheme.brightGold : FolkTheme.parchment.opacity(0.75))
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 4)
                                        .background(
                                            Capsule()
                                                .fill(active ? FolkTheme.lacquerRed : FolkTheme.pitInteriorDark)
                                                .overlay(Capsule().strokeBorder(FolkTheme.warmGold.opacity(active ? 0.9 : 0.35), lineWidth: 0.9))
                                        )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    // Bộ chọn Ngày / Tháng / Năm gọn gàng chuẩn Landscape
                    HStack(spacing: 6) {
                        dateStepperBox(title: "Ngày", value: $convDay, range: 1...maxConverterDay, compact: compact)
                        dateStepperBox(title: "Tháng", value: $convMonth, range: 1...12, compact: compact)
                        dateStepperBox(title: "Năm", value: $convYear, range: 1900...2100, compact: compact)
                    }

                    if converterDirection == .lunarToSolar,
                       let yearLeapMonth = VietnameseLunarCalendar.leapMonth(inLunarYear: convYear),
                       yearLeapMonth == convMonth {
                        Toggle(isOn: $convIsLeap) {
                            Text("Tháng \(convMonth) nhuận năm \(String(convYear))")
                                .font(.system(size: compact ? 10.5 : 12, weight: .semibold))
                                .foregroundStyle(FolkTheme.brightGold)
                        }
                        .tint(FolkTheme.lacquerRed)
                    }

                    // Kết quả quy đổi + nút nhảy tới tờ lịch
                    converterResultRow(compact: compact)
                }
                .padding(compact ? 8 : 11)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(FolkTheme.pitInteriorDark.opacity(0.72))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .strokeBorder(FolkTheme.warmGold.opacity(0.32), lineWidth: 1)
                        )
                )
            }
            .padding(.bottom, 4)
        }
    }

    private var maxConverterDay: Int {
        switch converterDirection {
        case .solarToLunar:
            return VietnameseLunarCalendar.daysInSolarMonth(month: convMonth, year: convYear)
        case .lunarToSolar:
            return 30
        }
    }

    private func syncConverterDefaults(for dir: ConverterDirection) {
        switch dir {
        case .solarToLunar:
            convDay = selectedSolar.day
            convMonth = selectedSolar.month
            convYear = selectedSolar.year
            convIsLeap = false
        case .lunarToSolar:
            let l = selectedInfo.lunar
            convDay = l.day
            convMonth = l.month
            convYear = l.year
            convIsLeap = l.isLeapMonth
        }
    }

    @ViewBuilder
    private func converterResultRow(compact: Bool) -> some View {
        let clampedDay = min(convDay, maxConverterDay)
        if converterDirection == .solarToLunar {
            let solar = SolarDate(day: clampedDay, month: convMonth, year: convYear)
            let lunar = VietnameseLunarCalendar.convertSolarToLunar(solar)
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Kết quả Âm lịch:")
                        .font(.system(size: compact ? 9 : 10.5, weight: .semibold))
                        .foregroundStyle(FolkTheme.parchment.opacity(0.75))
                    Text("\(lunar.vietnameseDayTitle) \(lunar.vietnameseMonthName), năm \(VietnameseLunarCalendar.canChiYear(lunarYear: lunar.year)) (\(String(lunar.year)))")
                        .font(.system(size: compact ? 11 : 13, weight: .bold, design: .serif))
                        .foregroundStyle(FolkTheme.brightGold)
                        .lineLimit(2)
                }
                Spacer(minLength: 6)
                Button {
                    HubFluteBGMPlayer.shared.playUITap()
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.82)) {
                        selectSolar(solar)
                    }
                } label: {
                    Text("Mở tờ lịch")
                        .font(.system(size: compact ? 10.5 : 12, weight: .bold))
                        .foregroundStyle(FolkTheme.brightGold)
                        .padding(.horizontal, 11)
                        .padding(.vertical, 7)
                }
                .buttonStyle(FolkActionButtonStyle(variant: .primaryRed))
            }
        } else {
            let effectiveLeap = (VietnameseLunarCalendar.leapMonth(inLunarYear: convYear) == convMonth) ? convIsLeap : false
            if let convertedSolar = VietnameseLunarCalendar.convertLunarToSolar(
                lunarDay: clampedDay,
                lunarMonth: convMonth,
                lunarYear: convYear,
                isLeapMonth: effectiveLeap
            ) {
                HStack(spacing: 8) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Kết quả Dương lịch:")
                            .font(.system(size: compact ? 9 : 10.5, weight: .semibold))
                            .foregroundStyle(FolkTheme.parchment.opacity(0.75))
                        Text("\(convertedSolar.weekdayName), ngày \(convertedSolar.formattedDDMMYYYY)")
                            .font(.system(size: compact ? 11.5 : 13.5, weight: .bold, design: .serif))
                            .foregroundStyle(FolkTheme.brightGold)
                    }
                    Spacer(minLength: 6)
                    Button {
                        HubFluteBGMPlayer.shared.playUITap()
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.82)) {
                            selectSolar(convertedSolar)
                        }
                    } label: {
                        Text("Mở tờ lịch")
                            .font(.system(size: compact ? 10.5 : 12, weight: .bold))
                            .foregroundStyle(FolkTheme.brightGold)
                            .padding(.horizontal, 11)
                            .padding(.vertical, 7)
                    }
                    .buttonStyle(FolkActionButtonStyle(variant: .primaryRed))
                }
            } else {
                Text("Tháng \(convMonth) âm lịch năm \(String(convYear)) chỉ có 29 ngày (tháng thiếu), không có ngày 30.")
                    .font(.system(size: compact ? 10 : 11.5, weight: .semibold))
                    .foregroundStyle(Color(red: 1.0, green: 0.62, blue: 0.52))
            }
        }
    }

    private func dateStepperBox(title: String, value: Binding<Int>, range: ClosedRange<Int>, compact: Bool) -> some View {
        VStack(spacing: 3) {
            Text(title)
                .font(.system(size: compact ? 9 : 10.5, weight: .semibold))
                .foregroundStyle(FolkTheme.parchment.opacity(0.75))

            HStack(spacing: 4) {
                Button {
                    HubFluteBGMPlayer.shared.playUITap()
                    value.wrappedValue = max(range.lowerBound, value.wrappedValue - 1)
                } label: {
                    Image(systemName: "minus")
                        .font(.system(size: compact ? 9 : 11, weight: .black))
                        .foregroundStyle(FolkTheme.parchment)
                        .frame(width: compact ? 22 : 26, height: compact ? 22 : 26)
                        .background(Circle().fill(FolkTheme.warmWood))
                }
                .buttonStyle(.plain)

                Text(String(min(range.upperBound, max(range.lowerBound, value.wrappedValue))))
                    .font(.system(size: compact ? 12 : 14, weight: .black, design: .rounded))
                    .foregroundStyle(FolkTheme.brightGold)
                    .frame(minWidth: compact ? 32 : 42)
                    .lineLimit(1)

                Button {
                    HubFluteBGMPlayer.shared.playUITap()
                    value.wrappedValue = min(range.upperBound, value.wrappedValue + 1)
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: compact ? 9 : 11, weight: .black))
                        .foregroundStyle(FolkTheme.parchment)
                        .frame(width: compact ? 22 : 26, height: compact ? 22 : 26)
                        .background(Circle().fill(FolkTheme.warmWood))
                }
                .buttonStyle(.plain)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, compact ? 4 : 6)
        .padding(.horizontal, 4)
        .background(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(FolkTheme.darkWood.opacity(0.9))
                .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).strokeBorder(FolkTheme.warmGold.opacity(0.3), lineWidth: 0.8))
        )
    }

    // MARK: - Tab 3: Gadget Màn Hình Chính (Interactive Live Preview + Setup Guide)

    private func widgetStudioPanel(compact: Bool) -> some View {
        let previewSolar = todaySolar.addingDays(previewWidgetOffset)
        let previewInfo = VietnameseLunarCalendar.dayInfo(for: previewSolar)

        return ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: compact ? 8 : 11) {
                HStack(spacing: 8) {
                    sectionTitle("Gadget Lịch Âm Lật Tờ Ngoài Màn Hình Chính", icon: "apps.iphone", compact: compact)
                    Spacer()
                    Button {
                        HubFluteBGMPlayer.shared.playUITap()
                        #if canImport(WidgetKit)
                        WidgetCenter.shared.reloadAllTimelines()
                        #endif
                        withAnimation(.easeInOut(duration: 0.2)) {
                            showReloadToast = true
                        }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                showReloadToast = false
                            }
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: showReloadToast ? "checkmark.circle.fill" : "arrow.clockwise")
                            Text(showReloadToast ? "Đã đồng bộ" : "Làm mới")
                        }
                        .font(.system(size: compact ? 9.5 : 11, weight: .bold))
                        .foregroundStyle(FolkTheme.brightGold)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                    }
                    .buttonStyle(FolkActionButtonStyle(variant: showReloadToast ? .jadeAccent : .secondaryWood))
                }

                // Chọn kích cỡ Widget xem trước
                HStack(spacing: 6) {
                    ForEach(WidgetPreviewSize.allCases) { sizeOpt in
                        let isChosen = previewWidgetSize == sizeOpt
                        Button {
                            HubFluteBGMPlayer.shared.playUITap()
                            withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) {
                                previewWidgetSize = sizeOpt
                            }
                        } label: {
                            Text(sizeOpt.rawValue)
                                .font(.system(size: compact ? 9.5 : 11, weight: .bold))
                                .foregroundStyle(isChosen ? FolkTheme.brightGold : FolkTheme.parchment.opacity(0.75))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, compact ? 5 : 6.5)
                                .background(
                                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                                        .fill(isChosen ? FolkTheme.lacquerRed : FolkTheme.pitInteriorDark)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 9, style: .continuous)
                                                .strokeBorder(FolkTheme.warmGold.opacity(isChosen ? 0.9 : 0.3), lineWidth: 1)
                                        )
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }

                // Khung mô phỏng màn hình chính iOS — cho phép BẤM THỬ hiệu ứng lật tờ lịch ngay tại đây!
                VStack(spacing: 6) {
                    interactiveWidgetMockup(info: previewInfo, compact: compact)
                        .frame(maxWidth: .infinity)

                    Text("Chạm nút ◀ / Lật ▶ trên khung xem trước để thử hiệu ứng lật tờ lịch ngay ngoài màn hình chính (iOS 17+).")
                        .font(.system(size: compact ? 9 : 10.5, weight: .medium))
                        .foregroundStyle(FolkTheme.parchment.opacity(0.78))
                        .multilineTextAlignment(.center)
                }
                .padding(compact ? 8 : 11)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [Color(red: 0.14, green: 0.20, blue: 0.28), Color(red: 0.19, green: 0.12, blue: 0.18)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(FolkTheme.warmGold.opacity(0.35), lineWidth: 1)
                        )
                )

                // Hướng dẫn 4 bước thêm Gadget ra màn hình chính iPhone / iPad
                VStack(alignment: .leading, spacing: compact ? 4 : 6) {
                    sectionTitle("Cách Thêm Gadget Ra Màn Hình Chính", icon: "hand.tap.fill", compact: compact)

                    guideStep(num: "1", text: "Về màn hình chính iPhone/iPad và nhấn giữ vùng trống cho tới khi các biểu tượng rung nhẹ.", compact: compact)
                    guideStep(num: "2", text: "Chạm nút Sửa → Thêm tiện ích (hoặc dấu + ở góc trên bên trái màn hình).", compact: compact)
                    guideStep(num: "3", text: "Tìm tên “Dân Gian Việt”, chọn kiểu Lịch Âm Việt Nam (cỡ Nhỏ, Vừa hoặc Lớn) rồi bấm Thêm tiện ích.", compact: compact)
                    guideStep(num: "4", text: "Bấm nút Lật ▶ ngay trên tờ lịch ngoài màn hình chính để lật xem trước các ngày sắp tới (tự động về Hôm nay khi sang ngày mới!).", compact: compact)
                }
            }
            .padding(.bottom, 4)
        }
    }

    @ViewBuilder
    private func interactiveWidgetMockup(info: VietnameseCalendarDayInfo, compact: Bool) -> some View {
        let isSmall = previewWidgetSize == .small
        let isLarge = previewWidgetSize == .large
        let widgetW: CGFloat = isSmall ? (compact ? 142 : 164) : (compact ? 290 : 340)
        let widgetH: CGFloat = isLarge ? (compact ? 176 : 210) : (compact ? 132 : 154)

        VStack(spacing: 0) {
            // Đốc đỏ sơn mài
            HStack {
                Text("THÁNG \(info.solar.month) • \(String(info.solar.year))")
                    .font(.system(size: compact ? 8.5 : 10, weight: .black, design: .serif))
                    .foregroundStyle(FolkTheme.brightGold)
                Spacer()
                if previewWidgetOffset != 0 {
                    Button {
                        stepPreviewWidget(reset: true)
                    } label: {
                        Text(previewWidgetOffset > 0 ? "+\(previewWidgetOffset) ngày ↺" : "\(previewWidgetOffset) ngày ↺")
                            .font(.system(size: compact ? 8 : 9, weight: .black, design: .rounded))
                            .foregroundStyle(FolkTheme.lacquerRed)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Capsule().fill(FolkTheme.brightGold))
                    }
                    .buttonStyle(.plain)
                } else {
                    Text(info.yearCanChi)
                        .font(.system(size: compact ? 8 : 9.5, weight: .bold))
                        .foregroundStyle(FolkTheme.parchment.opacity(0.9))
                }
            }
            .padding(.horizontal, 10)
            .frame(height: compact ? 24 : 28)
            .background(FolkTheme.lacquerRed)

            // Tờ lịch có hiệu ứng push/flip khi bấm nút
            ZStack {
                HStack(spacing: 8) {
                    VStack(spacing: 1) {
                        Text(info.solar.weekdayName.uppercased())
                            .font(.system(size: compact ? 8 : 9.5, weight: .black, design: .serif))
                            .foregroundStyle(info.isRedDay ? FolkTheme.lacquerRed : FolkTheme.inkBrown)
                        Text("\(info.solar.day)")
                            .font(.system(size: isSmall ? (compact ? 34 : 42) : (compact ? 42 : 50), weight: .black, design: .serif))
                            .foregroundStyle(info.isRedDay ? FolkTheme.lacquerRed : FolkTheme.inkBrown)
                            .contentTransition(.numericText(countsDown: previewWidgetDirection < 0))
                        Text(info.lunar.shortBadgeText)
                            .font(.system(size: compact ? 9 : 10.5, weight: .black))
                            .foregroundStyle(FolkTheme.lacquerRed)
                    }
                    .frame(maxWidth: isSmall ? .infinity : widgetW * 0.44)

                    if !isSmall {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("\(info.lunar.vietnameseDayTitle) • \(info.lunar.vietnameseMonthName)")
                                .font(.system(size: compact ? 9.5 : 11, weight: .bold, design: .serif))
                                .foregroundStyle(FolkTheme.inkBrown)
                                .lineLimit(1)

                            Text("Ngày \(info.dayCanChi) • \(info.auspiciousStatus.isHoangDao ? "Hoàng Đạo" : "Hắc Đạo")")
                                .font(.system(size: compact ? 8.5 : 10, weight: .semibold))
                                .foregroundStyle(info.auspiciousStatus.isHoangDao ? FolkTheme.jadeGreen : FolkTheme.subtleInk)
                                .lineLimit(1)

                            if let hol = info.primaryHoliday {
                                Text(hol.title)
                                    .font(.system(size: compact ? 8.5 : 10, weight: .bold))
                                    .foregroundStyle(FolkTheme.lacquerRed)
                                    .lineLimit(1)
                            } else {
                                Text("“\(info.proverb)”")
                                    .font(.system(size: compact ? 8 : 9.5, weight: .medium, design: .serif))
                                    .italic()
                                    .foregroundStyle(FolkTheme.subtleInk)
                                    .lineLimit(2)
                            }

                            if isLarge {
                                HStack(spacing: 4) {
                                    ForEach(1...4, id: \.self) { ahead in
                                        let nextS = info.solar.addingDays(ahead)
                                        let nextL = VietnameseLunarCalendar.convertSolarToLunar(nextS)
                                        VStack(spacing: 1) {
                                            Text(nextS.shortWeekdayName)
                                                .font(.system(size: 7.5, weight: .bold))
                                                .foregroundStyle(nextS.isSunday ? FolkTheme.lacquerRed : FolkTheme.subtleInk)
                                            Text("\(nextS.day)")
                                                .font(.system(size: 10, weight: .black, design: .serif))
                                                .foregroundStyle(FolkTheme.inkBrown)
                                            Text(nextL.compactGridLabel)
                                                .font(.system(size: 7.5, weight: .semibold))
                                                .foregroundStyle(FolkTheme.lacquerRed)
                                        }
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 3)
                                        .background(RoundedRectangle(cornerRadius: 6).fill(FolkTheme.warmGold.opacity(0.18)))
                                    }
                                }
                                .padding(.top, 2)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .padding(.horizontal, 10)
                .id(previewWidgetFlipCount)
                .transition(.push(from: previewWidgetDirection >= 0 ? .bottom : .top))
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .clipped()
            .background(FolkTheme.parchmentGradient)

            // Thanh nút Lật tờ lịch ngay trên Widget
            HStack(spacing: 6) {
                Button {
                    stepPreviewWidget(delta: -1)
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 9.5, weight: .black))
                        .foregroundStyle(FolkTheme.parchment)
                        .frame(width: 26, height: 22)
                        .background(Capsule().fill(FolkTheme.darkWood))
                }
                .buttonStyle(.plain)

                Spacer()

                Button {
                    stepPreviewWidget(delta: 1)
                } label: {
                    HStack(spacing: 3) {
                        Text("Lật tờ")
                        Image(systemName: "arrow.turn.right.up")
                    }
                    .font(.system(size: 9.5, weight: .black))
                    .foregroundStyle(FolkTheme.brightGold)
                    .padding(.horizontal, 9)
                    .frame(height: 22)
                    .background(Capsule().fill(FolkTheme.lacquerRed))
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Color(red: 0.91, green: 0.83, blue: 0.69))
        }
        .frame(width: widgetW, height: widgetH)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(FolkTheme.goldBorderGradient, lineWidth: 1.8)
        )
        .shadow(color: Color.black.opacity(0.5), radius: 10, y: 5)
    }

    private func stepPreviewWidget(delta: Int = 0, reset: Bool = false) {
        #if os(iOS)
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        #endif
        HubFluteBGMPlayer.shared.playUITap()
        let dir: Int
        if reset {
            dir = previewWidgetOffset > 0 ? -1 : 1
        } else {
            dir = delta >= 0 ? 1 : -1
        }
        previewWidgetDirection = dir
        withAnimation(.spring(response: 0.36, dampingFraction: 0.82)) {
            if reset {
                previewWidgetOffset = 0
            } else {
                previewWidgetOffset = max(
                    LunarWidgetConstants.minFlipOffset,
                    min(LunarWidgetConstants.maxFlipOffset, previewWidgetOffset + delta)
                )
            }
            previewWidgetFlipCount &+= 1
        }
    }

    // MARK: - Helpers

    private func sectionTitle(_ text: String, icon: String, compact: Bool) -> some View {
        HStack(spacing: 5) {
            Image(systemName: icon)
                .font(.system(size: compact ? 11 : 13, weight: .bold))
                .foregroundStyle(FolkTheme.warmGold)
            Text(text)
                .font(.system(size: compact ? 11.5 : 13.5, weight: .black, design: .serif))
                .foregroundStyle(FolkTheme.brightGold)
        }
    }

    private func infoChip(title: String, value: String, compact: Bool) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.system(size: compact ? 8.5 : 10, weight: .medium))
                .foregroundStyle(FolkTheme.parchment.opacity(0.72))
            Text(value)
                .font(.system(size: compact ? 11 : 13, weight: .bold, design: .serif))
                .foregroundStyle(FolkTheme.brightGold)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, compact ? 8 : 10)
        .padding(.vertical, compact ? 5 : 7)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(FolkTheme.pitInteriorDark.opacity(0.75))
                .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(FolkTheme.warmGold.opacity(0.28), lineWidth: 0.8))
        )
    }

    private func guideStep(num: String, text: String, compact: Bool) -> some View {
        HStack(alignment: .top, spacing: 7) {
            Text(num)
                .font(.system(size: compact ? 9.5 : 11, weight: .black, design: .rounded))
                .foregroundStyle(FolkTheme.brightGold)
                .frame(width: compact ? 18 : 22, height: compact ? 18 : 22)
                .background(Circle().fill(FolkTheme.lacquerRed))
            Text(text)
                .font(.system(size: compact ? 10 : 12, weight: .medium))
                .foregroundStyle(FolkTheme.parchment.opacity(0.92))
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func selectSolar(_ solar: SolarDate) {
        selectedSolar = solar
        displayedMonth = solar.month
        displayedYear = solar.year
    }

    private func stepDisplayedMonth(by delta: Int) {
        var m = displayedMonth + delta
        var y = displayedYear
        while m > 12 {
            m -= 12
            y += 1
        }
        while m < 1 {
            m += 12
            y -= 1
        }
        displayedMonth = m
        displayedYear = min(2100, max(1900, y))
    }
}

/// Wrapper kết nối nút bấm bên ngoài với hiệu ứng lật tờ 3D bên trong `LunarBlocSheetView`.
private struct AnimatedBlocContainer: View {
    let dayInfo: VietnameseCalendarDayInfo
    let isToday: Bool
    let offsetFromToday: Int
    let compact: Bool
    let externalFlipTrigger: Int
    let externalFlipDelta: Int
    let onStepDay: (Int) -> Void

    @State private var departingInfo: VietnameseCalendarDayInfo? = nil
    @State private var flipProgress: CGFloat = 0
    @State private var flipDirection: Int = 1
    @State private var isAnimating = false

    var body: some View {
        ZStack {
            LunarBlocSheetView(
                dayInfo: dayInfo,
                isToday: isToday,
                offsetFromToday: offsetFromToday,
                compact: compact,
                onStepDay: onStepDay
            )
            .opacity(isAnimating ? 0 : 1)

            if isAnimating {
                GeometryReader { geo in
                    let h = geo.size.height
                    let headerH = max(compact ? 40 : 54, min(compact ? 48 : 66, h * 0.165))
                    let sheetH = max(120, h - headerH)

                    ZStack {
                        // Lịch đích nằm dưới
                        LunarBlocSheetView(
                            dayInfo: flipDirection > 0 ? dayInfo : (departingInfo ?? dayInfo),
                            isToday: isToday,
                            offsetFromToday: offsetFromToday,
                            compact: compact,
                            onStepDay: { _ in }
                        )

                        // Tờ đang lật (3D curl từ rãnh xé trên xuống)
                        let activeAngle = flipDirection > 0
                            ? Double(flipProgress) * 105.0
                            : Double(1.0 - flipProgress) * 105.0
                        let activeOpacity = flipDirection > 0
                            ? max(0.0, 1.0 - Double(max(0, flipProgress - 0.55)) * 2.2)
                            : min(1.0, Double(flipProgress) * 2.4 + 0.15)

                        LunarBlocSheetView(
                            dayInfo: flipDirection > 0 ? (departingInfo ?? dayInfo) : dayInfo,
                            isToday: isToday,
                            offsetFromToday: offsetFromToday,
                            compact: compact,
                            onStepDay: { _ in }
                        )
                        .mask(
                            VStack(spacing: 0) {
                                Color.clear.frame(height: headerH)
                                Color.white.frame(height: sheetH)
                            }
                        )
                        .rotation3DEffect(
                            .degrees(activeAngle),
                            axis: (x: 1, y: 0.06, z: 0),
                            anchor: UnitPoint(x: 0.5, y: headerH / max(1, h)),
                            anchorZ: 0,
                            perspective: 0.44
                        )
                        .opacity(activeOpacity)
                    }
                }
                .allowsHitTesting(false)
            }
        }
        .onChange(of: externalFlipTrigger) { _ in
            guard externalFlipDelta != 0, !isAnimating else { return }
            #if os(iOS)
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            #endif
            HubFluteBGMPlayer.shared.playUITap()

            departingInfo = dayInfo
            flipDirection = externalFlipDelta > 0 ? 1 : -1
            flipProgress = 0
            isAnimating = true

            onStepDay(externalFlipDelta)

            withAnimation(.timingCurve(0.24, 0.84, 0.34, 1.0, duration: 0.40)) {
                flipProgress = 1.0
            }

            DispatchQueue.main.asyncAfter(deadline: .now() + 0.42) {
                isAnimating = false
                departingInfo = nil
                flipProgress = 0
            }
        }
    }
}
