import Combine
import SwiftUI

/// Điều phối toàn bộ trạng thái, hoạt ảnh xáo bát, đậy/mở nắp (kể cả kéo nắp nặn bát),
/// âm thanh sáo diều / tiếng lồng tiếng / trẻ con hò reo và lịch sử mở bát.
@MainActor
final class BauCuaViewModel: ObservableObject {
    @Published private(set) var phase: BowlPhase = .openInitial
    @Published private(set) var currentRoll: RollResult
    @Published private(set) var history: [RollResult] = []
    @Published private(set) var roundNumber: Int = 0
    @Published private(set) var hasShakenSinceClose: Bool = false

    /// Cờ kích hoạt hiệu ứng pháo hoa / hoa mai / lời hò reo trẻ con khi ra 2 hoặc 3 mặt giống nhau.
    @Published private(set) var celebrationToken: UUID? = nil
    @Published private(set) var activeCelebrationTier: OutcomeTier? = nil

    /// Độ rung động học khi đang xáo bát (được cập nhật theo nhịp xáo để bát & đĩa nảy tự nhiên).
    @Published var shakeOffset: CGSize = .zero
    @Published var shakeAngleDegrees: Double = 0
    @Published var shakeScale: CGFloat = 1.0

    /// Độ kéo tay khi người chơi "nặn bát" (kéo nắp bát lên/sang bên để mở).
    @Published var lidDragOffset: CGSize = .zero

    private let settings: BCSettingsStore
    private var pendingRoll: RollResult?
    private var shakeTask: Task<Void, Never>?
    private var revealTask: Task<Void, Never>?
    private var celebrationClearTask: Task<Void, Never>?

    init(settings: BCSettingsStore) {
        self.settings = settings
        self.currentRoll = RollResult(
            roundNumber: 0,
            faces: BauCuaEngine.initialShowcaseFaces,
            placements: RollResult.defaultPlacements
        )
    }

    deinit {
        shakeTask?.cancel()
        revealTask?.cancel()
        celebrationClearTask?.cancel()
    }

    // MARK: - Computed UI Helpers

    var statusBannerText: String {
        switch phase {
        case .openInitial:
            return "Bát đang mở • Chạm Đậy Nắp trên bát để bắt đầu"
        case .closed:
            return settings.shakeDeviceEnabled
                ? "Đã đậy nắp • Chạm Xóc Bát hoặc lắc nhẹ máy!"
                : "Đã đậy nắp • Chạm Xóc Bát để lắc xúc xắc"
        case .shaking:
            return "Đang xóc bát rộn ràng trên chiếu cói..."
        case .shaken:
            return "Đã xóc xong • Chạm Mở Nắp hoặc kéo bát để nặn!"
        case .revealed:
            switch currentRoll.tier {
            case .tripleMatch(let m):
                return "TAM BẢO! Ra cả 3 \(m.folkPhrase) • Hoan hô!"
            case .doubleMatch(let m):
                return "SONG HỶ! Hai mặt \(m.displayName) giống nhau • Hoan hô!"
            case .normal:
                return "Kết quả: \(currentRoll.summaryLine)"
            }
        }
    }

    var primaryGuidedAction: GuidedAction {
        switch phase {
        case .openInitial, .revealed:
            return .close
        case .closed:
            return .shake
        case .shaking:
            return .none
        case .shaken:
            return .open
        }
    }

    enum GuidedAction {
        case close
        case shake
        case open
        case none
    }

    /// Hiện hiệu ứng bảng nổi chúc mừng ở lượt mở vừa rồi.
    var isShowingCelebration: Bool {
        phase == .revealed && celebrationToken != nil && (activeCelebrationTier?.isCelebratory ?? false)
    }

    // MARK: - Core Actions: Đậy Nắp → Xáo Ngẫu Nhiên → Mở Nắp

    /// Bước 1: Đậy nắp bát sứ lên đĩa.
    func closeLid() {
        guard phase.canCloseLid else { return }

        cancelCelebration()
        revealTask?.cancel()
        lidDragOffset = .zero
        hasShakenSinceClose = false
        pendingRoll = nil

        withAnimation(.spring(response: 0.44, dampingFraction: 0.78)) {
            phase = .closed
        }

        BCHapticManager.shared.lidClose()
        BCSoundManager.shared.stopVoices()
        BCSoundManager.shared.play(.lidClose, volume: 0.90)
    }

    /// Bước 2: Xáo bát ngẫu nhiên (hỗ trợ cả nhấn nút lẫn lắc máy, có thể xáo lại nhiều lần trước khi mở!).
    func shakeBowl() {
        guard phase.canShake else { return }

        cancelCelebration()
        lidDragOffset = .zero
        shakeTask?.cancel()

        withAnimation(.easeInOut(duration: 0.14)) {
            phase = .shaking
        }

        // Tạo ngay kết quả ngẫu nhiên công bằng trong lúc bát đang úp kín
        let nextRound = roundNumber + 1
        pendingRoll = BauCuaEngine.roll(roundNumber: nextRound)

        BCSoundManager.shared.stopVoices()
        BCSoundManager.shared.play(.bowlShake, volume: 0.95)

        // Chuỗi nhịp rung hoạt ảnh bát sứ + xúc xắc gỗ chân thực (~1.18s)
        shakeTask = Task { [weak self] in
            guard let self else { return }
            let keyframes: [(dx: CGFloat, dy: CGFloat, deg: Double, scale: CGFloat, beat: CGFloat, ms: UInt64)] = [
                (-16, -10, -8.5, 1.03, 0.72, 95),
                (18, -14, 9.5, 1.05, 0.85, 95),
                (-19, -8, -10.0, 1.04, 0.80, 95),
                (17, -15, 8.8, 1.05, 0.88, 100),
                (-15, -12, -8.2, 1.03, 0.78, 100),
                (16, -9, 7.5, 1.04, 0.82, 100),
                (-13, -11, -6.5, 1.02, 0.70, 100),
                (12, -7, 5.5, 1.02, 0.65, 100),
                (-7, -4, -3.0, 1.01, 0.50, 95),
                (5, -2, 2.0, 1.00, 0.40, 95)
            ]

            for frame in keyframes {
                if Task.isCancelled { return }
                withAnimation(.easeInOut(duration: 0.088)) {
                    self.shakeOffset = CGSize(width: frame.dx, height: frame.dy)
                    self.shakeAngleDegrees = frame.deg
                    self.shakeScale = frame.scale
                }
                BCHapticManager.shared.shakeBeat(intensity: frame.beat)
                try? await Task.sleep(nanoseconds: frame.ms * 1_000_000)
            }

            if Task.isCancelled { return }
            withAnimation(.spring(response: 0.30, dampingFraction: 0.72)) {
                self.shakeOffset = .zero
                self.shakeAngleDegrees = 0
                self.shakeScale = 1.0
                self.hasShakenSinceClose = true
                self.phase = .shaken
            }
            BCHapticManager.shared.lidClose()
        }
    }

    /// Bước 3: Mở nắp bát và công bố 3 linh vật + hiệu ứng hò reo nếu xuất hiện 2 mặt hoặc 3 mặt giống nhau!
    func openLid() {
        guard phase.canOpenLid else { return }

        revealTask?.cancel()
        BCSoundManager.shared.stopVoices()
        BCSoundManager.shared.play(.lidOpen, volume: 0.90)
        BCHapticManager.shared.lidOpen()

        let rolledNow: RollResult
        let isFreshRoll: Bool
        if let pending = pendingRoll {
            rolledNow = pending
            pendingRoll = nil
            isFreshRoll = true
        } else {
            // Người chơi đậy nắp rồi mở ngay mà chưa bấm xáo -> giữ nguyên 3 mặt đang nằm trên đĩa
            rolledNow = currentRoll
            isFreshRoll = false
        }

        // Cập nhật 3 mặt nằm sẵn trên đĩa ngay trước khi nắp trượt mở
        currentRoll = rolledNow
        if isFreshRoll {
            roundNumber = rolledNow.roundNumber
            history.insert(rolledNow, at: 0)
            if history.count > 24 {
                history.removeLast(history.count - 24)
            }
        }

        withAnimation(.spring(response: 0.52, dampingFraction: 0.78)) {
            lidDragOffset = .zero
            phase = .revealed
        }

        // Sau khi nắp mở hé rõ mặt (~0.38s), chỉ phát tiếng hò reo & lồng tiếng khi ra 2 mặt hoặc 3 mặt giống nhau!
        revealTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 380_000_000)
            guard let self, !Task.isCancelled, self.phase == .revealed else { return }

            BCHapticManager.shared.celebrate(tier: rolledNow.tier)

            switch rolledNow.tier {
            case .tripleMatch:
                BCSoundManager.shared.play(.cheerTriple, volume: 0.62)
                BCSoundManager.shared.playVoice(.tripleCheer, delay: 0.14, volume: 1.0)
                self.triggerCelebration(tier: rolledNow.tier, duration: 4.0)

            case .doubleMatch:
                BCSoundManager.shared.play(.cheerDouble, volume: 0.56)
                BCSoundManager.shared.playVoice(.doubleCheer, delay: 0.14, volume: 1.0)
                self.triggerCelebration(tier: rolledNow.tier, duration: 3.3)

            case .normal:
                BCSoundManager.shared.play(.resultNormal, volume: 0.78)
            }
        }
    }

    /// Xử lý lắc vật lý iPhone/iPad từ hệ thống: tự động xáo nếu nắp đang đậy.
    func handleDeviceShake() {
        guard settings.shakeDeviceEnabled else { return }
        if phase.canShake {
            shakeBowl()
        }
    }

    /// Xóa lịch sử lượt mở & đưa sân đình về trạng thái ban đầu.
    func resetSession() {
        shakeTask?.cancel()
        revealTask?.cancel()
        cancelCelebration()
        BCSoundManager.shared.stopVoices()

        pendingRoll = nil
        hasShakenSinceClose = false
        roundNumber = 0
        history.removeAll()
        shakeOffset = .zero
        shakeAngleDegrees = 0
        shakeScale = 1.0
        lidDragOffset = .zero

        withAnimation(.spring(response: 0.42, dampingFraction: 0.8)) {
            currentRoll = RollResult(
                roundNumber: 0,
                faces: BauCuaEngine.initialShowcaseFaces,
                placements: RollResult.defaultPlacements
            )
            phase = .openInitial
        }
    }

    // MARK: - Celebration Banner Lifecycle

    private func triggerCelebration(tier: OutcomeTier, duration: TimeInterval) {
        celebrationClearTask?.cancel()
        let token = UUID()
        withAnimation(.spring(response: 0.42, dampingFraction: 0.72)) {
            activeCelebrationTier = tier
            celebrationToken = token
        }

        celebrationClearTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: UInt64(duration * 1_000_000_000))
            guard let self, !Task.isCancelled, self.celebrationToken == token else { return }
            withAnimation(.easeOut(duration: 0.35)) {
                self.celebrationToken = nil
                self.activeCelebrationTier = nil
            }
        }
    }

    private func cancelCelebration() {
        celebrationClearTask?.cancel()
        celebrationClearTask = nil
        celebrationToken = nil
        activeCelebrationTier = nil
    }
}
