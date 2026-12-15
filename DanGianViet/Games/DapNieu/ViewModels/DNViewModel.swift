import Combine
import Foundation
import SwiftUI

/// Hiệu ứng vỡ niêu & mảnh sành tại điểm va chạm.
struct DNBurstEffect: Identifiable, Equatable {
    let id = UUID()
    let x: Double
    let potKind: DNPotKind
    let isBullseye: Bool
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

/// Bộ điều phối vòng lặp chuyển động 60fps & toàn bộ hiệu ứng vung gậy, vỡ niêu, rung sân, hụt gậy & mở quà mới!
@MainActor
final class DNViewModel: ObservableObject {
    @Published private(set) var state: DNMatchState
    /// Tọa độ ngang hiện tại của gậy tre / dấu ngắm hoa mai (0.08...0.92).
    @Published private(set) var strikerX: Double = 0.5
    /// Thời gian tích lũy (giây) điều khiển niêu đung đưa tự nhiên theo gió.
    @Published private(set) var elapsedTime: Double = 0.0
    /// Gậy tre đang vung lên đập niêu!
    @Published private(set) var isSwinging: Bool = false
    /// Hiệu ứng vệt sáng vung gậy tre.
    @Published private(set) var activeSwingArc: DNSwingArcEffect? = nil
    /// Hiệu ứng vỡ niêu & mảnh sành rơi theo trọng lực.
    @Published private(set) var activeBurst: DNBurstEffect? = nil
    /// Hiệu ứng xoáy gió khi đập hụt niêu.
    @Published private(set) var activeMiss: DNMissEffect? = nil
    /// Hiệu ứng bật mở phần thưởng tuổi thơ mới.
    @Published private(set) var activeGiftReveal: DNGiftRevealEffect? = nil
    /// Độ rung nhẹ của sân khấu khi đập vỡ niêu (tạo cảm giác va chạm vật lý cực đã!).
    @Published private(set) var stageShakeOffset: CGSize = .zero
    /// Xung lắc dây treo niêu sau khi đập trúng / hụt.
    @Published private(set) var ropeJoltDegrees: Double = 0.0

    @Published private(set) var feedbackHeadline: String = "Canh đúng giữa niêu đất rồi chạm màn hình để Đập Niêu!"
    @Published private(set) var feedbackSubtitle: String = "Đập trúng Niêu Vàng nhận thưởng +25 điểm và quà đặc biệt!"
    @Published var showFinishOverlay: Bool = false
    @Published private(set) var isNewBestRecord: Bool = false

    let settings: DNSettingsStore

    private var strikerDirection: Double = 1.0
    private var tickTask: Task<Void, Never>?
    private var swingTask: Task<Void, Never>?
    private var shakeTask: Task<Void, Never>?
    private var giftRevealTask: Task<Void, Never>?
    private var lastTickDate: Date = Date()

    init(mode: DNGameMode, settings: DNSettingsStore) {
        self.settings = settings
        self.state = DNEngine.newMatch(mode: mode)
        self.strikerX = 0.25
        self.strikerDirection = 1.0
        startMotionLoop()
    }

    deinit {
        tickTask?.cancel()
        swingTask?.cancel()
        shakeTask?.cancel()
        giftRevealTask?.cancel()
    }

    // MARK: - Motion Loop (~60fps)

    func startMotionLoop() {
        tickTask?.cancel()
        lastTickDate = Date()
        tickTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 16_000_000) // ~60 Hz
                guard let self, !Task.isCancelled else { break }
                let now = Date()
                let dt = min(0.05, max(0.001, now.timeIntervalSince(self.lastTickDate)))
                self.lastTickDate = now

                guard !self.state.isFinished else { continue }
                self.elapsedTime += dt

                if !self.isSwinging {
                    let baseSpeed = self.state.mode.difficulty.baseStrikerSpeed
                    let streakBoost: Double = self.state.mode.difficulty == .hard
                        ? min(0.24, Double(self.state.activePlayer.currentStreak) * 0.05)
                        : 0.0
                    let speed = baseSpeed + streakBoost
                    var nextX = self.strikerX + self.strikerDirection * speed * dt
                    if nextX >= DNEngine.strikerMaxX {
                        nextX = DNEngine.strikerMaxX
                        self.strikerDirection = -1.0
                    } else if nextX <= DNEngine.strikerMinX {
                        nextX = DNEngine.strikerMinX
                        self.strikerDirection = 1.0
                    }
                    self.strikerX = nextX
                }
            }
        }
    }

    func cleanupOnExit() {
        tickTask?.cancel()
        tickTask = nil
        swingTask?.cancel()
        swingTask = nil
        shakeTask?.cancel()
        shakeTask = nil
        giftRevealTask?.cancel()
        giftRevealTask = nil
        DNSoundManager.shared.stopVoices()
    }

    // MARK: - Swing Action & Rich FX Orchestration

    func triggerSwing() {
        guard !state.isFinished, !isSwinging else { return }

        isSwinging = true
        let frozenX = strikerX
        let frozenTime = elapsedTime
        let priorGifts = Set(state.activePlayer.collectedGifts)

        // Phát ngay tiếng vung gậy tre + vệt gió lưỡi liềm!
        DNSoundManager.shared.play(.whoosh, volume: 0.80)
        activeSwingArc = DNSwingArcEffect(x: frozenX)

        swingTask?.cancel()
        swingTask = Task { [weak self] in
            guard let self else { return }
            // Khớp đúng khoảnh khắc đầu gậy tre chạm thân niêu (~85ms)
            try? await Task.sleep(nanoseconds: 85_000_000)
            guard !Task.isCancelled else { return }

            guard let outcome = DNEngine.performSwing(strikerX: frozenX, at: frozenTime, state: &self.state) else {
                self.isSwinging = false
                return
            }

            self.feedbackHeadline = outcome.headline
            self.feedbackSubtitle = outcome.subtitle

            switch outcome.resultKind {
            case .bullseye(let kind), .hit(let kind):
                let isBullseye: Bool
                if case .bullseye = outcome.resultKind { isBullseye = true } else { isBullseye = false }

                let isNewGift = outcome.unlockedGift.map { !priorGifts.contains($0) } ?? false

                if kind == .gold {
                    DNSoundManager.shared.play(.goldSmash, volume: 0.94)
                    DNHapticManager.shared.goldSmash()
                    self.triggerStageShake(intensity: 10.0)
                    self.triggerRopeJolt(amplitude: 11.0)
                    DNSoundManager.shared.speakRandomCheer(.goldHit)
                } else {
                    DNSoundManager.shared.play(.potSmash, volume: 0.92)
                    DNHapticManager.shared.potSmash()
                    self.triggerStageShake(intensity: isBullseye ? 7.5 : 5.0)
                    self.triggerRopeJolt(amplitude: 7.5)
                    if isNewGift {
                        DNSoundManager.shared.play(.giftUnlock, volume: 0.72)
                        if outcome.newStreak >= 2 {
                            DNSoundManager.shared.speakRandomCheer(.bullseyeOrCombo)
                        } else {
                            DNSoundManager.shared.speakRandomCheer(.newGift)
                        }
                    } else if outcome.newStreak >= 3 || isBullseye {
                        DNSoundManager.shared.speakRandomCheer(.bullseyeOrCombo)
                    }
                }

                self.activeBurst = DNBurstEffect(
                    x: outcome.hitPotX ?? frozenX,
                    potKind: kind,
                    isBullseye: isBullseye,
                    gift: outcome.unlockedGift,
                    headline: outcome.headline,
                    subtitle: outcome.subtitle
                )

                // Bật hiệu ứng phần thưởng rực rỡ cho quà mới hoặc quà từ Niêu Vàng!
                if let gift = outcome.unlockedGift, (isNewGift || kind == .gold) {
                    self.showGiftReveal(gift: gift, points: outcome.pointsEarned, isNew: isNewGift)
                }

            case .strawDummy:
                DNSoundManager.shared.play(.strawPoof, volume: 0.88)
                DNHapticManager.shared.strawPoof()
                self.triggerStageShake(intensity: 3.5)
                self.triggerRopeJolt(amplitude: 6.0)
                DNSoundManager.shared.speakRandomCheer(.strawDummy)

                self.activeBurst = DNBurstEffect(
                    x: outcome.hitPotX ?? frozenX,
                    potKind: .straw,
                    isBullseye: false,
                    gift: nil,
                    headline: outcome.headline,
                    subtitle: outcome.subtitle
                )

            case .miss:
                DNSoundManager.shared.play(.missWhiff, volume: 0.78)
                DNHapticManager.shared.swingMiss()
                self.triggerRopeJolt(amplitude: 3.5)
                self.activeMiss = DNMissEffect(x: frozenX)
                // Thỉnh thoảng động viên nhẹ (không nói lặp mỗi lần hụt)
                if self.state.turnsRemaining % 2 == 0 {
                    DNSoundManager.shared.speakRandomCheer(.missEncourage)
                }
            }

            // Giữ nhịp vung gậy ~0.48s rồi hạ gậy mượt để tiếp tục canh lượt sau
            try? await Task.sleep(nanoseconds: 480_000_000)
            guard !Task.isCancelled else { return }

            withAnimation(.easeOut(duration: 0.18)) {
                self.isSwinging = false
                self.activeSwingArc = nil
            }

            if outcome.waveCleared && !self.state.isFinished {
                withAnimation(.spring(response: 0.42, dampingFraction: 0.75)) {
                    DNEngine.advanceToNextWave(state: &self.state)
                }
                self.feedbackHeadline = "Đợt niêu mới đã lên dây!"
                self.feedbackSubtitle = "Tiếp tục canh nhịp đập niêu nhận thêm quà nhé!"
            }

            // Dọn mảnh vỡ / xoáy gió hụt sau khi rơi hết quỹ đạo
            try? await Task.sleep(nanoseconds: 440_000_000)
            guard !Task.isCancelled else { return }
            self.activeBurst = nil
            self.activeMiss = nil

            if self.state.isFinished {
                self.finishMatch()
            }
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
        DNSoundManager.shared.stopVoices()
        DNSoundManager.shared.play(.uiTap, volume: 0.6)
        DNHapticManager.shared.tap()

        state = DNEngine.newMatch(mode: state.mode)
        strikerX = 0.25
        strikerDirection = 1.0
        isSwinging = false
        activeSwingArc = nil
        activeBurst = nil
        activeMiss = nil
        activeGiftReveal = nil
        stageShakeOffset = .zero
        ropeJoltDegrees = 0.0
        isNewBestRecord = false
        showFinishOverlay = false
        feedbackHeadline = "Ván mới bắt đầu — Chạm màn hình để Đập Niêu!"
        feedbackSubtitle = "Canh đúng giữa niêu đất đỏ hoặc Niêu Vàng để ghi điểm cao!"
    }

    private func finishMatch() {
        if !state.mode.isTwoPlayers, let solo = state.players.first {
            let prevBest = settings.bestSoloScore
            isNewBestRecord = solo.score > prevBest && solo.score > 0
            settings.recordSoloScoreIfBest(solo.score)
        } else {
            isNewBestRecord = false
        }

        DNSoundManager.shared.play(.victory, volume: 0.92)
        DNHapticManager.shared.victory()

        if state.mode.isTwoPlayers {
            if let winIdx = state.twoPlayerWinnerIndex {
                DNSoundManager.shared.speakCheer("Chúc mừng \(state.players[winIdx].name) giành vương miện hội làng!")
            } else {
                DNSoundManager.shared.speakCheer("Hai người hòa điểm thật vui vẻ!")
            }
        } else {
            if state.soloStarRating == 3 {
                DNSoundManager.shared.speakRandomCheer(.victoryThreeStar, force: true)
            } else {
                DNSoundManager.shared.speakRandomCheer(.victoryGood, force: true)
            }
        }

        withAnimation(.spring(response: 0.38, dampingFraction: 0.78)) {
            showFinishOverlay = true
        }
    }
}
