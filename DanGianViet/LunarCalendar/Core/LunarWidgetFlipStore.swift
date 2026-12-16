import Foundation

/// Hằng số dùng chung giữa Ứng dụng Chính và Tiện ích Màn hình chính (WidgetKit Extension).
enum LunarWidgetConstants {
    static let widgetKind = "DanGianVietLunarBlocWidget"
    static let deepLinkScheme = "dangianviet"
    static let deepLinkLunarHost = "lunar"
    static let minFlipOffset = -30
    static let maxFlipOffset = 60

    static func deepLinkURL(dayOffset: Int) -> URL? {
        var components = URLComponents()
        components.scheme = deepLinkScheme
        components.host = deepLinkLunarHost
        if dayOffset != 0 {
            components.queryItems = [URLQueryItem(name: "offset", value: "\(dayOffset)")]
        }
        return components.url
    }

    static func parseDayOffset(from url: URL) -> Int? {
        guard url.scheme?.lowercased() == deepLinkScheme,
              url.host?.lowercased() == deepLinkLunarHost else {
            return nil
        }
        guard let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
              let rawOffset = components.queryItems?.first(where: { $0.name == "offset" })?.value,
              let parsed = Int(rawOffset) else {
            return 0
        }
        return max(minFlipOffset, min(maxFlipOffset, parsed))
    }
}

/// Trạng thái lật tờ lịch trên Widget Màn Hình Chính.
/// Tự động đặt lại về Hôm nay khi qua 00:00 ngày mới (dựa vào `anchorJulianDay`) để tờ lịch không bao giờ bị kẹt ngày cũ.
struct LunarWidgetFlipState: Equatable, Sendable {
    let dayOffset: Int
    /// `+1`: lật tờ tới ngày sắp tới (xé tờ lên trên), `-1`: lật lùi lại ngày trước, `0`: về hôm nay.
    let flipDirection: Int
    let flipCounter: Int
    let anchorJulianDay: Int
}

/// Lưu trạng thái lật lịch an toàn cục bộ trong tiến trình Widget (không cần App Group entitlement để chạy tốt cả App Store lẫn Sideload).
enum LunarWidgetFlipStore {
    private static let offsetKey = "dangianviet.lunarWidget.dayOffset"
    private static let directionKey = "dangianviet.lunarWidget.flipDirection"
    private static let counterKey = "dangianviet.lunarWidget.flipCounter"
    private static let anchorJDKey = "dangianviet.lunarWidget.anchorJD"

    static func currentState(now: Date = Date(), defaults: UserDefaults = .standard) -> LunarWidgetFlipState {
        let todayJD = SolarDate.from(date: now).julianDay
        let savedAnchor = defaults.integer(forKey: anchorJDKey)

        // Nếu chưa có trạng thái hoặc đã bước sang ngày mới ngoài đời thực -> tự reset về Hôm nay (offset = 0)
        if savedAnchor != todayJD {
            return LunarWidgetFlipState(
                dayOffset: 0,
                flipDirection: 0,
                flipCounter: defaults.integer(forKey: counterKey),
                anchorJulianDay: todayJD
            )
        }

        let offset = max(
            LunarWidgetConstants.minFlipOffset,
            min(LunarWidgetConstants.maxFlipOffset, defaults.integer(forKey: offsetKey))
        )
        let direction = defaults.integer(forKey: directionKey)
        let counter = defaults.integer(forKey: counterKey)
        return LunarWidgetFlipState(
            dayOffset: offset,
            flipDirection: direction,
            flipCounter: counter,
            anchorJulianDay: todayJD
        )
    }

    @discardableResult
    static func step(by delta: Int, now: Date = Date(), defaults: UserDefaults = .standard) -> LunarWidgetFlipState {
        let current = currentState(now: now, defaults: defaults)
        let nextOffset = max(
            LunarWidgetConstants.minFlipOffset,
            min(LunarWidgetConstants.maxFlipOffset, current.dayOffset + delta)
        )
        let direction = delta == 0 ? 0 : (delta > 0 ? 1 : -1)
        let nextCounter = current.flipCounter &+ 1

        defaults.set(nextOffset, forKey: offsetKey)
        defaults.set(direction, forKey: directionKey)
        defaults.set(nextCounter, forKey: counterKey)
        defaults.set(current.anchorJulianDay, forKey: anchorJDKey)

        return LunarWidgetFlipState(
            dayOffset: nextOffset,
            flipDirection: direction,
            flipCounter: nextCounter,
            anchorJulianDay: current.anchorJulianDay
        )
    }

    @discardableResult
    static func resetToToday(now: Date = Date(), defaults: UserDefaults = .standard) -> LunarWidgetFlipState {
        let current = currentState(now: now, defaults: defaults)
        let direction = current.dayOffset > 0 ? -1 : (current.dayOffset < 0 ? 1 : 0)
        let nextCounter = current.flipCounter &+ 1

        defaults.set(0, forKey: offsetKey)
        defaults.set(direction, forKey: directionKey)
        defaults.set(nextCounter, forKey: counterKey)
        defaults.set(current.anchorJulianDay, forKey: anchorJDKey)

        return LunarWidgetFlipState(
            dayOffset: 0,
            flipDirection: direction,
            flipCounter: nextCounter,
            anchorJulianDay: current.anchorJulianDay
        )
    }
}
