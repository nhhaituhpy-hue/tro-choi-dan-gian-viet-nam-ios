import Combine
import Foundation
import SwiftUI

/// Hạt mảnh sành / cánh hoa / rơm bắn tung tóe khi đập niêu.
struct DNBurstEffect: Identifiable, Equatable {
    let id = UUID()
    let x: Double
    let potKind: DNPotKind
    let gift: DNGift?
    let headline: String
    let subtitle: String
}

/// Bộ điều phối vòng lặp chuyển động 60fps & tương tác vung gậy Đập Niêu Đất Hội Làng.
@MainActor
final class DNViewModel: ObservableObject {
    @Published private(set) var state: DNMatchState
    /// Tọa độ ngang hiện tại của gậy tre / dấu ngắm hoa mai (0.08...0.92).
    @Published private(set) var strikerX: Double = 0.5
    /// Thời gian tích lũy (giây) điều khiển niêu đung đưa tự nhiên theo gió.
    @Published private(set) var elapsedTime: Double = 0.0
    /// Gậy tre đang vung lên đập niêu!
    @Published private(set) var isSwinging: Bool = false
    /// Hiệu ứng vỡ niêu & quà bay mới nhất.
    @Published private(set) var activeBurst: DNBurstEffect? = nil
    /// Thông báo vui trên sân khấu.
    @Published private(set) var feedbackHeadline: String = "Canh đúng giữa niêu đất rồi chạm màn hình để Đập Niêu!"
    @Published private(set) var feedbackSubtitle: String = "Đập trúng Niêu Vàng nhận thưởng +25 điểm và quà đặc biệt!"
    @Published var showFinishOverlay: Bool = false
    @Published private(set) var isNewBestRecord: Bool = false

    let settings: DNSettingsStore

    private var strikerDirection: Double = 1.0
    private var tickTask: Task<Void, Never>?
    private var swingTask: Task<Void, Never>?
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
                    // Tăng nhẹ tốc độ ở cấp Khó khi đang có chuỗi combo cao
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
        DNSoundManager.shared.stopVoices()
    }

    // MARK: - Swing Action

    func triggerSwing() {
        guard !state.isFinished, !isSwinging else { return }

        isSwinging = true
        let frozenX = strikerX
        let frozenTime = elapsedTime
        DNSoundManager.shared.play(.whoosh, volume: 0.78)

        swingTask?.cancel()
        swingTask = Task { [weak self] in
            guard let self else { return }
            // Độ trễ cực nhỏ (~0.09s) khớp đúng lúc đầu gậy tre chạm vào thân niêu!
            try? await Task.sleep(nanoseconds: 90_000_000)
            guard !Task.isCancelled else { return }

            guard let outcome = DNEngine.performSwing(strikerX: frozenX, at: frozenTime, state: &self.state) else {
                self.isSwinging = false
                return
            }

            self.feedbackHeadline = outcome.headline
            self.feedbackSubtitle = outcome.subtitle

            switch outcome.resultKind {
            case .bullseye(let kind), .hit(let kind):
                if kind == .gold {
                    DNSoundManager.shared.play(.goldSmash, volume: 0.92)
                    DNHapticManager.shared.goldSmash()
                    DNSoundManager.shared.speakCheer("Tuyệt vời! Trúng niêu vàng rồi!")
                } else {
                    DNSoundManager.shared.play(.potSmash, volume: 0.90)
                    DNHapticManager.shared.potSmash()
                    if outcome.newStreak >= 3 {
                        DNSoundManager.shared.speakCheer("Siêu giỏi! Ba phát trúng liên tiếp!")
                    }
                }
                withAnimation(.spring(response: 0.28, dampingFraction: 0.65)) {
                    self.activeBurst = DNBurstEffect(
                        x: outcome.hitPotX ?? frozenX,
                        potKind: kind,
                        gift: outcome.unlockedGift,
                        headline: outcome.headline,
                        subtitle: outcome.subtitle
                    )
                }

            case .strawDummy:
                DNSoundManager.shared.play(.strawPoof, volume: 0.85)
                DNHapticManager.shared.strawPoof()
                withAnimation(.spring(response: 0.28, dampingFraction: 0.72)) {
                    self.activeBurst = DNBurstEffect(
                        x: outcome.hitPotX ?? frozenX,
                        potKind: .straw,
                        gift: nil,
                        headline: outcome.headline,
                        subtitle: outcome.subtitle
                    )
                }

            case .miss:
                DNHapticManager.shared.swingMiss()
            }

            // Giữ nhịp vung gậy & hiệu ứng vỡ niêu trong ~0.58s
            try? await Task.sleep(nanoseconds: 580_000_000)
            guard !Task.isCancelled else { return }

            withAnimation(.easeOut(duration: 0.2)) {
                self.isSwinging = false
            }

            // Nếu đã vỡ hết niêu quà của đợt hiện tại và vẫn còn lượt -> treo đợt niêu mới!
            if outcome.waveCleared && !self.state.isFinished {
                withAnimation(.spring(response: 0.42, dampingFraction: 0.75)) {
                    DNEngine.advanceToNextWave(state: &self.state)
                }
                self.feedbackHeadline = "Đợt niêu mới đã lên dây!"
                self.feedbackSubtitle = "Tiếp tục canh nhịp đập niêu nhận thêm quà nhé!"
            }

            // Xóa hiệu ứng mảnh vỡ sau thêm 0.35s
            try? await Task.sleep(nanoseconds: 340_000_000)
            guard !Task.isCancelled else { return }
            withAnimation(.easeOut(duration: 0.22)) {
                self.activeBurst = nil
            }

            // Kết thúc ván -> tổng kết điểm, sao thưởng & kỷ lục!
            if self.state.isFinished {
                self.finishMatch()
            }
        }
    }

    // MARK: - Restart / Finish

    func restartMatch() {
        swingTask?.cancel()
        DNSoundManager.shared.stopVoices()
        DNSoundManager.shared.play(.uiTap, volume: 0.6)
        DNHapticManager.shared.tap()

        state = DNEngine.newMatch(mode: state.mode)
        strikerX = 0.25
        strikerDirection = 1.0
        isSwinging = false
        activeBurst = nil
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
                DNSoundManager.shared.speakCheer("Chúc mừng \(state.players[winIdx].name) chiến thắng hội làng!")
            } else {
                DNSoundManager.shared.speakCheer("Hai người hòa nhau thật vui!")
            }
        } else {
            let stars = state.soloStarRating
            if stars == 3 {
                DNSoundManager.shared.speakCheer("Xuất sắc quá! Bé đạt ba ngôi sao vàng!")
            } else {
                DNSoundManager.shared.speakCheer("Giỏi lắm! Bé hoàn thành hội đập niêu rồi!")
            }
        }

        withAnimation(.spring(response: 0.38, dampingFraction: 0.78)) {
            showFinishOverlay = true
        }
    }
}
