import Foundation
#if os(iOS)
import UIKit
#endif

/// Phản hồi rung (Haptics) chân thực cho từng thao tác đậy nắp sứ, xáo bát, mở nắp và hò reo.
@MainActor
final class BCHapticManager {
    static let shared = BCHapticManager()

    var isEnabled: Bool = true

    #if os(iOS)
    private let lightImpact = UIImpactFeedbackGenerator(style: .light)
    private let mediumImpact = UIImpactFeedbackGenerator(style: .medium)
    private let heavyImpact = UIImpactFeedbackGenerator(style: .heavy)
    private let selectionFeedback = UISelectionFeedbackGenerator()
    private let notificationFeedback = UINotificationFeedbackGenerator()
    #endif

    private init() {
        prepare()
    }

    func prepare() {
        #if os(iOS)
        lightImpact.prepare()
        mediumImpact.prepare()
        heavyImpact.prepare()
        selectionFeedback.prepare()
        #endif
    }

    func tap() {
        guard isEnabled else { return }
        #if os(iOS)
        selectionFeedback.selectionChanged()
        #endif
    }

    func lidClose() {
        guard isEnabled else { return }
        #if os(iOS)
        mediumImpact.impactOccurred(intensity: 0.82)
        #endif
    }

    func shakeBeat(intensity: CGFloat = 0.72) {
        guard isEnabled else { return }
        #if os(iOS)
        lightImpact.impactOccurred(intensity: intensity)
        #endif
    }

    func lidOpen() {
        guard isEnabled else { return }
        #if os(iOS)
        mediumImpact.impactOccurred(intensity: 0.65)
        #endif
    }

    func celebrate(tier: OutcomeTier) {
        guard isEnabled else { return }
        #if os(iOS)
        switch tier {
        case .normal:
            lightImpact.impactOccurred(intensity: 0.45)
        case .doubleMatch:
            notificationFeedback.notificationOccurred(.success)
            mediumImpact.impactOccurred(intensity: 0.9)
        case .tripleMatch:
            notificationFeedback.notificationOccurred(.success)
            heavyImpact.impactOccurred(intensity: 1.0)
        }
        #endif
    }
}
