import AppIntents
import Foundation
import WidgetKit

/// Tương tác lật tờ Lịch Âm Việt Nam trực tiếp trên màn hình chính (iOS 17+).
@available(iOS 17.0, *)
struct FlipLunarDayIntent: AppIntent {
    static var title: LocalizedStringResource = "Lật tờ lịch âm"
    static var description = IntentDescription("Lật tờ lịch âm Việt Nam tiến tới các ngày sắp tới hoặc lùi lại ngày trước ngay trên màn hình chính.")

    @Parameter(title: "Số ngày lật")
    var delta: Int

    init() {
        self.delta = 1
    }

    init(delta: Int) {
        self.delta = delta
    }

    func perform() async throws -> some IntentResult {
        LunarWidgetFlipStore.step(by: delta)
        WidgetCenter.shared.reloadTimelines(ofKind: LunarWidgetConstants.widgetKind)
        return .result()
    }
}

/// Đưa tờ Lịch Âm trên màn hình chính quay về ngày Hôm nay (iOS 17+).
@available(iOS 17.0, *)
struct ResetLunarTodayIntent: AppIntent {
    static var title: LocalizedStringResource = "Về ngày hôm nay"
    static var description = IntentDescription("Đưa tờ lịch âm Việt Nam trên màn hình chính về đúng ngày hôm nay.")

    init() {}

    func perform() async throws -> some IntentResult {
        LunarWidgetFlipStore.resetToToday()
        WidgetCenter.shared.reloadTimelines(ofKind: LunarWidgetConstants.widgetKind)
        return .result()
    }
}
