import Foundation
#if os(iOS)
import UIKit
#endif

/// Phản hồi rung (Haptics) chân thực cho chọn bài, đánh bài, bỏ lượt, chặt heo và kết ván.
@MainActor
final class TLHapticManager {
    static let shared = TLHapticManager()

    var isEnabled: Bool = true

    #if os(iOS)
    private let lightImpact = UIImpactFeedbackGenerator(style: .light)
    private let mediumImpact = UIImpactFeedbackGenerator(style: .medium)
    private let heavyImpact = UIImpactFeedbackGenerator(style: .heavy)
    private let selectionFeedback = UISelectionFeedbackGenerator()
    private let notificationFeedback = UINotificationFeedbackGenerator()
    #endif

    private init() {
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

    func cardSelect() {
        guard isEnabled else { return }
        #if os(iOS)
        lightImpact.impactOccurred(intensity: 0.55)
        #endif
    }

    func cardPlay() {
        guard isEnabled else { return }
        #if os(iOS)
        mediumImpact.impactOccurred(intensity: 0.80)
        #endif
    }

    func chopHeo() {
        guard isEnabled else { return }
        #if os(iOS)
        notificationFeedback.notificationOccurred(.success)
        heavyImpact.impactOccurred(intensity: 1.0)
        #endif
    }

    func invalidMove() {
        guard isEnabled else { return }
        #if os(iOS)
        notificationFeedback.notificationOccurred(.warning)
        #endif
    }

    func roundFinished(won: Bool) {
        guard isEnabled else { return }
        #if os(iOS)
        notificationFeedback.notificationOccurred(won ? .success : .error)
        #endif
    }
}
