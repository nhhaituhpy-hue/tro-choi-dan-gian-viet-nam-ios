import Foundation

// MARK: - Core Data Models

/// Ngày Dương lịch chuẩn (không phụ thuộc TimeZone của hệ thống).
struct SolarDate: Equatable, Hashable, Codable, Sendable {
    let day: Int
    let month: Int
    let year: Int

    /// Khởi tạo từ `Date` theo múi giờ Việt Nam (UTC+7) hoặc lịch hệ thống.
    static func from(date: Date, calendar: Calendar = VietnameseLunarCalendar.vietnamGregorianCalendar) -> SolarDate {
        let comps = calendar.dateComponents([.year, .month, .day], from: date)
        return SolarDate(
            day: comps.day ?? 1,
            month: comps.month ?? 1,
            year: comps.year ?? 2026
        )
    }

    /// Chuyển sang `Date` (12:00 trưa theo múi giờ Việt Nam để tránh sai lệch DST/nửa đêm).
    func toDate(calendar: Calendar = VietnameseLunarCalendar.vietnamGregorianCalendar) -> Date {
        var comps = DateComponents()
        comps.year = year
        comps.month = month
        comps.day = day
        comps.hour = 12
        comps.minute = 0
        comps.second = 0
        return calendar.date(from: comps) ?? Date()
    }

    var julianDay: Int {
        VietnameseLunarCalendar.jdFromDate(day: day, month: month, year: year)
    }

    /// Cộng / trừ số ngày an toàn qua Julian Day Number.
    func addingDays(_ delta: Int) -> SolarDate {
        VietnameseLunarCalendar.jdToDate(jd: julianDay + delta)
    }

    /// 0 = Chủ Nhật, 1 = Thứ Hai, ..., 6 = Thứ Bảy.
    var weekdayIndex: Int {
        let rem = (julianDay + 1) % 7
        return rem >= 0 ? rem : rem + 7
    }

    var isSunday: Bool { weekdayIndex == 0 }
    var isSaturday: Bool { weekdayIndex == 6 }

    var weekdayName: String {
        switch weekdayIndex {
        case 0: return "Chủ Nhật"
        case 1: return "Thứ Hai"
        case 2: return "Thứ Ba"
        case 3: return "Thứ Tư"
        case 4: return "Thứ Năm"
        case 5: return "Thứ Sáu"
        default: return "Thứ Bảy"
        }
    }

    var shortWeekdayName: String {
        switch weekdayIndex {
        case 0: return "CN"
        case 1: return "T2"
        case 2: return "T3"
        case 3: return "T4"
        case 4: return "T5"
        case 5: return "T6"
        default: return "T7"
        }
    }

    var formattedDDMMYYYY: String {
        String(format: "%02d/%02d/%04d", day, month, year)
    }

    /// Số thứ tự ngày trong năm Dương lịch (1...366), VD: 08/09/1990 -> 251.
    var dayOfYear: Int {
        julianDay - VietnameseLunarCalendar.jdFromDate(day: 1, month: 1, year: year) + 1
    }

    /// Tên tháng Dương lịch viết chữ in hoa kiểu lịch bloc cổ điển (VD: "THÁNG CHÍN").
    var vietnameseMonthWordsUppercase: String {
        switch month {
        case 1: return "THÁNG MỘT"
        case 2: return "THÁNG HAI"
        case 3: return "THÁNG BA"
        case 4: return "THÁNG TƯ"
        case 5: return "THÁNG NĂM"
        case 6: return "THÁNG SÁU"
        case 7: return "THÁNG BẢY"
        case 8: return "THÁNG TÁM"
        case 9: return "THÁNG CHÍN"
        case 10: return "THÁNG MƯỜI"
        case 11: return "THÁNG MƯỜI MỘT"
        default: return "THÁNG MƯỜI HAI"
        }
    }

    var englishMonthUppercase: String {
        switch month {
        case 1: return "JANUARY"
        case 2: return "FEBRUARY"
        case 3: return "MARCH"
        case 4: return "APRIL"
        case 5: return "MAY"
        case 6: return "JUNE"
        case 7: return "JULY"
        case 8: return "AUGUST"
        case 9: return "SEPTEMBER"
        case 10: return "OCTOBER"
        case 11: return "NOVEMBER"
        default: return "DECEMBER"
        }
    }

    var englishWeekdayUppercase: String {
        switch weekdayIndex {
        case 0: return "SUNDAY"
        case 1: return "MONDAY"
        case 2: return "TUESDAY"
        case 3: return "WEDNESDAY"
        case 4: return "THURSDAY"
        case 5: return "FRIDAY"
        default: return "SATURDAY"
        }
    }

    /// Ba chữ Hán xếp dọc trên trục giữa tờ lịch bloc truyền thống (星期一 ... 星期日).
    var hanziWeekdayChars: [String] {
        let tail: String
        switch weekdayIndex {
        case 0: tail = "日"
        case 1: tail = "一"
        case 2: tail = "二"
        case 3: tail = "三"
        case 4: tail = "四"
        case 5: tail = "五"
        default: tail = "六"
        }
        return ["星", "期", tail]
    }
}

/// Ngày Âm lịch Việt Nam (tính theo múi giờ chuẩn Việt Nam UTC+7 — thuật toán thiên văn Hồ Ngọc Đức).
struct LunarDate: Equatable, Hashable, Codable, Sendable {
    let day: Int
    let month: Int
    let year: Int
    let isLeapMonth: Bool
    /// Số ngày trong tháng âm lịch này (29 = tháng thiếu, 30 = tháng đủ).
    let monthLength: Int
    let julianDay: Int

    var isMung1: Bool { day == 1 }
    var isRam: Bool { day == 15 }
    var isFullMonth: Bool { monthLength >= 30 }

    /// Tên tháng âm lịch dân gian Việt Nam (Tháng Giêng, Tháng Chạp, có hậu tố Nhuận nếu tháng nhuận).
    var vietnameseMonthName: String {
        let base: String
        switch month {
        case 1: base = "Tháng Giêng"
        case 12: base = "Tháng Chạp"
        default: base = "Tháng \(month)"
        }
        return isLeapMonth ? "\(base) (Nhuận)" : base
    }

    /// Hiển thị ngắn cho ô lịch tháng (VD: "1/11", "1/4N", "15").
    var compactGridLabel: String {
        if day == 1 {
            return isLeapMonth ? "1/\(month)N" : "1/\(month)"
        }
        return "\(day)"
    }

    /// Hiển thị ngày mùng / rằm tự nhiên kiểu Việt Nam (VD: "Mùng 1", "Rằm", "Ngày 23").
    var vietnameseDayTitle: String {
        if day == 15 { return "Rằm (15)" }
        if day >= 1 && day <= 10 { return "Mùng \(day)" }
        return "Ngày \(day)"
    }

    /// Chuỗi ngắn gọn "08/11 ÂL" hoặc "08/04N ÂL".
    var shortBadgeText: String {
        let leapSuffix = isLeapMonth ? "N" : ""
        return String(format: "%02d/%02d%@ ÂL", day, month, leapSuffix)
    }

    /// Tên tháng Âm lịch viết chữ in hoa kiểu lịch bloc truyền thống (VD: "THÁNG BẢY (Đ)").
    var vintageMonthHeaderUppercase: String {
        let base: String
        switch month {
        case 1: base = "THÁNG GIÊNG"
        case 2: base = "THÁNG HAI"
        case 3: base = "THÁNG BA"
        case 4: base = "THÁNG TƯ"
        case 5: base = "THÁNG NĂM"
        case 6: base = "THÁNG SÁU"
        case 7: base = "THÁNG BẢY"
        case 8: base = "THÁNG TÁM"
        case 9: base = "THÁNG CHÍN"
        case 10: base = "THÁNG MƯỜI"
        case 11: base = "THÁNG MƯỜI MỘT"
        default: base = "THÁNG CHẠP"
        }
        let lenTag = isFullMonth ? "Đ" : "T"
        return isLeapMonth ? "\(base) (\(lenTag)•N)" : "\(base) (\(lenTag))"
    }
}

/// Thông tin Giờ Hoàng Đạo trong ngày.
struct AuspiciousHour: Equatable, Hashable, Identifiable, Sendable {
    let chiIndex: Int
    let chiName: String
    let timeRange: String
    let canChiName: String

    var id: Int { chiIndex }
}

/// Sự kiện / Ngày lễ Việt Nam (Âm lịch hoặc Dương lịch).
struct VietnameseHoliday: Equatable, Hashable, Identifiable, Sendable {
    let title: String
    let isLunar: Bool
    let isMajor: Bool

    var id: String { "\(isLunar ? "L" : "S")-\(title)" }
}

/// Thông tin Ngày Hoàng Đạo / Hắc Đạo theo 12 Thần Sát (Thanh Long, Minh Đường, Kim Quỹ...).
struct DayAuspiciousStatus: Equatable, Hashable, Sendable {
    let isHoangDao: Bool
    let starName: String

    var label: String {
        isHoangDao ? "Ngày Hoàng Đạo" : "Ngày Hắc Đạo"
    }

    var fullDescription: String {
        "\(starName) (\(isHoangDao ? "Hoàng Đạo" : "Hắc Đạo"))"
    }
}

/// Tiết khí giao trong tháng âm lịch (dùng hiển thị chân tờ lịch bloc cổ điển).
struct LunarMonthSolarTermEntry: Equatable, Hashable, Sendable {
    let lunarDay: Int
    let vietnameseName: String
    let hanziName: String
}

/// Toàn bộ thông tin tờ Lịch Vạn Niên Việt Nam cho một ngày cụ thể.
struct VietnameseCalendarDayInfo: Equatable, Hashable, Sendable {
    let solar: SolarDate
    let lunar: LunarDate
    let yearCanChi: String
    let monthCanChi: String
    let dayCanChi: String
    let firstHourCanChi: String
    let dayChiIndex: Int
    let zodiacName: String
    let zodiacSymbol: String
    let solarTerm: String
    let isSolarTermStartDay: Bool
    let auspiciousStatus: DayAuspiciousStatus
    let auspiciousHours: [AuspiciousHour]
    let holidays: [VietnameseHoliday]
    let proverb: String
    let daysUntilTet: Int
    // Dữ liệu Hán-Việt truyền thống (viết phải sang trái chuẩn tờ lịch bloc Việt Nam cổ điển)
    let hanziYearMonthLineRTL: String
    let hanziMonthCanChiLineRTL: String
    let hanziLunarDayRTL: String
    let hanziHourAndDayLineRTL: String
    let hanziSolarTermsFooterRTL: String

    /// Ưu tiên hiển thị ngày lễ nổi bật nhất trong ngày (nếu có).
    var primaryHoliday: VietnameseHoliday? {
        holidays.first(where: { $0.isMajor }) ?? holidays.first
    }

    /// Có đánh dấu màu đỏ truyền thống trên tờ lịch (Chủ Nhật hoặc Ngày lễ lớn / Mùng 1 / Rằm).
    var isRedDay: Bool {
        solar.isSunday || holidays.contains(where: { $0.isMajor })
    }
}

// MARK: - Astronomical Vietnamese Lunar Calendar Engine (UTC+7)

/// Bộ tính Lịch Âm Dương Việt Nam 100% ngoại tuyến dựa trên thuật toán thiên văn Hồ Ngọc Đức (múi giờ chuẩn Việt Nam UTC+7).
/// Độ chính xác cao cho giai đoạn 1800 – 2200, phân biệt chuẩn múi giờ Việt Nam (UTC+7) với Trung Quốc (UTC+8).
enum VietnameseLunarCalendar {
    static let vietnamTimeZoneHours: Double = 7.0

    static var vietnamTimeZone: TimeZone {
        TimeZone(secondsFromGMT: 7 * 3600) ?? .current
    }

    static var vietnamGregorianCalendar: Calendar {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = vietnamTimeZone
        cal.firstWeekday = 2 // Thứ Hai đầu tuần chuẩn Việt Nam
        return cal
    }

    static let thienCan: [String] = [
        "Giáp", "Ất", "Bính", "Đinh", "Mậu",
        "Kỷ", "Canh", "Tân", "Nhâm", "Quý"
    ]

    static let diaChi: [String] = [
        "Tý", "Sửu", "Dần", "Mão", "Thìn", "Tỵ",
        "Ngọ", "Mùi", "Thân", "Dậu", "Tuất", "Hợi"
    ]

    /// 12 Con Giáp chuẩn Việt Nam (Mão = Mèo, Sửu = Trâu).
    static let conGiapVietNam: [String] = [
        "Chuột", "Trâu", "Hổ", "Mèo", "Rồng", "Rắn",
        "Ngựa", "Dê", "Khỉ", "Gà", "Chó", "Lợn"
    ]

    static let conGiapEmoji: [String] = [
        "🐭", "🐃", "🐯", "🐱", "🐉", "🐍",
        "🐴", "🐐", "🐒", "🐓", "🐕", "🐖"
    ]

    static let chiTimeRanges: [String] = [
        "23–1h", "1–3h", "3–5h", "5–7h", "7–9h", "9–11h",
        "11–13h", "13–15h", "15–17h", "17–19h", "19–21h", "21–23h"
    ]

    /// 24 Tiết khí theo kinh độ Mặt Trời (bắt đầu từ 0° = Xuân Phân, mỗi tiết khí 15°).
    static let twentyFourSolarTerms: [String] = [
        "Xuân Phân", "Thanh Minh", "Cốc Vũ", "Lập Hạ", "Tiểu Mãn", "Mang Chủng",
        "Hạ Chí", "Tiểu Thử", "Đại Thử", "Lập Thu", "Xử Thử", "Bạch Lộ",
        "Thu Phân", "Hàn Lộ", "Sương Giáng", "Lập Đông", "Tiểu Tuyết", "Đại Tuyết",
        "Đông Chí", "Tiểu Hàn", "Đại Hàn", "Lập Xuân", "Vũ Thủy", "Kinh Trập"
    ]

    static let thienCanHanzi: [String] = [
        "甲", "乙", "丙", "丁", "戊",
        "己", "庚", "辛", "壬", "癸"
    ]

    static let diaChiHanzi: [String] = [
        "子", "丑", "寅", "卯", "辰", "巳",
        "午", "未", "申", "酉", "戌", "亥"
    ]

    static let lunarMonthHanzi: [String] = [
        "正", "二", "三", "四", "五", "六",
        "七", "八", "九", "十", "冬", "臘"
    ]

    static let twentyFourSolarTermsHanzi: [String] = [
        "春分", "清明", "穀雨", "立夏", "小滿", "芒種",
        "夏至", "小暑", "大暑", "立秋", "處暑", "白露",
        "秋分", "寒露", "霜降", "立冬", "小雪", "大雪",
        "冬至", "小寒", "大寒", "立春", "雨水", "驚蟄"
    ]

    static func hanziLunarDayLTR(_ day: Int) -> String {
        let digits = ["", "一", "二", "三", "四", "五", "六", "七", "八", "九", "十"]
        switch day {
        case 1...10:
            return "初\(digits[day])"
        case 11...19:
            return "十\(digits[day - 10])"
        case 20:
            return "二十"
        case 21...29:
            return "廿\(digits[day - 20])"
        case 30:
            return "三十"
        default:
            return "\(day)"
        }
    }

    static func reversedHanzi(_ text: String) -> String {
        String(text.reversed())
    }

    /// Tìm các ngày giao Tiết Khí rơi vào cùng tháng Âm lịch (VD: tháng 7 năm Canh Ngọ có Mùng 4 Xử Thử & 20 Bạch Lộ).
    static func solarTermsInLunarMonth(for lunar: LunarDate, timeZone: Double = vietnamTimeZoneHours) -> [LunarMonthSolarTermEntry] {
        let monthStartJD = lunar.julianDay - (lunar.day - 1)
        var entries: [LunarMonthSolarTermEntry] = []
        var prevTerm = solarTermIndex(julianDay: monthStartJD - 1, timeZone: timeZone)

        for offset in 0..<lunar.monthLength {
            let jd = monthStartJD + offset
            let curTerm = solarTermIndex(julianDay: jd, timeZone: timeZone)
            if curTerm != prevTerm {
                entries.append(
                    LunarMonthSolarTermEntry(
                        lunarDay: offset + 1,
                        vietnameseName: twentyFourSolarTerms[curTerm],
                        hanziName: twentyFourSolarTermsHanzi[curTerm]
                    )
                )
            }
            prevTerm = curTerm
        }
        return entries
    }

    private static let twelveAuspiciousStars: [(name: String, isHoangDao: Bool)] = [
        ("Thanh Long", true),
        ("Minh Đường", true),
        ("Thiên Hình", false),
        ("Chu Tước", false),
        ("Kim Quỹ", true),
        ("Bảo Quang", true),
        ("Bạch Hổ", false),
        ("Ngọc Đường", true),
        ("Thiên Lao", false),
        ("Huyền Vũ", false),
        ("Tư Mệnh", true),
        ("Câu Trận", false)
    ]

    private static let hoangDaoHourIndicesByChiGroup: [[Int]] = [
        [0, 1, 3, 6, 8, 9],    // Tý, Ngọ
        [2, 3, 5, 8, 10, 11],  // Sửu, Mùi
        [0, 1, 4, 5, 7, 10],   // Dần, Thân
        [0, 2, 3, 6, 7, 9],    // Mão, Dậu
        [2, 4, 5, 8, 9, 11],   // Thìn, Tuất
        [1, 4, 6, 7, 10, 11]   // Tỵ, Hợi
    ]

    /// Kho tàng Ca Dao – Tục Ngữ dân gian Việt Nam hiển thị trên tờ Lịch Bloc mỗi ngày.
    static let folkProverbs: [String] = [
        "Uống nước nhớ nguồn, ăn quả nhớ kẻ trồng cây.",
        "Bầu ơi thương lấy bí cùng, tuy rằng khác giống nhưng chung một giàn.",
        "Lá lành đùm lá rách, lá rách ít đùm lá rách nhiều.",
        "Một cây làm chẳng nên non, ba cây chụm lại nên hòn núi cao.",
        "Công cha như núi Thái Sơn, nghĩa mẹ như nước trong nguồn chảy ra.",
        "Có công mài sắt, có ngày nên kim.",
        "Đi một ngày đàng, học một sàng khôn.",
        "Lời nói chẳng mất tiền mua, lựa lời mà nói cho vừa lòng nhau.",
        "Tốt gỗ hơn tốt nước sơn, xấu người đẹp nết còn hơn đẹp người.",
        "Thuận vợ thuận chồng tát biển Đông cũng cạn.",
        "Cây ngay không sợ chết đứng.",
        "Đói cho sạch, rách cho thơm.",
        "Kiến tha lâu cũng đầy tổ.",
        "Chớ thấy sóng cả mà ngã tay chèo.",
        "Thất bại là mẹ thành công.",
        "Học ăn, học nói, học gói, học mở.",
        "Tiên học lễ, hậu học văn.",
        "Gần mực thì đen, gần đèn thì rạng.",
        "Lửa thử vàng, gian nan thử sức.",
        "Ở hiền gặp lành, gieo nhân nào gặt quả nấy.",
        "Một điều nhịn, chín điều lành.",
        "Giấy rách phải giữ lấy lề.",
        "Anh em như thể tay chân, rách lành đùm bọc dở hay đỡ đần.",
        "Nhiễu điều phủ lấy giá gương, người trong một nước phải thương nhau cùng.",
        "Cần cù bù thông minh.",
        "Ăn trông nồi, ngồi trông hướng.",
        "Trăm hay không bằng tay quen.",
        "Đêm tháng năm chưa nằm đã sáng, ngày tháng mười chưa cười đã tối.",
        "Chuồn chuồn bay thấp thì mưa, bay cao thì nắng, bay vừa thì râm.",
        "Tháng Giêng là tháng ăn chơi, tháng Hai trồng đậu, tháng Ba trồng cà.",
        "Dù ai đi ngược về xuôi, nhớ ngày Giỗ Tổ mùng Mười tháng Ba.",
        "Cây có cội mới trổ cành xanh ngọn, nước có nguồn mới bể rộng sông sâu.",
        "Con người có tổ có tông, như cây có cội như sông có nguồn.",
        "Đất lành chim đậu, nước trong cá về.",
        "Hoa thơm nhờ nhụy, người quý nhờ đức.",
        "Tâm an vạn sự an, gia hòa vạn sự hưng.",
        "Kính lão đắc thọ, thương trẻ thêm vui.",
        "Một nụ cười bằng mười thang thuốc bổ.",
        "Chậm mà chắc còn hơn nhanh mà đoảng.",
        "Nước chảy đá mòn, chí bền ắt nên việc lớn.",
        "Rừng vàng biển bạc, quê hương muôn đời tươi đẹp.",
        "Mồng một tết cha, mồng hai tết mẹ, mồng ba tết thầy.",
        "Thương người như thể thương thân.",
        "Đoàn kết là sức mạnh, đồng lòng ắt vượt gian khó.",
        "Nhân vô thập toàn, học hỏi suốt đời mới thành tài.",
        "Giữ lòng ngay thẳng, đường xa ắt bình an.",
        "Biết đủ là giàu, biết dừng là khôn.",
        "Mưa dầm thấm lâu, việc nhỏ bền lòng hóa thành lớn."
    ]

    // MARK: - Julian Day Number

    static func jdFromDate(day: Int, month: Int, year: Int) -> Int {
        let a = (14 - month) / 12
        let y = year + 4800 - a
        let m = month + 12 * a - 3
        var jd = day + (153 * m + 2) / 5 + 365 * y + y / 4 - y / 100 + y / 400 - 32045
        if jd < 2299161 {
            jd = day + (153 * m + 2) / 5 + 365 * y + y / 4 - 32083
        }
        return jd
    }

    static func jdToDate(jd: Int) -> SolarDate {
        let a: Int
        let b: Int
        let c: Int
        if jd > 2299160 {
            a = jd + 32044
            b = (4 * a + 3) / 146097
            c = a - (b * 146097) / 4
        } else {
            b = 0
            c = jd + 32082
        }
        let d = (4 * c + 3) / 1461
        let e = c - (1461 * d) / 4
        let m = (5 * e + 2) / 153
        let day = e - (153 * m + 2) / 5 + 1
        let month = m + 3 - 12 * (m / 10)
        let year = b * 100 + d - 4800 + m / 10
        return SolarDate(day: day, month: month, year: year)
    }

    // MARK: - Astronomical New Moon & Sun Longitude (Jean Meeus / Hồ Ngọc Đức)

    private static func newMoonJulianDay(k: Int) -> Double {
        let dk = Double(k)
        let t = dk / 1236.85
        let t2 = t * t
        let t3 = t2 * t
        let dr = Double.pi / 180.0

        var jd1 = 2415020.75933 + 29.53058868 * dk + 0.0001178 * t2 - 0.000000155 * t3
        jd1 += 0.00033 * sin((166.56 + 132.87 * t - 0.009173 * t2) * dr)

        let m = 359.2242 + 29.10535608 * dk - 0.0000333 * t2 - 0.00000347 * t3
        let mpr = 306.0253 + 385.81691806 * dk + 0.0107306 * t2 + 0.00001236 * t3
        let f = 21.2964 + 390.67050646 * dk - 0.0016528 * t2 - 0.00000239 * t3

        var c1 = (0.1734 - 0.000393 * t) * sin(m * dr) + 0.0021 * sin(2.0 * dr * m)
        c1 -= 0.4068 * sin(mpr * dr)
        c1 += 0.0161 * sin(dr * 2.0 * mpr)
        c1 -= 0.0004 * sin(dr * 3.0 * mpr)
        c1 += 0.0104 * sin(dr * 2.0 * f)
        c1 -= 0.0051 * sin(dr * (m + mpr))
        c1 -= 0.0074 * sin(dr * (m - mpr))
        c1 += 0.0004 * sin(dr * (2.0 * f + m))
        c1 -= 0.0004 * sin(dr * (2.0 * f - m))
        c1 -= 0.0006 * sin(dr * (2.0 * f + mpr))
        c1 += 0.0010 * sin(dr * (2.0 * f - mpr))
        c1 += 0.0005 * sin(dr * (2.0 * mpr + m))

        let deltaT: Double
        if t < -11.0 {
            deltaT = 0.001 + 0.000839 * t + 0.0002261 * t2 - 0.00000845 * t3 - 0.000000081 * t * t3
        } else {
            deltaT = -0.000278 + 0.000265 * t + 0.000262 * t2
        }

        return jd1 + c1 - deltaT
    }

    static func getNewMoonDay(k: Int, timeZone: Double = vietnamTimeZoneHours) -> Int {
        Int(floor(newMoonJulianDay(k: k) + 0.5 + timeZone / 24.0))
    }

    private static func sunLongitudeRadians(jdn: Double) -> Double {
        let t = (jdn - 2451545.0) / 36525.0
        let t2 = t * t
        let dr = Double.pi / 180.0
        let m = 357.52910 + 35999.05030 * t - 0.0001559 * t2 - 0.00000048 * t * t2
        let l0 = 280.46645 + 36000.76983 * t + 0.0003032 * t2
        var dl = (1.914600 - 0.004817 * t - 0.000014 * t2) * sin(dr * m)
        dl += (0.019993 - 0.000101 * t) * sin(dr * 2.0 * m) + 0.000290 * sin(dr * 3.0 * m)
        var l = (l0 + dl) * dr
        l -= Double.pi * 2.0 * floor(l / (Double.pi * 2.0))
        return l
    }

    /// Kinh độ Mặt Trời chia 12 cung Trung Khí (0..11) tại 0h00 giờ địa phương của `dayNumber`.
    static func getSunLongitudeSector(dayNumber: Int, timeZone: Double = vietnamTimeZoneHours) -> Int {
        let radians = sunLongitudeRadians(jdn: Double(dayNumber) - 0.5 - timeZone / 24.0)
        return Int(floor(radians / Double.pi * 6.0))
    }

    /// Chỉ số 24 Tiết Khí (0..23) cho một ngày theo múi giờ Việt Nam (đo cuối ngày 23:59 để nhận đúng ngày giao tiết).
    static func solarTermIndex(julianDay: Int, timeZone: Double = vietnamTimeZoneHours) -> Int {
        let radians = sunLongitudeRadians(jdn: Double(julianDay) + 0.5 - timeZone / 24.0)
        let idx = Int(floor(radians / Double.pi * 12.0)) % 24
        return idx >= 0 ? idx : idx + 24
    }

    static func getLunarMonth11(year: Int, timeZone: Double = vietnamTimeZoneHours) -> Int {
        let off = jdFromDate(day: 31, month: 12, year: year) - 2415021
        let k = Int(floor(Double(off) / 29.530588853))
        var nm = getNewMoonDay(k: k, timeZone: timeZone)
        let sunLong = getSunLongitudeSector(dayNumber: nm, timeZone: timeZone)
        if sunLong >= 9 {
            nm = getNewMoonDay(k: k - 1, timeZone: timeZone)
        }
        return nm
    }

    static func getLeapMonthOffset(a11: Int, timeZone: Double = vietnamTimeZoneHours) -> Int {
        let k = Int(floor((Double(a11) - 2415021.076998695) / 29.530588853 + 0.5))
        var last = 0
        var i = 1
        var arc = getSunLongitudeSector(dayNumber: getNewMoonDay(k: k + i, timeZone: timeZone), timeZone: timeZone)
        repeat {
            last = arc
            i += 1
            arc = getSunLongitudeSector(dayNumber: getNewMoonDay(k: k + i, timeZone: timeZone), timeZone: timeZone)
        } while arc != last && i < 14
        return i - 1
    }

    // MARK: - Solar <-> Lunar Conversion

    /// Chuyển ngày Dương lịch sang ngày Âm lịch Việt Nam (mặc định UTC+7).
    static func convertSolarToLunar(
        day: Int,
        month: Int,
        year: Int,
        timeZone: Double = vietnamTimeZoneHours
    ) -> LunarDate {
        let dayNumber = jdFromDate(day: day, month: month, year: year)
        return convertJulianDayToLunar(julianDay: dayNumber, solarYearHint: year, timeZone: timeZone)
    }

    static func convertSolarToLunar(_ solar: SolarDate, timeZone: Double = vietnamTimeZoneHours) -> LunarDate {
        convertSolarToLunar(day: solar.day, month: solar.month, year: solar.year, timeZone: timeZone)
    }

    private static func convertJulianDayToLunar(
        julianDay dayNumber: Int,
        solarYearHint yy: Int,
        timeZone: Double
    ) -> LunarDate {
        let k = Int(floor((Double(dayNumber) - 2415021.076998695) / 29.530588853))
        var monthIndex = k + 1
        var monthStart = getNewMoonDay(k: monthIndex, timeZone: timeZone)
        if monthStart > dayNumber {
            monthIndex = k
            monthStart = getNewMoonDay(k: monthIndex, timeZone: timeZone)
        }
        let nextMonthStart = getNewMoonDay(k: monthIndex + 1, timeZone: timeZone)
        let monthLength = max(29, min(30, nextMonthStart - monthStart))

        var a11 = getLunarMonth11(year: yy, timeZone: timeZone)
        var b11 = a11
        let lunarYear: Int
        if a11 >= monthStart {
            lunarYear = yy
            a11 = getLunarMonth11(year: yy - 1, timeZone: timeZone)
        } else {
            lunarYear = yy + 1
            b11 = getLunarMonth11(year: yy + 1, timeZone: timeZone)
        }

        let lunarDay = dayNumber - monthStart + 1
        let diff = Int(floor(Double(monthStart - a11) / 29.0))
        var isLeap = false
        var lunarMonth = diff + 11

        if b11 - a11 > 365 {
            let leapMonthDiff = getLeapMonthOffset(a11: a11, timeZone: timeZone)
            if diff >= leapMonthDiff {
                lunarMonth = diff + 10
                if diff == leapMonthDiff {
                    isLeap = true
                }
            }
        }

        if lunarMonth > 12 {
            lunarMonth -= 12
        }
        var adjustedYear = lunarYear
        if lunarMonth >= 11 && diff < 4 {
            adjustedYear -= 1
        }

        return LunarDate(
            day: lunarDay,
            month: lunarMonth,
            year: adjustedYear,
            isLeapMonth: isLeap,
            monthLength: monthLength,
            julianDay: dayNumber
        )
    }

    /// Chuyển ngày Âm lịch Việt Nam sang Dương lịch (trả về `nil` nếu ngày/tháng nhuận không tồn tại trong năm đó).
    static func convertLunarToSolar(
        lunarDay: Int,
        lunarMonth: Int,
        lunarYear: Int,
        isLeapMonth: Bool,
        timeZone: Double = vietnamTimeZoneHours
    ) -> SolarDate? {
        guard lunarMonth >= 1 && lunarMonth <= 12, lunarDay >= 1 && lunarDay <= 30 else { return nil }

        let a11: Int
        let b11: Int
        if lunarMonth < 11 {
            a11 = getLunarMonth11(year: lunarYear - 1, timeZone: timeZone)
            b11 = getLunarMonth11(year: lunarYear, timeZone: timeZone)
        } else {
            a11 = getLunarMonth11(year: lunarYear, timeZone: timeZone)
            b11 = getLunarMonth11(year: lunarYear + 1, timeZone: timeZone)
        }

        var off = lunarMonth - 11
        if off < 0 {
            off += 12
        }

        if b11 - a11 > 365 {
            let leapOff = getLeapMonthOffset(a11: a11, timeZone: timeZone)
            var leapMonth = leapOff - 2
            if leapMonth <= 0 {
                leapMonth += 12
            }
            if isLeapMonth && lunarMonth != leapMonth {
                return nil
            } else if isLeapMonth || off >= leapOff {
                off += 1
            }
        } else if isLeapMonth {
            return nil
        }

        let k = Int(floor(0.5 + (Double(a11) - 2415021.076998695) / 29.530588853))
        let monthStart = getNewMoonDay(k: k + off, timeZone: timeZone)
        let nextMonthStart = getNewMoonDay(k: k + off + 1, timeZone: timeZone)
        let length = nextMonthStart - monthStart
        guard lunarDay <= length else { return nil }

        return jdToDate(jd: monthStart + lunarDay - 1)
    }

    /// Trả về tháng nhuận (1..12) của một năm Âm lịch nếu năm đó có tháng nhuận, ngược lại `nil`.
    static func leapMonth(inLunarYear lunarYear: Int, timeZone: Double = vietnamTimeZoneHours) -> Int? {
        let a11 = getLunarMonth11(year: lunarYear - 1, timeZone: timeZone)
        let b11 = getLunarMonth11(year: lunarYear, timeZone: timeZone)
        guard b11 - a11 > 365 else { return nil }
        let leapOff = getLeapMonthOffset(a11: a11, timeZone: timeZone)
        var month = leapOff - 2
        if month <= 0 { month += 12 }
        return month
    }

    // MARK: - Can Chi, Hoàng Đạo, Tiết Khí, Ngày Lễ

    private static func positiveMod(_ value: Int, _ modulus: Int) -> Int {
        let rem = value % modulus
        return rem >= 0 ? rem : rem + modulus
    }

    static func canChiYear(lunarYear: Int) -> String {
        let can = thienCan[positiveMod(lunarYear + 6, 10)]
        let chi = diaChi[positiveMod(lunarYear + 8, 12)]
        return "\(can) \(chi)"
    }

    static func zodiacIndex(lunarYear: Int) -> Int {
        positiveMod(lunarYear + 8, 12)
    }

    static func canChiMonth(lunarYear: Int, lunarMonth: Int) -> String {
        let can = thienCan[positiveMod(lunarYear * 12 + lunarMonth + 3, 10)]
        let chi = diaChi[positiveMod(lunarMonth + 1, 12)]
        return "\(can) \(chi)"
    }

    static func dayCanIndex(julianDay: Int) -> Int {
        positiveMod(julianDay + 9, 10)
    }

    static func dayChiIndex(julianDay: Int) -> Int {
        positiveMod(julianDay + 1, 12)
    }

    static func canChiDay(julianDay: Int) -> String {
        "\(thienCan[dayCanIndex(julianDay: julianDay)]) \(diaChi[dayChiIndex(julianDay: julianDay)])"
    }

    static func firstHourCanIndex(julianDay: Int) -> Int {
        positiveMod((dayCanIndex(julianDay: julianDay) % 5) * 2, 10)
    }

    static func canChiFirstHour(julianDay: Int) -> String {
        "\(thienCan[firstHourCanIndex(julianDay: julianDay)]) Tý"
    }

    static func auspiciousStatus(lunarMonth: Int, julianDay: Int) -> DayAuspiciousStatus {
        let startChi = positiveMod((lunarMonth - 1) * 2, 12)
        let dChi = dayChiIndex(julianDay: julianDay)
        let offset = positiveMod(dChi - startChi, 12)
        let star = twelveAuspiciousStars[offset]
        return DayAuspiciousStatus(isHoangDao: star.isHoangDao, starName: star.name)
    }

    static func auspiciousHours(julianDay: Int) -> [AuspiciousHour] {
        let dChi = dayChiIndex(julianDay: julianDay)
        let groupIndex = dChi % 6
        let startHourCan = firstHourCanIndex(julianDay: julianDay)
        let goodChis = hoangDaoHourIndicesByChiGroup[groupIndex]

        return goodChis.map { chiIdx in
            let canIdx = positiveMod(startHourCan + chiIdx, 10)
            let chiName = diaChi[chiIdx]
            return AuspiciousHour(
                chiIndex: chiIdx,
                chiName: chiName,
                timeRange: chiTimeRanges[chiIdx],
                canChiName: "\(thienCan[canIdx]) \(chiName)"
            )
        }
    }

    static func holidays(for solar: SolarDate, lunar: LunarDate) -> [VietnameseHoliday] {
        var result: [VietnameseHoliday] = []

        // 1. Ngày lễ Âm lịch Việt Nam (chỉ tính tháng chính, không lặp ở tháng nhuận)
        if !lunar.isLeapMonth {
            switch (lunar.month, lunar.day) {
            case (1, 1):
                result.append(VietnameseHoliday(title: "Mùng 1 Tết Nguyên Đán", isLunar: true, isMajor: true))
            case (1, 2):
                result.append(VietnameseHoliday(title: "Mùng 2 Tết Nguyên Đán", isLunar: true, isMajor: true))
            case (1, 3):
                result.append(VietnameseHoliday(title: "Mùng 3 Tết Nguyên Đán", isLunar: true, isMajor: true))
            case (1, 15):
                result.append(VietnameseHoliday(title: "Tết Nguyên Tiêu (Rằm Tháng Giêng)", isLunar: true, isMajor: true))
            case (3, 3):
                result.append(VietnameseHoliday(title: "Tết Hàn Thực", isLunar: true, isMajor: false))
            case (3, 10):
                result.append(VietnameseHoliday(title: "Giỗ Tổ Hùng Vương", isLunar: true, isMajor: true))
            case (4, 15):
                result.append(VietnameseHoliday(title: "Lễ Phật Đản", isLunar: true, isMajor: true))
            case (5, 5):
                result.append(VietnameseHoliday(title: "Tết Đoan Ngọ", isLunar: true, isMajor: false))
            case (7, 15):
                result.append(VietnameseHoliday(title: "Lễ Vu Lan (Rằm Tháng Bảy)", isLunar: true, isMajor: true))
            case (8, 15):
                result.append(VietnameseHoliday(title: "Tết Trung Thu", isLunar: true, isMajor: true))
            case (9, 9):
                result.append(VietnameseHoliday(title: "Tết Trùng Cửu", isLunar: true, isMajor: false))
            case (10, 10):
                result.append(VietnameseHoliday(title: "Tết Cơm Mới (Trùng Thập)", isLunar: true, isMajor: false))
            case (10, 15):
                result.append(VietnameseHoliday(title: "Tết Hạ Nguyên", isLunar: true, isMajor: false))
            case (12, 23):
                result.append(VietnameseHoliday(title: "Tiễn Ông Công Ông Táo", isLunar: true, isMajor: false))
            default:
                break
            }

            if lunar.month == 12 && lunar.day == lunar.monthLength {
                result.append(VietnameseHoliday(title: "Đêm Giao Thừa (Tất Niên)", isLunar: true, isMajor: true))
            }
        }

        // 2. Ngày lễ Dương lịch Việt Nam
        switch (solar.month, solar.day) {
        case (1, 1):
            result.append(VietnameseHoliday(title: "Tết Dương Lịch", isLunar: false, isMajor: true))
        case (2, 3):
            result.append(VietnameseHoliday(title: "Thành Lập Đảng CSVN", isLunar: false, isMajor: false))
        case (2, 14):
            result.append(VietnameseHoliday(title: "Lễ Tình Nhân", isLunar: false, isMajor: false))
        case (2, 27):
            result.append(VietnameseHoliday(title: "Ngày Thầy Thuốc Việt Nam", isLunar: false, isMajor: false))
        case (3, 8):
            result.append(VietnameseHoliday(title: "Quốc Tế Phụ Nữ", isLunar: false, isMajor: false))
        case (3, 26):
            result.append(VietnameseHoliday(title: "Ngày Thành Lập Đoàn TNCS", isLunar: false, isMajor: false))
        case (4, 30):
            result.append(VietnameseHoliday(title: "Giải Phóng Miền Nam", isLunar: false, isMajor: true))
        case (5, 1):
            result.append(VietnameseHoliday(title: "Quốc Tế Lao Động", isLunar: false, isMajor: true))
        case (5, 19):
            result.append(VietnameseHoliday(title: "Ngày Sinh Chủ Tịch Hồ Chí Minh", isLunar: false, isMajor: false))
        case (6, 1):
            result.append(VietnameseHoliday(title: "Quốc Tế Thiếu Nhi", isLunar: false, isMajor: false))
        case (6, 28):
            result.append(VietnameseHoliday(title: "Ngày Gia Đình Việt Nam", isLunar: false, isMajor: false))
        case (7, 27):
            result.append(VietnameseHoliday(title: "Ngày Thương Binh Liệt Sĩ", isLunar: false, isMajor: false))
        case (8, 19):
            result.append(VietnameseHoliday(title: "Cách Mạng Tháng Tám", isLunar: false, isMajor: false))
        case (9, 2):
            result.append(VietnameseHoliday(title: "Quốc Khánh Việt Nam", isLunar: false, isMajor: true))
        case (10, 10):
            result.append(VietnameseHoliday(title: "Giải Phóng Thủ Đô", isLunar: false, isMajor: false))
        case (10, 20):
            result.append(VietnameseHoliday(title: "Ngày Phụ Nữ Việt Nam", isLunar: false, isMajor: false))
        case (11, 20):
            result.append(VietnameseHoliday(title: "Ngày Nhà Giáo Việt Nam", isLunar: false, isMajor: false))
        case (12, 22):
            result.append(VietnameseHoliday(title: "Ngày Thành Lập QĐND Việt Nam", isLunar: false, isMajor: false))
        case (12, 24):
            result.append(VietnameseHoliday(title: "Đêm Giáng Sinh", isLunar: false, isMajor: false))
        case (12, 25):
            result.append(VietnameseHoliday(title: "Lễ Giáng Sinh", isLunar: false, isMajor: false))
        default:
            break
        }

        return result
    }

    /// Số ngày còn lại tới Mùng 1 Tết Nguyên Đán tiếp theo (0 nếu chính là Mùng 1 Tết).
    static func daysUntilNextTet(from solar: SolarDate, lunar: LunarDate) -> Int {
        if lunar.month == 1 && lunar.day == 1 && !lunar.isLeapMonth {
            return 0
        }
        let nextLunarYear = lunar.year + 1
        guard let nextTetSolar = convertLunarToSolar(
            lunarDay: 1,
            lunarMonth: 1,
            lunarYear: nextLunarYear,
            isLeapMonth: false
        ) else {
            return 0
        }
        return max(0, nextTetSolar.julianDay - solar.julianDay)
    }

    // MARK: - Complete Day Info & Month Grid

    static func dayInfo(for solar: SolarDate) -> VietnameseCalendarDayInfo {
        let lunar = convertSolarToLunar(solar)
        let jd = solar.julianDay
        let zIdx = zodiacIndex(lunarYear: lunar.year)
        let termIdx = solarTermIndex(julianDay: jd)
        let prevTermIdx = solarTermIndex(julianDay: jd - 1)
        let proverbIdx = positiveMod(jd, folkProverbs.count)

        let yCanIdx = positiveMod(lunar.year + 6, 10)
        let yChiIdx = positiveMod(lunar.year + 8, 12)
        let mCanIdx = positiveMod(lunar.year * 12 + lunar.month + 3, 10)
        let mChiIdx = positiveMod(lunar.month + 1, 12)
        let dCanIdx = dayCanIndex(julianDay: jd)
        let dChiIdx = dayChiIndex(julianDay: jd)
        let hCanIdx = firstHourCanIndex(julianDay: jd)

        let monthChar = lunarMonthHanzi[positiveMod(lunar.month - 1, 12)]
        let sizeChar = lunar.isFullMonth ? "大" : "小"
        let leapChar = lunar.isLeapMonth ? "閏" : ""
        let ltrYearMonth = "\(thienCanHanzi[yCanIdx])\(diaChiHanzi[yChiIdx])年\(leapChar)\(monthChar)月\(sizeChar)"
        let ltrMonthCanChi = "\(thienCanHanzi[mCanIdx])\(diaChiHanzi[mChiIdx])月"
        let ltrDayCanChi = "\(thienCanHanzi[dCanIdx])\(diaChiHanzi[dChiIdx])日"
        let ltrHourCanChi = "\(thienCanHanzi[hCanIdx])子時"
        let ltrLunarDay = hanziLunarDayLTR(lunar.day)

        let monthTerms = solarTermsInLunarMonth(for: lunar)
        let hanziTermsFooterRTL: String
        if monthTerms.isEmpty {
            hanziTermsFooterRTL = reversedHanzi(twentyFourSolarTermsHanzi[termIdx])
        } else {
            // Sắp xếp từ phải sang trái: tiết khí sớm hơn nằm bên phải, tiết khí sau nằm bên trái (y như "露白十二  暑處四初")
            hanziTermsFooterRTL = monthTerms
                .reversed()
                .map { reversedHanzi("\(hanziLunarDayLTR($0.lunarDay))\($0.hanziName)") }
                .joined(separator: "  ")
        }

        return VietnameseCalendarDayInfo(
            solar: solar,
            lunar: lunar,
            yearCanChi: canChiYear(lunarYear: lunar.year),
            monthCanChi: canChiMonth(lunarYear: lunar.year, lunarMonth: lunar.month),
            dayCanChi: canChiDay(julianDay: jd),
            firstHourCanChi: canChiFirstHour(julianDay: jd),
            dayChiIndex: dChiIdx,
            zodiacName: conGiapVietNam[zIdx],
            zodiacSymbol: conGiapEmoji[zIdx],
            solarTerm: twentyFourSolarTerms[termIdx],
            isSolarTermStartDay: termIdx != prevTermIdx,
            auspiciousStatus: auspiciousStatus(lunarMonth: lunar.month, julianDay: jd),
            auspiciousHours: auspiciousHours(julianDay: jd),
            holidays: holidays(for: solar, lunar: lunar),
            proverb: folkProverbs[proverbIdx],
            daysUntilTet: daysUntilNextTet(from: solar, lunar: lunar),
            hanziYearMonthLineRTL: reversedHanzi(ltrYearMonth),
            hanziMonthCanChiLineRTL: reversedHanzi(ltrMonthCanChi),
            hanziLunarDayRTL: reversedHanzi(ltrLunarDay),
            hanziHourAndDayLineRTL: "\(reversedHanzi(ltrHourCanChi))  \(reversedHanzi(ltrDayCanChi))",
            hanziSolarTermsFooterRTL: hanziTermsFooterRTL
        )
    }

    static func dayInfo(for date: Date) -> VietnameseCalendarDayInfo {
        dayInfo(for: SolarDate.from(date: date))
    }

    /// Số ngày của một tháng Dương lịch (28..31).
    static func daysInSolarMonth(month: Int, year: Int) -> Int {
        let nextMonth = month == 12 ? 1 : month + 1
        let nextYear = month == 12 ? year + 1 : year
        return jdFromDate(day: 1, month: nextMonth, year: nextYear) - jdFromDate(day: 1, month: month, year: year)
    }

    /// Lưới ngày cho 1 tháng Dương lịch (bắt đầu từ Thứ Hai, độ dài luôn là bội số của 7 — 35 hoặc 42 ô).
    struct MonthGridCell: Identifiable, Hashable, Sendable {
        let solar: SolarDate
        let lunar: LunarDate
        let isCurrentMonth: Bool
        let isHoangDao: Bool
        let hasMajorHoliday: Bool

        var id: Int { solar.julianDay }
    }

    static func monthGrid(month: Int, year: Int) -> [MonthGridCell] {
        let firstOfMonth = SolarDate(day: 1, month: month, year: year)
        // Monday = 0, Tuesday = 1, ..., Sunday = 6
        let leadingOffset = (firstOfMonth.weekdayIndex + 6) % 7
        let totalDaysInMonth = daysInSolarMonth(month: month, year: year)
        let rawCount = leadingOffset + totalDaysInMonth
        let totalCells = rawCount <= 35 ? 35 : 42

        let startJD = firstOfMonth.julianDay - leadingOffset
        var cells: [MonthGridCell] = []
        cells.reserveCapacity(totalCells)

        for offset in 0..<totalCells {
            let solar = jdToDate(jd: startJD + offset)
            let lunar = convertSolarToLunar(solar)
            let isCur = (solar.month == month && solar.year == year)
            let status = auspiciousStatus(lunarMonth: lunar.month, julianDay: solar.julianDay)
            let dayHolidays = holidays(for: solar, lunar: lunar)
            cells.append(
                MonthGridCell(
                    solar: solar,
                    lunar: lunar,
                    isCurrentMonth: isCur,
                    isHoangDao: status.isHoangDao,
                    hasMajorHoliday: dayHolidays.contains(where: { $0.isMajor })
                )
            )
        }
        return cells
    }
}
