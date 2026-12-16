import SwiftUI
import WidgetKit

// MARK: - Widget Entry & Timeline Provider

struct LunarBlocEntry: TimelineEntry {
    let date: Date
    let dayInfo: VietnameseCalendarDayInfo
    let dayOffset: Int
    let flipDirection: Int
    let flipCounter: Int
    let upcomingDays: [VietnameseCalendarDayInfo]

    /// Định danh duy nhất cho mỗi lần lật tờ lịch để SwiftUI chạy hiệu ứng lật/đẩy tờ giấy mượt mà.
    var pageID: String {
        "\(dayInfo.solar.julianDay)-\(flipCounter)"
    }

    var isToday: Bool {
        dayOffset == 0
    }

    var offsetBadgeText: String {
        if dayOffset == 0 { return "Hôm nay" }
        return dayOffset > 0 ? "+\(dayOffset) ngày" : "\(dayOffset) ngày"
    }
}

struct LunarBlocTimelineProvider: TimelineProvider {
    func placeholder(in context: Context) -> LunarBlocEntry {
        makeEntry(for: Date(), state: LunarWidgetFlipState(dayOffset: 0, flipDirection: 0, flipCounter: 0, anchorJulianDay: 0))
    }

    func getSnapshot(in context: Context, completion: @escaping (LunarBlocEntry) -> Void) {
        let now = Date()
        let state = LunarWidgetFlipStore.currentState(now: now)
        completion(makeEntry(for: now, state: state))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<LunarBlocEntry>) -> Void) {
        let now = Date()
        let state = LunarWidgetFlipStore.currentState(now: now)
        let currentEntry = makeEntry(for: now, state: state)

        // Tự động làm mới vào 00:00:05 sáng ngày hôm sau (theo lịch hệ thống / Việt Nam) để tờ lịch sang ngày mới chuẩn xác
        let cal = VietnameseLunarCalendar.vietnamGregorianCalendar
        let startOfToday = cal.startOfDay(for: now)
        let nextMidnight = cal.date(byAdding: .day, value: 1, to: startOfToday)?.addingTimeInterval(5)
            ?? now.addingTimeInterval(3600 * 6)

        // Entry tại nửa đêm ngày mới tự động trở về đúng Hôm nay (offset = 0)
        let tomorrowResetState = LunarWidgetFlipState(
            dayOffset: 0,
            flipDirection: 1,
            flipCounter: state.flipCounter &+ 1,
            anchorJulianDay: SolarDate.from(date: nextMidnight).julianDay
        )
        let nextDayEntry = makeEntry(for: nextMidnight, state: tomorrowResetState)

        let timeline = Timeline(entries: [currentEntry, nextDayEntry], policy: .atEnd)
        completion(timeline)
    }

    private func makeEntry(for now: Date, state: LunarWidgetFlipState) -> LunarBlocEntry {
        let baseSolar = SolarDate.from(date: now)
        let targetSolar = baseSolar.addingDays(state.dayOffset)
        let targetInfo = VietnameseLunarCalendar.dayInfo(for: targetSolar)
        let upcoming = (1...5).map { step in
            VietnameseLunarCalendar.dayInfo(for: targetSolar.addingDays(step))
        }
        return LunarBlocEntry(
            date: now,
            dayInfo: targetInfo,
            dayOffset: state.dayOffset,
            flipDirection: state.flipDirection,
            flipCounter: state.flipCounter,
            upcomingDays: upcoming
        )
    }
}

// MARK: - Folk Palette (đồng bộ 100% với FolkTheme trong app chính)

private enum LunarWidgetPalette {
    static let darkWood = Color(red: 0.22, green: 0.12, blue: 0.06)
    static let lacquerRed = Color(red: 0.64, green: 0.14, blue: 0.11)
    static let lacquerDeep = Color(red: 0.44, green: 0.07, blue: 0.06)
    static let warmGold = Color(red: 0.88, green: 0.67, blue: 0.26)
    static let brightGold = Color(red: 0.98, green: 0.83, blue: 0.42)
    static let jadeGreen = Color(red: 0.17, green: 0.50, blue: 0.33)
    static let parchmentLight = Color(red: 0.99, green: 0.96, blue: 0.89)
    static let parchmentWarm = Color(red: 0.94, green: 0.88, blue: 0.76)
    static let parchmentFooter = Color(red: 0.90, green: 0.82, blue: 0.68)
    static let inkBrown = Color(red: 0.20, green: 0.11, blue: 0.06)
    static let subtleInk = Color(red: 0.42, green: 0.29, blue: 0.19)

    static let headerGradient = LinearGradient(
        colors: [lacquerRed, lacquerDeep],
        startPoint: .top,
        endPoint: .bottom
    )

    static let parchmentGradient = LinearGradient(
        colors: [parchmentLight, parchmentWarm],
        startPoint: .top,
        endPoint: .bottom
    )
}

// MARK: - Widget Views

struct LunarBlocWidgetEntryView: View {
    @Environment(\.widgetFamily) private var family
    let entry: LunarBlocEntry

    var body: some View {
        Group {
            switch family {
            case .systemSmall:
                smallBlocView
            case .systemLarge:
                largeBlocView
            default:
                mediumBlocView
            }
        }
        .widgetURL(LunarWidgetConstants.deepLinkURL(dayOffset: entry.dayOffset))
        .compatWidgetBackground {
            LunarWidgetPalette.parchmentGradient
        }
    }

    private var sheetTransition: AnyTransition {
        .push(from: entry.flipDirection >= 0 ? .bottom : .top)
    }

    // MARK: - Small Widget (2×2): Tờ Lịch Bloc Treo Tường Thu Gọn

    private var smallBlocView: some View {
        let info = entry.dayInfo
        let dayColor = info.isRedDay ? LunarWidgetPalette.lacquerRed : LunarWidgetPalette.inkBrown

        return VStack(spacing: 0) {
            // Đốc đỏ sơn mài
            HStack(spacing: 4) {
                Text("T\(info.solar.month) • \(String(info.solar.year))")
                    .font(.system(size: 10.5, weight: .black, design: .serif))
                    .foregroundStyle(LunarWidgetPalette.brightGold)
                    .lineLimit(1)

                Spacer(minLength: 2)

                if !entry.isToday {
                    resetPillButton(label: entry.dayOffset > 0 ? "+\(entry.dayOffset)N ↺" : "\(entry.dayOffset)N ↺", compact: true)
                } else {
                    Text(info.zodiacSymbol)
                        .font(.system(size: 11))
                }
            }
            .padding(.horizontal, 10)
            .frame(height: 28)
            .background(LunarWidgetPalette.headerGradient)
            .overlay(alignment: .bottom) { perforatedTearLine(count: 14) }

            // Tờ giấy lịch có hiệu ứng lật tờ
            ZStack(alignment: .bottomTrailing) {
                VStack(spacing: 1) {
                    Text(info.solar.weekdayName.uppercased())
                        .font(.system(size: 9.5, weight: .black, design: .serif))
                        .foregroundStyle(dayColor)
                        .lineLimit(1)

                    Text("\(info.solar.day)")
                        .font(.system(size: 46, weight: .black, design: .serif))
                        .foregroundStyle(dayColor)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                        .contentTransition(.numericText(countsDown: entry.flipDirection < 0))

                    HStack(spacing: 4) {
                        Text(info.lunar.shortBadgeText)
                            .font(.system(size: 10.5, weight: .black))
                            .foregroundStyle(LunarWidgetPalette.lacquerRed)

                        Circle()
                            .fill(info.auspiciousStatus.isHoangDao ? LunarWidgetPalette.jadeGreen : LunarWidgetPalette.subtleInk.opacity(0.55))
                            .frame(width: 5, height: 5)
                    }

                    Text(info.primaryHoliday?.title ?? "Ngày \(info.dayCanChi)")
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundStyle(info.primaryHoliday != nil ? LunarWidgetPalette.lacquerRed : LunarWidgetPalette.subtleInk)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                        .padding(.horizontal, 6)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .id(entry.pageID)
                .transition(sheetTransition)

                WidgetCornerCurlShape()
                    .fill(Color(red: 0.85, green: 0.77, blue: 0.62))
                    .frame(width: 14, height: 14)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .clipped()
            .background(LunarWidgetPalette.parchmentGradient)

            // Thanh nút Lật tờ lịch trực tiếp trên Widget (iOS 17+)
            HStack(spacing: 6) {
                flipIconButton(delta: -1, systemImage: "chevron.left", compact: true)
                Spacer(minLength: 2)
                flipForwardPillButton(title: "Lật", compact: true)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .background(LunarWidgetPalette.parchmentFooter)
        }
    }

    // MARK: - Medium Widget (4×2): Tờ Lịch Bloc + Thông Tin Chi Tiết & Lật Tờ

    private var mediumBlocView: some View {
        let info = entry.dayInfo
        let dayColor = info.isRedDay ? LunarWidgetPalette.lacquerRed : LunarWidgetPalette.inkBrown

        return VStack(spacing: 0) {
            // Đốc đỏ sơn mài liền khối
            HStack(spacing: 6) {
                HStack(spacing: 5) {
                    Circle()
                        .fill(LunarWidgetPalette.brightGold)
                        .frame(width: 6, height: 6)
                    Text("LỊCH ÂM VIỆT • THÁNG \(info.solar.month)/\(String(info.solar.year))")
                        .font(.system(size: 10.5, weight: .black, design: .serif))
                        .tracking(0.6)
                        .foregroundStyle(LunarWidgetPalette.brightGold)
                        .lineLimit(1)
                }

                Spacer(minLength: 4)

                if !entry.isToday {
                    resetPillButton(label: "\(entry.offsetBadgeText) • Hôm nay ↺", compact: false)
                } else {
                    Text("Năm \(info.yearCanChi) \(info.zodiacSymbol)")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(LunarWidgetPalette.parchmentLight.opacity(0.95))
                        .lineLimit(1)
                }
            }
            .padding(.horizontal, 12)
            .frame(height: 29)
            .background(LunarWidgetPalette.headerGradient)
            .overlay(alignment: .bottom) { perforatedTearLine(count: 28) }

            // Nội dung tờ lịch chia 2 phần (Trái: Ngày Dương/Âm lớn • Phải: Can Chi, Hoàng Đạo, Ca dao + Nút lật tờ)
            HStack(spacing: 0) {
                // Cột trái: Số ngày lớn (chạy transition đẩy lên khi lật tờ!)
                VStack(spacing: 1) {
                    Text(info.solar.weekdayName.uppercased())
                        .font(.system(size: 10, weight: .black, design: .serif))
                        .foregroundStyle(dayColor)
                        .lineLimit(1)

                    Text("\(info.solar.day)")
                        .font(.system(size: 54, weight: .black, design: .serif))
                        .foregroundStyle(dayColor)
                        .lineLimit(1)
                        .minimumScaleFactor(0.72)
                        .contentTransition(.numericText(countsDown: entry.flipDirection < 0))

                    Text(info.lunar.shortBadgeText)
                        .font(.system(size: 11, weight: .black))
                        .foregroundStyle(LunarWidgetPalette.brightGold)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(LunarWidgetPalette.lacquerRed))
                }
                .frame(width: 118)
                .frame(maxHeight: .infinity)
                .id(entry.pageID)
                .transition(sheetTransition)

                // Đường kẻ dọc mảnh truyền thống
                Rectangle()
                    .fill(LunarWidgetPalette.warmGold.opacity(0.45))
                    .frame(width: 1)
                    .padding(.vertical, 10)

                // Cột phải: Chi tiết Âm lịch + Thanh nút Lật tờ
                VStack(alignment: .leading, spacing: 4) {
                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 4) {
                            Text("\(info.lunar.vietnameseDayTitle) • \(info.lunar.vietnameseMonthName)")
                                .font(.system(size: 11.5, weight: .bold, design: .serif))
                                .foregroundStyle(LunarWidgetPalette.inkBrown)
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                        }

                        HStack(spacing: 5) {
                            Text("Ngày \(info.dayCanChi)")
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(LunarWidgetPalette.subtleInk)
                                .lineLimit(1)

                            Text("•")
                                .foregroundStyle(LunarWidgetPalette.warmGold)

                            Text(info.auspiciousStatus.isHoangDao ? "Hoàng Đạo" : "Hắc Đạo")
                                .font(.system(size: 9.5, weight: .bold))
                                .foregroundStyle(info.auspiciousStatus.isHoangDao ? LunarWidgetPalette.jadeGreen : LunarWidgetPalette.subtleInk)
                                .lineLimit(1)
                        }

                        if let holiday = info.primaryHoliday {
                            HStack(spacing: 3) {
                                Image(systemName: "sparkles")
                                    .font(.system(size: 8.5))
                                Text(holiday.title)
                                    .font(.system(size: 10, weight: .bold))
                                    .lineLimit(1)
                            }
                            .foregroundStyle(LunarWidgetPalette.lacquerRed)
                        } else {
                            Text("“\(info.proverb)”")
                                .font(.system(size: 9.5, weight: .medium, design: .serif))
                                .italic()
                                .foregroundStyle(LunarWidgetPalette.subtleInk)
                                .lineLimit(2)
                                .minimumScaleFactor(0.85)
                        }
                    }
                    .id(entry.pageID)
                    .transition(sheetTransition)

                    Spacer(minLength: 2)

                    // Thanh nút lật tờ lịch tương tác
                    HStack(spacing: 6) {
                        flipIconButton(delta: -1, systemImage: "chevron.left", compact: false)

                        if !entry.isToday {
                            resetPillButton(label: "Hôm nay", compact: true)
                        } else {
                            Text("Tiết \(info.solarTerm)")
                                .font(.system(size: 9, weight: .semibold))
                                .foregroundStyle(LunarWidgetPalette.subtleInk.opacity(0.85))
                                .lineLimit(1)
                        }

                        Spacer(minLength: 2)

                        flipForwardPillButton(title: "Lật tờ", compact: false)
                    }
                }
                .padding(.horizontal, 11)
                .padding(.vertical, 8)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .clipped()
            .background(LunarWidgetPalette.parchmentGradient)
        }
    }

    // MARK: - Large Widget (4×4): Trọn Bộ Tờ Lịch Bloc + Thanh Xem Trước 5 Ngày Sắp Tới

    private var largeBlocView: some View {
        let info = entry.dayInfo
        let dayColor = info.isRedDay ? LunarWidgetPalette.lacquerRed : LunarWidgetPalette.inkBrown

        return VStack(spacing: 0) {
            // Đốc đỏ sơn mài có đinh đồng
            HStack(spacing: 8) {
                Circle()
                    .fill(LunarWidgetPalette.brightGold)
                    .frame(width: 8, height: 8)

                VStack(alignment: .leading, spacing: 0.5) {
                    Text("THÁNG \(info.solar.month) • NĂM \(String(info.solar.year))")
                        .font(.system(size: 12, weight: .black, design: .serif))
                        .tracking(0.8)
                        .foregroundStyle(LunarWidgetPalette.brightGold)
                    Text("Lịch Âm Việt Nam • Năm \(info.yearCanChi) \(info.zodiacSymbol)")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(LunarWidgetPalette.parchmentLight.opacity(0.9))
                }

                Spacer(minLength: 4)

                if !entry.isToday {
                    resetPillButton(label: "\(entry.offsetBadgeText) ↺", compact: false)
                } else {
                    Circle()
                        .fill(LunarWidgetPalette.brightGold)
                        .frame(width: 8, height: 8)
                }
            }
            .padding(.horizontal, 14)
            .frame(height: 44)
            .background(LunarWidgetPalette.headerGradient)
            .overlay(alignment: .bottom) { perforatedTearLine(count: 30) }

            // Thân tờ lịch Bloc
            ZStack(alignment: .bottomTrailing) {
                VStack(spacing: 5) {
                    HStack {
                        Text(info.solar.weekdayName.uppercased())
                            .font(.system(size: 12.5, weight: .black, design: .serif))
                            .tracking(1.0)
                            .foregroundStyle(dayColor)

                        Spacer()

                        Text(info.auspiciousStatus.fullDescription)
                            .font(.system(size: 9.5, weight: .bold))
                            .foregroundStyle(info.auspiciousStatus.isHoangDao ? LunarWidgetPalette.jadeGreen : LunarWidgetPalette.subtleInk)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 2.5)
                            .background(
                                Capsule().fill(
                                    (info.auspiciousStatus.isHoangDao ? LunarWidgetPalette.jadeGreen : LunarWidgetPalette.subtleInk)
                                        .opacity(0.12)
                                )
                            )
                    }
                    .padding(.horizontal, 14)
                    .padding(.top, 8)

                    if let holiday = info.primaryHoliday {
                        HStack(spacing: 4) {
                            Image(systemName: "sparkles").font(.system(size: 9))
                            Text(holiday.title).font(.system(size: 10.5, weight: .bold))
                        }
                        .foregroundStyle(LunarWidgetPalette.brightGold)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(LunarWidgetPalette.lacquerRed))
                    }

                    // Số ngày Dương + Khối Âm Lịch
                    HStack(alignment: .center, spacing: 14) {
                        Text("\(info.solar.day)")
                            .font(.system(size: 74, weight: .black, design: .serif))
                            .foregroundStyle(dayColor)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                            .contentTransition(.numericText(countsDown: entry.flipDirection < 0))

                        VStack(alignment: .leading, spacing: 3) {
                            Text("\(info.lunar.vietnameseDayTitle) • \(info.lunar.vietnameseMonthName)")
                                .font(.system(size: 13, weight: .black, design: .serif))
                                .foregroundStyle(LunarWidgetPalette.lacquerRed)
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)

                            Text("Ngày \(info.dayCanChi) • Tháng \(info.monthCanChi)")
                                .font(.system(size: 10.5, weight: .semibold))
                                .foregroundStyle(LunarWidgetPalette.inkBrown)
                                .lineLimit(1)

                            Text("Tiết \(info.solarTerm) • Tháng \(info.lunar.isFullMonth ? "đủ (30)" : "thiếu (29)")")
                                .font(.system(size: 9.5, weight: .medium))
                                .foregroundStyle(LunarWidgetPalette.subtleInk)
                                .lineLimit(1)

                            let goodHoursText = info.auspiciousHours.prefix(4).map { "\($0.chiName) (\($0.timeRange))" }.joined(separator: ", ")
                            Text("Giờ tốt: \(goodHoursText)")
                                .font(.system(size: 9, weight: .medium))
                                .foregroundStyle(LunarWidgetPalette.jadeGreen)
                                .lineLimit(1)
                        }
                    }
                    .padding(.horizontal, 14)

                    Text("“\(info.proverb)”")
                        .font(.system(size: 10.5, weight: .medium, design: .serif))
                        .italic()
                        .foregroundStyle(LunarWidgetPalette.subtleInk)
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                        .padding(.horizontal, 16)

                    Spacer(minLength: 0)
                }
                .id(entry.pageID)
                .transition(sheetTransition)

                WidgetCornerCurlShape()
                    .fill(Color(red: 0.85, green: 0.77, blue: 0.62))
                    .frame(width: 18, height: 18)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .clipped()
            .background(LunarWidgetPalette.parchmentGradient)

            // Dải xem trước 5 ngày tiếp theo + thanh nút Lật tờ
            VStack(spacing: 6) {
                HStack(spacing: 5) {
                    ForEach(entry.upcomingDays, id: \.solar.julianDay) { nextInfo in
                        VStack(spacing: 1) {
                            Text(nextInfo.solar.shortWeekdayName)
                                .font(.system(size: 8.5, weight: .bold))
                                .foregroundStyle(nextInfo.solar.isSunday ? LunarWidgetPalette.lacquerRed : LunarWidgetPalette.subtleInk)
                            Text("\(nextInfo.solar.day)")
                                .font(.system(size: 12.5, weight: .black, design: .serif))
                                .foregroundStyle(nextInfo.isRedDay ? LunarWidgetPalette.lacquerRed : LunarWidgetPalette.inkBrown)
                            Text(nextInfo.lunar.compactGridLabel)
                                .font(.system(size: 8.5, weight: .bold))
                                .foregroundStyle(
                                    (nextInfo.lunar.isMung1 || nextInfo.lunar.isRam)
                                        ? LunarWidgetPalette.lacquerRed
                                        : LunarWidgetPalette.subtleInk
                                )
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 4)
                        .background(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(LunarWidgetPalette.parchmentLight.opacity(0.85))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                                        .strokeBorder(LunarWidgetPalette.warmGold.opacity(0.4), lineWidth: 0.8)
                                )
                        )
                    }
                }

                HStack(spacing: 8) {
                    flipTextButton(delta: -1, label: "◀ Hôm trước")
                    Spacer()
                    if !entry.isToday {
                        resetPillButton(label: "Hôm nay", compact: false)
                    }
                    Spacer()
                    flipForwardPillButton(title: "Lật tờ ngày tới", compact: false)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(LunarWidgetPalette.parchmentFooter)
        }
    }

    // MARK: - Interactive Flip Buttons (iOS 17+ AppIntent + iOS 16 Graceful Static Pill)

    @ViewBuilder
    private func flipIconButton(delta: Int, systemImage: String, compact: Bool) -> some View {
        let label = Image(systemName: systemImage)
            .font(.system(size: compact ? 10 : 11, weight: .black))
            .foregroundStyle(LunarWidgetPalette.parchmentLight)
            .frame(width: compact ? 26 : 28, height: compact ? 22 : 24)
            .background(Capsule().fill(LunarWidgetPalette.darkWood))

        if #available(iOS 17.0, *) {
            Button(intent: FlipLunarDayIntent(delta: delta)) {
                label
            }
            .buttonStyle(.plain)
        } else {
            label.opacity(0.6)
        }
    }

    @ViewBuilder
    private func flipTextButton(delta: Int, label text: String) -> some View {
        let content = Text(text)
            .font(.system(size: 10.5, weight: .bold))
            .foregroundStyle(LunarWidgetPalette.parchmentLight)
            .padding(.horizontal, 10)
            .frame(height: 25)
            .background(Capsule().fill(LunarWidgetPalette.darkWood))

        if #available(iOS 17.0, *) {
            Button(intent: FlipLunarDayIntent(delta: delta)) {
                content
            }
            .buttonStyle(.plain)
        } else {
            content.opacity(0.6)
        }
    }

    @ViewBuilder
    private func flipForwardPillButton(title: String, compact: Bool) -> some View {
        let content = HStack(spacing: 3) {
            Text(title)
            Image(systemName: "arrow.turn.right.up")
        }
        .font(.system(size: compact ? 10 : 10.5, weight: .black))
        .foregroundStyle(LunarWidgetPalette.brightGold)
        .padding(.horizontal, compact ? 9 : 11)
        .frame(height: compact ? 22 : 25)
        .background(
            Capsule()
                .fill(LunarWidgetPalette.lacquerRed)
                .overlay(Capsule().strokeBorder(LunarWidgetPalette.brightGold.opacity(0.7), lineWidth: 0.8))
        )

        if #available(iOS 17.0, *) {
            Button(intent: FlipLunarDayIntent(delta: 1)) {
                content
            }
            .buttonStyle(.plain)
        } else {
            content.opacity(0.75)
        }
    }

    @ViewBuilder
    private func resetPillButton(label text: String, compact: Bool) -> some View {
        let content = Text(text)
            .font(.system(size: compact ? 8.5 : 9.5, weight: .black, design: .rounded))
            .foregroundStyle(LunarWidgetPalette.lacquerRed)
            .padding(.horizontal, compact ? 6 : 8)
            .padding(.vertical, 2.5)
            .background(Capsule().fill(LunarWidgetPalette.brightGold))

        if #available(iOS 17.0, *) {
            Button(intent: ResetLunarTodayIntent()) {
                content
            }
            .buttonStyle(.plain)
        } else {
            content
        }
    }

    private func perforatedTearLine(count: Int) -> some View {
        HStack(spacing: 3) {
            ForEach(0..<count, id: \.self) { _ in
                Capsule()
                    .fill(LunarWidgetPalette.brightGold.opacity(0.55))
                    .frame(width: 4, height: 1.4)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 6)
        .padding(.bottom, 1)
    }
}

private struct WidgetCornerCurlShape: Shape {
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

// MARK: - Widget & Bundle Definition

struct LunarBlocWidget: Widget {
    let kind: String = LunarWidgetConstants.widgetKind

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: LunarBlocTimelineProvider()) { entry in
            LunarBlocWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Lịch Âm Việt Nam")
        .description("Tờ lịch bloc âm dương dân gian Việt Nam. Chạm nút Lật ngay trên màn hình chính để xem trước các ngày sắp tới.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
        .compatContentMarginsDisabled()
    }
}

@main
struct DanGianVietLunarWidgetBundle: WidgetBundle {
    var body: some Widget {
        LunarBlocWidget()
    }
}

// MARK: - iOS 16 / iOS 17 Compatibility Helpers

private extension WidgetConfiguration {
    func compatContentMarginsDisabled() -> some WidgetConfiguration {
        if #available(iOS 17.0, *) {
            return self.contentMarginsDisabled()
        } else {
            return self
        }
    }
}

private extension View {
    @ViewBuilder
    func compatWidgetBackground<Background: View>(@ViewBuilder _ background: () -> Background) -> some View {
        if #available(iOS 17.0, *) {
            self.containerBackground(for: .widget, content: background)
        } else {
            self.background(background())
        }
    }
}
