import Combine
import Foundation
import SwiftUI

/// Hiệu ứng vỡ niêu & mảnh sành rơi xuống sân gạch nảy loảng xoảng + chữ combo x2, x3, x4 kiểu Audition!
struct DNBurstEffect: Identifiable, Equatable {
    let id = UUID()
    let x: Double
    let potKind: DNPotKind
    let isBullseye: Bool
    let streak: Int
    let pointsEarned: Int
    let healedLife: Bool
    let bonusSecondsAdded: Double
    let gift: DNGift?
    let headline: String
    let subtitle: String
}

/// Hiệu ứng vệt gió vung gậy tre.
struct DNSwingArcEffect: Identifiable, Equatable {
    let id = UUID()
    let x: Double
}

/// Hiệu ứng vung gậy hụt niêu đất.
struct DNMissEffect: Identifiable, Equatable {
    let id = UUID()
    let x: Double
}

/// Hiệu ứng phần thưởng tuổi thơ bật mở rực rỡ (có huy hiệu "QUÀ MỚI!").
struct DNGiftRevealEffect: Identifiable, Equatable {
    let id = UUID()
    let gift: DNGift
    let pointsEarned: Int
    let isNewGift: Bool
}

/// Bộ điều phối chuyển động VSync 60/120fps, đồng hồ đếm ngược 60s, cơ chế 3 Mạng (+ hồi mạng chuỗi 10),
/// và hiệu ứng vung gậy chạm niêu "BỐP!", vỡ vụn rơi xuống mặt sân nảy "loảng xoảng"!
@MainActor
final class DNViewModel: ObservableObject {
    @Published private(set) var state: DNMatchState
    @Published private(set) var swingStartDate: Date? = nil
    @Published private(set) var activeSwingArc: DNSwingArcEffect? = nil
    @Published private(set) var activeBursts: [DNBurstEffect] = []
    @Published private(set) var activeMiss: DNMissEffect? = nil
    @Published private(set) var activeGiftReveal: DNGiftRevealEffect? = nil
    @Published private(set) var stageShakeOffset: CGSize = .zero
    @Published private(set) var ropeJoltDegrees: Double = 0.0
    @Published private(set) var healBannerActive: Bool = false
    @Published private(set) var bonusTimeBannerText: String? = nil

    @Published private(set) var feedbackHeadline: String
    @Published private(set) var feedbackSubtitle: String
    @Published var showFinishOverlay: Bool = false
    @Published private(set) var isNewBestRecord: Bool = false

    let settings: DNSettingsStore

    var isSwinging: Bool { swingStartDate != nil }

    private var matchStartDate: Date = Date()
    private var finishedElapsedTime: Double? = nil
    private var accumulatedGlideDistance: Double = 0.17
    private var glideAnchorDate: Date = Date()
    private var glideSpeedAtAnchor: Double = 0.38
    private var isGlidePaused: Bool = false

    private var swingTask: Task<Void, Never>?
    private var shakeTask: Task<Void, Never>?
    private var giftRevealTask: Task<Void, Never>?
    private var countdownTask: Task<Void, Never>?
    private var roundTimerStartDate: Date = Date()
    private var roundTotalDurationSeconds: Double = DNPlayRule.timedDurationSeconds

    init(mode: DNGameMode, settings: DNSettingsStore) {
        self.settings = settings
        self.state = DNEngine.newMatch(mode: mode)
        if mode.playRule == .lives {
            self.feedbackHeadline = "Chế độ 3 Mạng — Chạm màn hình để Đập Niêu!"
            self.feedbackSubtitle = "Trúng liên tiếp 10 niêu tự hồi +1 ❤️ • Hụt mất 1 ❤️!"
        } else {
            self.feedbackHeadline = "Chế độ 1 Phút — Đập thật nhanh thật nhiều niêu!"
            self.feedbackSubtitle = "Hụt thoải mái • Đập trúng liên tiếp 10 niêu cộng dồn +10 giây!"
        }
        resetMotionClocks()
        if mode.playRule == .timed60s {
            startCountdownTimer()
        }
    }

    deinit {
        swingTask?.cancel()
        shakeTask?.cancel()
        giftRevealTask?.cancel()
        countdownTask?.cancel()
    }

    // MARK: - Analytical 60/120fps VSync Motion Evaluators

    private var currentGlideSpeed: Double {
        let baseSpeed = state.mode.difficulty.baseStrikerSpeed
        let streakBoost: Double = state.mode.difficulty == .hard
            ? min(0.24, Double(state.activePlayer.currentStreak) * 0.05)
            : 0.0
        return baseSpeed + streakBoost
    }

    func elapsedTime(at date: Date) -> Double {
        if let frozen = finishedElapsedTime {
            return frozen
        }
        return max(0.0, date.timeIntervalSince(matchStartDate))
    }

    func strikerX(at date: Date) -> Double {
        let span = DNEngine.strikerMaxX - DNEngine.strikerMinX
        let cycle = span * 2.0
        let totalDist: Double
        if isGlidePaused || state.isFinished || state.awaitingSecondPlayerStart {
            totalDist = accumulatedGlideDistance
        } else {
            let dt = max(0.0, date.timeIntervalSince(glideAnchorDate))
            totalDist = accumulatedGlideDistance + glideSpeedAtAnchor * dt
        }
        let mod = totalDist.truncatingRemainder(dividingBy: cycle)
        let positiveMod = mod >= 0 ? mod : (mod + cycle)
        if positiveMod <= span {
            return DNEngine.strikerMinX + positiveMod
        } else {
            return DNEngine.strikerMaxX - (positiveMod - span)
        }
    }

    func stickPose(at date: Date) -> DNStickSwingMotion.Pose {
        guard let start = swingStartDate else {
            return DNStickSwingMotion.evaluate(elapsed: nil)
        }
        let t = max(0.0, date.timeIntervalSince(start))
        return DNStickSwingMotion.evaluate(elapsed: t)
    }

    private func pauseGlide(at date: Date) {
        guard !isGlidePaused else { return }
        let dt = max(0.0, date.timeIntervalSince(glideAnchorDate))
        accumulatedGlideDistance += glideSpeedAtAnchor * dt
        isGlidePaused = true
    }

    private func resumeGlide(at date: Date) {
        glideSpeedAtAnchor = currentGlideSpeed
        glideAnchorDate = date
        isGlidePaused = false
    }

    private func resetMotionClocks() {
        let now = Date()
        matchStartDate = now
        finishedElapsedTime = nil
        accumulatedGlideDistance = 0.17
        glideAnchorDate = now
        glideSpeedAtAnchor = currentGlideSpeed
        isGlidePaused = false
    }

    func cleanupOnExit() {
        swingTask?.cancel()
        swingTask = nil
        shakeTask?.cancel()
        shakeTask = nil
        giftRevealTask?.cancel()
        giftRevealTask = nil
        countdownTask?.cancel()
        countdownTask = nil
        DNSoundManager.shared.stopVoices()
    }

    // MARK: - 60-Second Countdown Timer

    private func startCountdownTimer() {
        countdownTask?.cancel()
        roundTimerStartDate = Date()
        roundTotalDurationSeconds = DNPlayRule.timedDurationSeconds
        state.timeRemainingSeconds = DNPlayRule.timedDurationSeconds

        countdownTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 100_000_000) // 10 Hz countdown UI update
                guard let self, !Task.isCancelled else { break }
                guard !self.state.isFinished, !self.state.awaitingSecondPlayerStart else { break }

                let elapsed = Date().timeIntervalSince(self.roundTimerStartDate)
                let remain = max(0.0, self.roundTotalDurationSeconds - elapsed)
                self.state.timeRemainingSeconds = remain

                if remain <= 0.0 {
                    self.handleTimedRoundExpired()
                    break
                }
            }
        }
    }

    private func handleTimedRoundExpired() {
        countdownTask?.cancel()
        pauseGlide(at: Date())
        finishedElapsedTime = elapsedTime(at: Date())
        DNEngine.completeTimedRound(state: &state)

        if state.awaitingSecondPlayerStart {
            DNSoundManager.shared.play(.giftUnlock, volume: 0.88)
            DNHapticManager.shared.victory()
            feedbackHeadline = "Hết 1 phút lượt của \(state.players[0].name): \(state.players[0].score) điểm!"
            feedbackSubtitle = "Bấm Sẵn Sàng để bắt đầu 60 giây của \(state.players[1].name)!"
        } else if state.isFinished {
            finishMatch()
        }
    }

    /// Bắt đầu lượt 60 giây của Người 2 (trong chế độ 2 Người + 1 Phút).
    func startSecondPlayerTimedRound() {
        guard state.awaitingSecondPlayerStart else { return }
        DNSoundManager.shared.play(.uiTap, volume: 0.65)
        DNHapticManager.shared.tap()

        DNEngine.startSecondPlayerTimedRound(state: &state)
        swingStartDate = nil
        activeSwingArc = nil
        activeBursts = []
        activeMiss = nil
        activeGiftReveal = nil
        resetMotionClocks()
        feedbackHeadline = "Lượt 1 Phút của \(state.activePlayer.name) — Đập thật nhanh!"
        feedbackSubtitle = "Mọi niêu đất đều ẩn bất ngờ bên trong • Hụt thoải mái!"
        startCountdownTimer()
    }

    // MARK: - Smooth Continuous Swing ("Vù" -> "BỐP!" -> "Loảng Xoảng!")

    func triggerSwing() {
        guard !state.isFinished, !state.awaitingSecondPlayerStart, !isSwinging else { return }

        let tapNow = Date()
        pauseGlide(at: tapNow)
        let frozenX = strikerX(at: tapNow)
        let priorGifts = Set(state.activePlayer.collectedGifts)

        swingStartDate = tapNow
        DNSoundManager.shared.play(.whoosh, volume: 0.72)

        swingTask?.cancel()
        swingTask = Task { [weak self] in
            guard let self else { return }

            try? await Task.sleep(nanoseconds: UInt64(DNStickSwingMotion.windupDuration * 1_000_000_000))
            guard !Task.isCancelled else { return }
            self.activeSwingArc = DNSwingArcEffect(x: frozenX)

            let remainToImpact = max(0.01, DNStickSwingMotion.impactTimestamp - DNStickSwingMotion.windupDuration)
            try? await Task.sleep(nanoseconds: UInt64(remainToImpact * 1_000_000_000))
            guard !Task.isCancelled else { return }

            let impactTime = self.elapsedTime(at: Date())
            guard let outcome = DNEngine.performSwing(strikerX: frozenX, at: impactTime, state: &self.state) else {
                self.swingStartDate = nil
                if !self.state.isFinished && !self.state.awaitingSecondPlayerStart {
                    self.resumeGlide(at: Date())
                }
                return
            }

            self.feedbackHeadline = outcome.headline
            self.feedbackSubtitle = outcome.subtitle

            if outcome.healedLife {
                self.triggerHealBanner()
            }
            if outcome.bonusSecondsAdded > 0 {
                // Cộng dồn +10 giây vào tổng thời lượng lượt 1 phút!
                self.roundTotalDurationSeconds += outcome.bonusSecondsAdded
                let elapsedNow = Date().timeIntervalSince(self.roundTimerStartDate)
                self.state.timeRemainingSeconds = max(0.0, self.roundTotalDurationSeconds - elapsedNow)
                self.triggerBonusTimeBanner(streak: outcome.newStreak, seconds: Int(outcome.bonusSecondsAdded))
            }

            switch outcome.resultKind {
            case .bullseye(let kind), .hit(let kind):
                let isBullseye: Bool
                if case .bullseye = outcome.resultKind { isBullseye = true } else { isBullseye = false }
                let isNewGift = outcome.unlockedGift.map { !priorGifts.contains($0) } ?? false

                // 1) Gậy chạm niêu -> kêu "BỐP!" giòn đanh!
                DNSoundManager.shared.play(.bopHit, volume: 0.96)
                if kind == .gold {
                    DNHapticManager.shared.goldSmash()
                    self.triggerStageShake(intensity: 10.5)
                    self.triggerRopeJolt(amplitude: 12.0)
                } else {
                    DNHapticManager.shared.potSmash()
                    self.triggerStageShake(intensity: isBullseye ? 8.0 : 5.5)
                    self.triggerRopeJolt(amplitude: 8.0)
                }

                // 2) 18 mảnh vỡ rơi tận mặt sân gạch nảy 2 nhịp + combo x2, x3, x4... ngay chỗ niêu vỡ!
                let burst = DNBurstEffect(
                    x: outcome.hitPotX ?? frozenX,
                    potKind: kind,
                    isBullseye: isBullseye,
                    streak: outcome.newStreak,
                    pointsEarned: outcome.pointsEarned,
                    healedLife: outcome.healedLife,
                    bonusSecondsAdded: outcome.bonusSecondsAdded,
                    gift: outcome.unlockedGift,
                    headline: outcome.headline,
                    subtitle: outcome.subtitle
                )
                self.spawnBurst(burst)

                // 3) Sau +260ms -> tiếng mảnh gốm nảy "LOẢNG XOẢNG!" trên mặt sân!
                // Chỉ lồng tiếng ở các mốc đập trúng liên tiếp 5, 10, 15, 20...
                Task { @MainActor [weak self] in
                    try? await Task.sleep(nanoseconds: 260_000_000)
                    guard let self else { return }
                    if kind == .gold {
                        DNSoundManager.shared.play(.goldClatter, volume: 0.94)
                        if outcome.bonusSecondsAdded > 0 {
                            DNSoundManager.shared.play(.giftUnlock, volume: 0.85)
                        }
                    } else {
                        DNSoundManager.shared.play(.shardsClatter, volume: 0.94)
                        if outcome.healedLife || outcome.bonusSecondsAdded > 0 || isNewGift {
                            DNSoundManager.shared.play(.giftUnlock, volume: (outcome.healedLife || outcome.bonusSecondsAdded > 0) ? 0.85 : 0.65)
                        }
                    }
                    if outcome.newStreak > 0 && outcome.newStreak % 5 == 0 {
                        DNSoundManager.shared.playStreakMilestoneVoice(
                            streak: outcome.newStreak,
                            healedLife: outcome.healedLife,
                            addedBonusTime: outcome.bonusSecondsAdded > 0
                        )
                    }
                    DNHapticManager.shared.tap()
                    _ = self
                }

                if let gift = outcome.unlockedGift, (isNewGift || kind == .gold) {
                    self.showGiftReveal(gift: gift, points: outcome.pointsEarned, isNew: isNewGift)
                }

            case .strawDummy:
                DNSoundManager.shared.play(.strawPoof, volume: 0.90)
                DNHapticManager.shared.strawPoof()
                self.triggerStageShake(intensity: 3.5)
                self.triggerRopeJolt(amplitude: 6.0)
                if outcome.healedLife || outcome.bonusSecondsAdded > 0 {
                    DNSoundManager.shared.play(.giftUnlock, volume: 0.85)
                }
                if outcome.newStreak > 0 && outcome.newStreak % 5 == 0 {
                    DNSoundManager.shared.playStreakMilestoneVoice(
                        streak: outcome.newStreak,
                        healedLife: outcome.healedLife,
                        addedBonusTime: outcome.bonusSecondsAdded > 0
                    )
                }

                let burst = DNBurstEffect(
                    x: outcome.hitPotX ?? frozenX,
                    potKind: .straw,
                    isBullseye: false,
                    streak: outcome.newStreak,
                    pointsEarned: outcome.pointsEarned,
                    healedLife: outcome.healedLife,
                    bonusSecondsAdded: outcome.bonusSecondsAdded,
                    gift: nil,
                    headline: outcome.headline,
                    subtitle: outcome.subtitle
                )
                self.spawnBurst(burst)

            case .miss:
                DNSoundManager.shared.play(.missWhiff, volume: 0.80)
                DNHapticManager.shared.swingMiss()
                self.triggerRopeJolt(amplitude: 3.5)
                if outcome.lostLife {
                    self.triggerStageShake(intensity: 5.0)
                }
                self.activeMiss = DNMissEffect(x: frozenX)
            }

            let remainToFinishSwing = max(0.05, DNStickSwingMotion.totalDuration - DNStickSwingMotion.impactTimestamp)
            try? await Task.sleep(nanoseconds: UInt64(remainToFinishSwing * 1_000_000_000))
            guard !Task.isCancelled else { return }

            self.swingStartDate = nil
            self.activeSwingArc = nil

            if outcome.waveCleared && !self.state.isFinished && !self.state.awaitingSecondPlayerStart {
                withAnimation(.spring(response: 0.36, dampingFraction: 0.78)) {
                    DNEngine.advanceToNextWave(state: &self.state)
                }
            }

            if !self.state.isFinished && !self.state.awaitingSecondPlayerStart {
                self.resumeGlide(at: Date())
            } else {
                self.finishedElapsedTime = self.elapsedTime(at: Date())
            }

            if self.activeMiss != nil {
                try? await Task.sleep(nanoseconds: 220_000_000)
                guard !Task.isCancelled else { return }
                self.activeMiss = nil
            }

            if self.state.isFinished && !self.showFinishOverlay {
                try? await Task.sleep(nanoseconds: 520_000_000)
                guard !Task.isCancelled else { return }
                self.finishMatch()
            }
        }
    }

    private func triggerHealBanner() {
        withAnimation(.spring(response: 0.32, dampingFraction: 0.65)) {
            healBannerActive = true
        }
        Task { [weak self] in
            try? await Task.sleep(nanoseconds: 1_500_000_000)
            guard let self else { return }
            withAnimation(.easeOut(duration: 0.25)) {
                self.healBannerActive = false
            }
        }
    }

    private func triggerBonusTimeBanner(streak: Int, seconds: Int) {
        let bannerText = "CHUỖI \(streak)! CỘNG THÊM +\(seconds) GIÂY!"
        withAnimation(.spring(response: 0.32, dampingFraction: 0.65)) {
            bonusTimeBannerText = bannerText
        }
        Task { [weak self] in
            try? await Task.sleep(nanoseconds: 1_650_000_000)
            guard let self else { return }
            withAnimation(.easeOut(duration: 0.25)) {
                if self.bonusTimeBannerText == bannerText {
                    self.bonusTimeBannerText = nil
                }
            }
        }
    }

    private func spawnBurst(_ burst: DNBurstEffect) {
        activeBursts.append(burst)
        let burstId = burst.id
        Task { [weak self] in
            try? await Task.sleep(nanoseconds: 1_550_000_000)
            guard let self, !Task.isCancelled else { return }
            self.activeBursts.removeAll { $0.id == burstId }
        }
    }

    private func triggerStageShake(intensity: CGFloat) {
        shakeTask?.cancel()
        shakeTask = Task { [weak self] in
            let pattern: [(CGFloat, CGFloat)] = [
                (-intensity, -intensity * 0.5),
                (intensity * 0.85, intensity * 0.45),
                (-intensity * 0.55, intensity * 0.3),
                (intensity * 0.30, -intensity * 0.2),
                (0, 0)
            ]
            for (dx, dy) in pattern {
                guard let self, !Task.isCancelled else { return }
                withAnimation(.linear(duration: 0.045)) {
                    self.stageShakeOffset = CGSize(width: dx, height: dy)
                }
                try? await Task.sleep(nanoseconds: 48_000_000)
            }
        }
    }

    private func triggerRopeJolt(amplitude: Double) {
        withAnimation(.easeOut(duration: 0.10)) {
            ropeJoltDegrees = amplitude
        }
        Task { [weak self] in
            try? await Task.sleep(nanoseconds: 110_000_000)
            guard let self else { return }
            withAnimation(.spring(response: 0.42, dampingFraction: 0.42)) {
                self.ropeJoltDegrees = 0.0
            }
        }
    }

    private func showGiftReveal(gift: DNGift, points: Int, isNew: Bool) {
        giftRevealTask?.cancel()
        activeGiftReveal = DNGiftRevealEffect(gift: gift, pointsEarned: points, isNewGift: isNew)
        giftRevealTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 1_150_000_000)
            guard let self, !Task.isCancelled else { return }
            withAnimation(.easeOut(duration: 0.25)) {
                self.activeGiftReveal = nil
            }
        }
    }

    // MARK: - Restart / Finish

    func restartMatch() {
        swingTask?.cancel()
        shakeTask?.cancel()
        giftRevealTask?.cancel()
        countdownTask?.cancel()
        DNSoundManager.shared.stopVoices()
        DNSoundManager.shared.play(.uiTap, volume: 0.6)
        DNHapticManager.shared.tap()

        state = DNEngine.newMatch(mode: state.mode)
        swingStartDate = nil
        activeSwingArc = nil
        activeBursts = []
        activeMiss = nil
        activeGiftReveal = nil
        stageShakeOffset = .zero
        ropeJoltDegrees = 0.0
        healBannerActive = false
        bonusTimeBannerText = nil
        isNewBestRecord = false
        showFinishOverlay = false
        resetMotionClocks()

        if state.mode.playRule == .lives {
            feedbackHeadline = "Ván mới (3 Mạng) — Chạm màn hình để Đập Niêu!"
            feedbackSubtitle = "Trúng liên tiếp 10 niêu tự hồi +1 ❤️ • Hụt mất 1 ❤️!"
        } else {
            feedbackHeadline = "Ván mới (1 Phút) — Đập thật nhanh thật nhiều niêu!"
            feedbackSubtitle = "Đập hụt thoải mái không mất mạng • Hết 60 giây tổng kết điểm!"
            startCountdownTimer()
        }
    }

    private func finishMatch() {
        countdownTask?.cancel()
        guard !showFinishOverlay else { return }

        if !state.mode.isTwoPlayers, let solo = state.players.first {
            isNewBestRecord = settings.recordSoloScoreIfBest(solo.score, for: state.mode.playRule)
        } else {
            isNewBestRecord = false
        }

        DNSoundManager.shared.play(.victory, volume: 0.92)
        DNHapticManager.shared.victory()
        DNSoundManager.shared.playFinishVoice(
            isTwoPlayers: state.mode.isTwoPlayers,
            isDraw: state.twoPlayerWinnerIndex == nil,
            stars: state.soloStarRating
        )

        withAnimation(.spring(response: 0.38, dampingFraction: 0.78)) {
            showFinishOverlay = true
        }
    }
}
