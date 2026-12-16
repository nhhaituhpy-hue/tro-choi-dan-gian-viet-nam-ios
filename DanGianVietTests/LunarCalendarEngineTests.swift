import XCTest
@testable import DanGianViet

/// Bộ kiểm thử đơn vị toàn diện cho Lịch Âm Việt Nam (thuật toán thiên văn Hồ Ngọc Đức — UTC+7),
/// Can Chi, Giờ Hoàng Đạo, Ngày Lễ Việt Nam, Lưới lịch tháng và Bộ nhớ lật tờ Widget Màn Hình Chính.
final class LunarCalendarEngineTests: XCTestCase {

    // MARK: - Tết Nguyên Đán chuẩn múi giờ Việt Nam (UTC+7)

    func testVietnamTetNguyenDanAcrossDecades() {
        let knownVietnamTet: [(lunarYear: Int, solarDay: Int, solarMonth: Int, solarYear: Int, canChi: String)] = [
            (1985, 21, 1, 1985, "Ất Sửu"),    // Khác Trung Quốc 1 tháng (VN 21/01 vs TQ 20/02)
            (2007, 17, 2, 2007, "Đinh Hợi"),  // Khác Trung Quốc 1 ngày (VN 17/02 vs TQ 18/02)
            (2020, 25, 1, 2020, "Canh Tý"),
            (2023, 22, 1, 2023, "Quý Mão"),
            (2024, 10, 2, 2024, "Giáp Thìn"),
            (2025, 29, 1, 2025, "Ất Tỵ"),
            (2026, 17, 2, 2026, "Bính Ngọ"),
            (2027, 6, 2, 2027, "Đinh Mùi"),
            (2028, 26, 1, 2028, "Mậu Thân"),
            (2030, 2, 2, 2030, "Canh Tuất")   // Khác Trung Quốc 1 ngày (VN 02/02 vs TQ 03/02)
        ]

        for item in knownVietnamTet {
            let lunar = VietnameseLunarCalendar.convertSolarToLunar(
                day: item.solarDay,
                month: item.solarMonth,
                year: item.solarYear
            )
            XCTAssertEqual(lunar.day, 1, "Tết \(item.lunarYear) phải là mùng 1 âm")
            XCTAssertEqual(lunar.month, 1, "Tết \(item.lunarYear) phải là tháng Giêng")
            XCTAssertEqual(lunar.year, item.lunarYear)
            XCTAssertFalse(lunar.isLeapMonth)
            XCTAssertEqual(VietnameseLunarCalendar.canChiYear(lunarYear: lunar.year), item.canChi)

            let roundTrip = VietnameseLunarCalendar.convertLunarToSolar(
                lunarDay: 1,
                lunarMonth: 1,
                lunarYear: item.lunarYear,
                isLeapMonth: false
            )
            XCTAssertEqual(roundTrip, SolarDate(day: item.solarDay, month: item.solarMonth, year: item.solarYear))
        }
    }

    func testVietnamVsChinaTimezoneBoundaryDifference() {
        // Năm 2007: Tết Việt Nam (UTC+7) là 17/02/2007, còn Trung Quốc (UTC+8) là 18/02/2007
        let vnTet2007 = VietnameseLunarCalendar.convertLunarToSolar(
            lunarDay: 1, lunarMonth: 1, lunarYear: 2007, isLeapMonth: false, timeZone: 7.0
        )
        let cnTet2007 = VietnameseLunarCalendar.convertLunarToSolar(
            lunarDay: 1, lunarMonth: 1, lunarYear: 2007, isLeapMonth: false, timeZone: 8.0
        )
        XCTAssertEqual(vnTet2007, SolarDate(day: 17, month: 2, year: 2007))
        XCTAssertEqual(cnTet2007, SolarDate(day: 18, month: 2, year: 2007))
    }

    // MARK: - Tháng Nhuận (Leap Months)

    func testLeapMonth2025And2023() {
        XCTAssertEqual(VietnameseLunarCalendar.leapMonth(inLunarYear: 2023), 2)
        XCTAssertEqual(VietnameseLunarCalendar.leapMonth(inLunarYear: 2024), nil)
        XCTAssertEqual(VietnameseLunarCalendar.leapMonth(inLunarYear: 2025), 6)
        XCTAssertEqual(VietnameseLunarCalendar.leapMonth(inLunarYear: 2026), nil)

        // 24/07/2025 = 30/06/2025 (tháng 6 thường), 25/07/2025 = 01/06/2025 (nhuận)
        let normalEnd = VietnameseLunarCalendar.convertSolarToLunar(day: 24, month: 7, year: 2025)
        XCTAssertEqual(normalEnd.day, 30)
        XCTAssertEqual(normalEnd.month, 6)
        XCTAssertFalse(normalEnd.isLeapMonth)
        XCTAssertEqual(normalEnd.monthLength, 30)

        let leapStart = VietnameseLunarCalendar.convertSolarToLunar(day: 25, month: 7, year: 2025)
        XCTAssertEqual(leapStart.day, 1)
        XCTAssertEqual(leapStart.month, 6)
        XCTAssertTrue(leapStart.isLeapMonth)

        // Hỏi tháng nhuận không tồn tại phải trả về nil
        XCTAssertNil(
            VietnameseLunarCalendar.convertLunarToSolar(
                lunarDay: 1, lunarMonth: 6, lunarYear: 2026, isLeapMonth: true
            )
        )
    }

    // MARK: - Đối xứng hai chiều Solar <-> Lunar suốt 20 năm (7,300+ ngày liên tiếp)

    func testTwentyYearDailyRoundTripInvariance() {
        let startJD = VietnameseLunarCalendar.jdFromDate(day: 1, month: 1, year: 2015)
        let endJD = VietnameseLunarCalendar.jdFromDate(day: 31, month: 12, year: 2035)

        for jd in startJD...endJD {
            let solar = VietnameseLunarCalendar.jdToDate(jd: jd)
            let lunar = VietnameseLunarCalendar.convertSolarToLunar(solar)
            XCTAssertTrue(lunar.day >= 1 && lunar.day <= lunar.monthLength)
            XCTAssertTrue(lunar.monthLength == 29 || lunar.monthLength == 30)

            let backSolar = VietnameseLunarCalendar.convertLunarToSolar(
                lunarDay: lunar.day,
                lunarMonth: lunar.month,
                lunarYear: lunar.year,
                isLeapMonth: lunar.isLeapMonth
            )
            XCTAssertEqual(backSolar, solar, "Lỗi đối xứng tại ngày \(solar.formattedDDMMYYYY)")
        }
    }

    // MARK: - Can Chi, Giờ Hoàng Đạo & Ngày Lễ Việt Nam

    func testCanChiAndAuspiciousHoursOnTet2024() {
        // 10/02/2024: Thứ Bảy, Mùng 1 Tết Giáp Thìn — Ngày Giáp Thìn, Tháng Bính Dần, Năm Giáp Thìn, Giờ Giáp Tý
        let tet2024 = SolarDate(day: 10, month: 2, year: 2024)
        let info = VietnameseLunarCalendar.dayInfo(for: tet2024)

        XCTAssertEqual(info.solar.weekdayName, "Thứ Bảy")
        XCTAssertEqual(info.yearCanChi, "Giáp Thìn")
        XCTAssertEqual(info.monthCanChi, "Bính Dần")
        XCTAssertEqual(info.dayCanChi, "Giáp Thìn")
        XCTAssertEqual(info.firstHourCanChi, "Giáp Tý")
        XCTAssertEqual(info.daysUntilTet, 0)
        XCTAssertTrue(info.holidays.contains(where: { $0.title.contains("Tết Nguyên Đán") && $0.isLunar }))

        // Luôn có đúng 6 Giờ Hoàng Đạo mỗi ngày với Chi phân biệt
        XCTAssertEqual(info.auspiciousHours.count, 6)
        XCTAssertEqual(Set(info.auspiciousHours.map(\.chiIndex)).count, 6)
    }

    func testVietnameseZodiacUsesCatForMao() {
        let info2023 = VietnameseLunarCalendar.dayInfo(for: SolarDate(day: 1, month: 5, year: 2023))
        XCTAssertEqual(info2023.yearCanChi, "Quý Mão")
        XCTAssertEqual(info2023.zodiacName, "Mèo")
    }

    func testMajorVietnameseHolidaysDetected() {
        // Giỗ Tổ Hùng Vương 10/3 âm lịch 2026
        if let gioTo2026 = VietnameseLunarCalendar.convertLunarToSolar(
            lunarDay: 10, lunarMonth: 3, lunarYear: 2026, isLeapMonth: false
        ) {
            let info = VietnameseLunarCalendar.dayInfo(for: gioTo2026)
            XCTAssertTrue(info.holidays.contains(where: { $0.title.contains("Giỗ Tổ Hùng Vương") }))
            XCTAssertTrue(info.isRedDay)
        } else {
            XCTFail("Không quy đổi được Giỗ Tổ Hùng Vương 2026")
        }

        // Quốc Khánh Việt Nam 02/09/2026
        let qk = VietnameseLunarCalendar.dayInfo(for: SolarDate(day: 2, month: 9, year: 2026))
        XCTAssertTrue(qk.holidays.contains(where: { $0.title.contains("Quốc Khánh") && !$0.isLunar }))
    }

    func testVintage1990September8PhotoExactMatch() {
        // Kiểm chứng khớp 100% từng ký tự với tờ lịch bloc giấy bãi bằng cổ điển ngày 08/09/1990 (Canh Ngọ)
        let photoDate = SolarDate(day: 8, month: 9, year: 1990)
        let info = VietnameseLunarCalendar.dayInfo(for: photoDate)

        XCTAssertEqual(info.solar.dayOfYear, 251)
        XCTAssertEqual(info.solar.vietnameseMonthWordsUppercase, "THÁNG CHÍN")
        XCTAssertEqual(info.solar.englishMonthUppercase, "SEPTEMBER")
        XCTAssertEqual(info.solar.weekdayName, "Thứ Bảy")
        XCTAssertEqual(info.solar.englishWeekdayUppercase, "SATURDAY")
        XCTAssertEqual(info.solar.hanziWeekdayChars, ["星", "期", "六"])

        XCTAssertEqual(info.lunar.day, 20)
        XCTAssertEqual(info.lunar.month, 7)
        XCTAssertEqual(info.lunar.year, 1990)
        XCTAssertTrue(info.lunar.isFullMonth)
        XCTAssertEqual(info.lunar.vintageMonthHeaderUppercase, "THÁNG BẢY (Đ)")
        XCTAssertEqual(info.monthCanChi, "Giáp Thân")
        XCTAssertEqual(info.dayCanChi, "Bính Tý")
        XCTAssertEqual(info.firstHourCanChi, "Mậu Tý")
        XCTAssertEqual(info.yearCanChi, "Canh Ngọ")
        XCTAssertEqual(info.solarTerm, "Bạch Lộ")

        // Chuỗi chữ Hán-Việt viết phải sang trái chuẩn lịch bloc Việt Nam 1990
        XCTAssertEqual(info.hanziYearMonthLineRTL, "大月七年午庚")
        XCTAssertEqual(info.hanziMonthCanChiLineRTL, "月申甲")
        XCTAssertEqual(info.hanziLunarDayRTL, "十二")
        XCTAssertEqual(info.hanziHourAndDayLineRTL, "時子戊  日子丙")
        XCTAssertTrue(info.hanziSolarTermsFooterRTL.contains("露白十二"))
    }

    // MARK: - Lưới Lịch Tháng

    func testMonthGridStartsMondayAndHasConsecutiveDays() {
        for month in 1...12 {
            let cells = VietnameseLunarCalendar.monthGrid(month: month, year: 2026)
            XCTAssertTrue(cells.count == 35 || cells.count == 42)
            XCTAssertEqual(cells.first?.solar.weekdayIndex, 1, "Hàng đầu phải bắt đầu từ Thứ Hai")
            XCTAssertEqual(cells.last?.solar.weekdayIndex, 0, "Hàng cuối phải kết thúc ở Chủ Nhật")

            for idx in 1..<cells.count {
                XCTAssertEqual(cells[idx].solar.julianDay, cells[idx - 1].solar.julianDay + 1)
            }
        }
    }

    // MARK: - Widget Flip Store & Deep Link

    func testWidgetFlipStoreStepClampAndMidnightReset() {
        let suiteName = "com.dangianviet.tests.lunarWidget.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Không tạo được UserDefaults tạm cho kiểm thử")
            return
        }
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let dayOne = SolarDate(day: 16, month: 12, year: 2026).toDate()
        let dayTwo = SolarDate(day: 17, month: 12, year: 2026).toDate()

        let initial = LunarWidgetFlipStore.currentState(now: dayOne, defaults: defaults)
        XCTAssertEqual(initial.dayOffset, 0)

        let plus1 = LunarWidgetFlipStore.step(by: 1, now: dayOne, defaults: defaults)
        XCTAssertEqual(plus1.dayOffset, 1)
        XCTAssertEqual(plus1.flipDirection, 1)

        let plus2 = LunarWidgetFlipStore.step(by: 1, now: dayOne, defaults: defaults)
        XCTAssertEqual(plus2.dayOffset, 2)

        // Kẹp trần +60 ngày
        let clampedMax = LunarWidgetFlipStore.step(by: 999, now: dayOne, defaults: defaults)
        XCTAssertEqual(clampedMax.dayOffset, LunarWidgetConstants.maxFlipOffset)

        // Qua ngày mới -> tự động reset về Hôm nay (offset = 0)
        let afterMidnight = LunarWidgetFlipStore.currentState(now: dayTwo, defaults: defaults)
        XCTAssertEqual(afterMidnight.dayOffset, 0)

        // Reset thủ công
        _ = LunarWidgetFlipStore.step(by: 5, now: dayTwo, defaults: defaults)
        let reset = LunarWidgetFlipStore.resetToToday(now: dayTwo, defaults: defaults)
        XCTAssertEqual(reset.dayOffset, 0)
        XCTAssertEqual(reset.flipDirection, -1)
    }

    func testWidgetDeepLinkRoundTrip() {
        guard let url0 = LunarWidgetConstants.deepLinkURL(dayOffset: 0),
              let url5 = LunarWidgetConstants.deepLinkURL(dayOffset: 5),
              let urlNeg = LunarWidgetConstants.deepLinkURL(dayOffset: -3) else {
            XCTFail("Không tạo được URL deep-link hợp lệ")
            return
        }
        XCTAssertEqual(LunarWidgetConstants.parseDayOffset(from: url0), 0)
        XCTAssertEqual(LunarWidgetConstants.parseDayOffset(from: url5), 5)
        XCTAssertEqual(LunarWidgetConstants.parseDayOffset(from: urlNeg), -3)
        if let unrelated = URL(string: "https://example.com/lunar") {
            XCTAssertNil(LunarWidgetConstants.parseDayOffset(from: unrelated))
        }
    }
}
