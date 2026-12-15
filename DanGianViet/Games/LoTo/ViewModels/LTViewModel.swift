import Combine
import Foundation
import SwiftUI

/// Bộ điều phối toàn bộ luồng chơi Lô Tô Việt Nam: phát giấy dò ngẫu nhiên, bốc số tay / tự động,
/// hoạt ảnh con cờ gỗ, dò tay hoặc tự dò, báo Chờ Kinh (4/5) và tôn vinh KINH! (5/5).
@MainActor
final class LTViewModel: ObservableObject {
    @Published private(set) var state: LTMatchState
    @Published var selectedPlayerId: Int = 0
    @Published var isAutoDrawing: Bool = false
    @Published var isDrawingAnimation: Bool = false
    @Published var displayRollingNumber: Int? = nil
    @Published var currentRhyme: String = "Mỗi người đã nhận 1 tờ giấy dò ngẫu nhiên — Bấm Bốc Số để khai xuân!"
    @Published var statusBanner: String? = nil
    @Published var showKinhOverlay: Bool = false
    @Published var humanCanClaimKinh: Bool = false
    @Published var lastDrawPulseToken: Int = 0

    let settings: LTSettingsStore

    private var drawTask: Task<Void, Never>?
    private var autoDrawTask: Task<Void, Never>?
    private var bannerClearTask: Task<Void, Never>?

    init(mode: LTGameMode, settings: LTSettingsStore) {
        self.settings = settings
        self.state = LTEngine.newMatch(mode: mode, roundNumber: 1)
        self.selectedPlayerId = 0
        // Trong chế độ Chơi Chung nhiều người trên 1 máy, tự động dò giúp mọi tờ vé luôn cập nhật đồng bộ
        if !mode.isVsAI && !settings.autoMarkEnabled {
            settings.autoMarkEnabled = true
        }
    }

    deinit {
        drawTask?.cancel()
        autoDrawTask?.cancel()
        bannerClearTask?.cancel()
    }

    // MARK: - Computed Helpers

    var viewedPlayer: LTPlayer {
        state.player(withId: selectedPlayerId) ?? state.players[0]
    }

    /// Chế độ tự dò hiệu lực: trong Chơi Chung luôn bật tự dò để nhiều tờ vé cùng cập nhật mượt;
    /// trong Đấu Máy có thể bật/tắt tự dò linh hoạt.
    var effectiveAutoMark: Bool {
        !state.mode.isVsAI || settings.autoMarkEnabled
    }

    /// Tập các số đã bốc mà một người chơi (trong chế độ dò tay) vẫn chưa bấm đánh dấu.
    func unmarkedCalledNumbers(for player: LTPlayer) -> Set<Int> {
        guard !effectiveAutoMark, !player.isAI else { return [] }
        let onTicket = player.ticket.allNumbers
        return state.drawnSet.intersection(onTicket).subtracting(player.markedNumbers)
    }

    /// Tập các số đã bốc mà người chơi đang xem (trong chế độ dò tay) vẫn chưa bấm đánh dấu.
    var unmarkedCalledNumbersForViewedPlayer: Set<Int> {
        unmarkedCalledNumbers(for: viewedPlayer)
    }

    // MARK: - Player Selection

    func selectPlayer(_ id: Int) {
        guard state.players.contains(where: { $0.id == id }) else { return }
        guard selectedPlayerId != id else { return }
        withAnimation(.easeInOut(duration: 0.22)) {
            selectedPlayerId = id
        }
    }

    func toggleAutoMarkMode() {
        guard state.mode.isVsAI else { return }
        settings.autoMarkEnabled.toggle()
        LTSoundManager.shared.play(.uiTap, volume: 0.55)
        LTHapticManager.shared.tap()

        if settings.autoMarkEnabled {
            syncAutoMarkIfNeeded(announceIfNoWin: true)
        } else {
            flashBanner("Đã bật Tự Tay Dò — Chạm vào số trùng trên tờ giấy để đặt hạt!")
        }
    }

    func syncAutoMarkIfNeeded(announceIfNoWin: Bool = false) {
        guard state.mode.isVsAI, settings.autoMarkEnabled, !state.isFinished else { return }
        if let winner = LTEngine.syncAllDrawnNumbers(forPlayerId: 0, in: &state) {
            triggerKinhCelebration(winners: [winner])
        } else {
            humanCanClaimKinh = false
            if announceIfNoWin {
                flashBanner("Đã bật Tự Dò — Máy tự đánh dấu số trùng trên tờ của bạn!")
            }
        }
    }

    // MARK: - Drawing Numbers

    func drawSingleNumber() {
        guard !state.isFinished else { return }
        guard !isDrawingAnimation else { return }

        // Nếu người chơi đang dò tay và đã có hàng đủ 5/5 số đã gọi -> nhắc bấm Hô Kinh!
        if humanCanClaimKinh && !effectiveAutoMark {
            LTHapticManager.shared.nearWin()
            flashBanner("Bạn đã đủ 5 số trên 1 hàng — hãy bấm nút HÔ KINH! ngay!")
            return
        }

        performAnimatedDraw()
    }

    func toggleAutoDraw() {
        guard !state.isFinished else {
            stopAutoDraw()
            return
        }

        LTSoundManager.shared.play(.uiTap, volume: 0.55)
        LTHapticManager.shared.tap()

        if isAutoDrawing {
            stopAutoDraw()
            flashBanner("Đã tạm dừng Tự Động Bốc Số")
        } else {
            startAutoDraw()
        }
    }

    func stopAutoDraw() {
        isAutoDrawing = false
        autoDrawTask?.cancel()
        autoDrawTask = nil
    }

    func cleanupOnExit() {
        stopAutoDraw()
        drawTask?.cancel()
        drawTask = nil
        bannerClearTask?.cancel()
        bannerClearTask = nil
        LTSoundManager.shared.stopVoices()
    }

    private func startAutoDraw() {
        stopAutoDraw()
        isAutoDrawing = true
        flashBanner("Đang tự động bốc số (\(settings.drawSpeed.shortLabel))")

        autoDrawTask = Task { [weak self] in
            guard let self else { return }
            while !Task.isCancelled && self.isAutoDrawing && !self.state.isFinished {
                if self.humanCanClaimKinh && !self.effectiveAutoMark {
                    self.stopAutoDraw()
                    self.flashBanner("Bạn đã đủ 5 số — bấm HÔ KINH! để thắng ván!")
                    break
                }
                if !self.isDrawingAnimation {
                    self.performAnimatedDraw()
                }
                let waitNs = UInt64(max(0.95, self.settings.drawSpeed.intervalSeconds) * 1_000_000_000)
                try? await Task.sleep(nanoseconds: waitNs)
            }
            if !Task.isCancelled {
                self.isAutoDrawing = false
            }
        }
    }

    private func performAnimatedDraw() {
        drawTask?.cancel()
        isDrawingAnimation = true
        LTSoundManager.shared.play(.bagShake, volume: 0.72)

        drawTask = Task { [weak self] in
            guard let self else { return }

            // Hiệu ứng xóc túi lật số nhanh trong ~0.34 giây (vừa sống động vừa không gây chậm nhịp)
            let ticks = 5
            for _ in 0..<ticks {
                if Task.isCancelled { return }
                self.displayRollingNumber = Int.random(in: 1...90)
                try? await Task.sleep(nanoseconds: 62_000_000)
            }

            if Task.isCancelled { return }
            self.finishDrawStep()
        }
    }

    private func finishDrawStep() {
        guard let outcome = LTEngine.drawNextNumber(state: &state, autoMarkHuman: effectiveAutoMark) else {
            isDrawingAnimation = false
            displayRollingNumber = state.currentNumber
            stopAutoDraw()
            return
        }

        isDrawingAnimation = false
        displayRollingNumber = outcome.drawnNumber
        currentRhyme = outcome.rhyme
        lastDrawPulseToken += 1
        humanCanClaimKinh = outcome.humanReadyToClaimKinh

        LTSoundManager.shared.play(.tokenPop, volume: 0.85)
        LTHapticManager.shared.tokenDraw()

        // Nếu có người thắng Kinh! -> dừng tự bốc và tôn vinh ngay!
        if !outcome.kinhWinners.isEmpty {
            triggerKinhCelebration(winners: outcome.kinhWinners)
            return
        }

        // Đọc số vừa bốc bằng giọng tiếng Việt
        LTSoundManager.shared.speakNumber(outcome.drawnNumber)

        // Thông báo phấn khích khi có người vừa vào trạng thái Chờ Kinh (4/5)
        if !outcome.newlyWaitingPlayerIds.isEmpty {
            LTSoundManager.shared.play(.nearWin, volume: 0.78)
            LTHapticManager.shared.nearWin()
            let waitingNames = outcome.newlyWaitingPlayerIds.compactMap { id in
                state.player(withId: id)?.name
            }
            if !waitingNames.isEmpty {
                flashBanner("Sắp Kinh! \(waitingNames.joined(separator: ", ")) chỉ còn thiếu 1 số!")
            }
        } else if outcome.humanReadyToClaimKinh && !effectiveAutoMark {
            LTSoundManager.shared.play(.nearWin, volume: 0.85)
            LTHapticManager.shared.nearWin()
            stopAutoDraw()
            flashBanner("Đủ 5 số rồi! Hãy đánh dấu và bấm HÔ KINH! ngay!")
        } else if outcome.matchedPlayerIds.contains(selectedPlayerId) {
            if effectiveAutoMark {
                LTSoundManager.shared.play(.mark, volume: 0.65)
            }
            flashBanner("Trúng số \(outcome.drawnNumber) trên tờ của \(viewedPlayer.name)!")
        }
    }

    // MARK: - Manual Daubing & Claiming Kinh

    /// Người chơi chạm vào một ô số trên tờ giấy đang xem (chế độ dò tay).
    func handleCellTap(number: Int) {
        guard !state.isFinished else { return }

        // Chỉ cho dò tay trên tờ của người chơi thật (không phải AI)
        guard !viewedPlayer.isAI else {
            flashBanner("Đây là tờ giấy của \(viewedPlayer.name) — chọn tab của bạn để dò số!")
            return
        }

        // Nếu đang ở chế độ Tự Dò thì không cần bấm tay, chỉ phản hồi nhẹ
        if effectiveAutoMark {
            if state.drawnSet.contains(number) {
                flashBanner("Số \(number) đã được tự động đánh dấu!")
            } else {
                flashBanner("Số \(number) chưa được bốc ra từ túi!")
            }
            return
        }

        if viewedPlayer.markedNumbers.contains(number) {
            return
        }

        if LTEngine.markNumber(number, forPlayerId: viewedPlayer.id, in: &state) {
            LTSoundManager.shared.play(.mark, volume: 0.82)
            LTHapticManager.shared.markCell()

            if let updatedPlayer = state.player(withId: viewedPlayer.id) {
                if !updatedPlayer.kinhRows.isEmpty {
                    humanCanClaimKinh = true
                    LTSoundManager.shared.play(.nearWin, volume: 0.85)
                    flashBanner("Đủ 5 số trên 1 hàng! Bấm HÔ KINH! để giành chiến thắng!")
                } else if !updatedPlayer.waitingKinhRows.isEmpty {
                    flashBanner("Tuyệt vời! Bạn đang Chờ Kinh (4/5)!")
                }
            }
        } else {
            LTHapticManager.shared.invalidTap()
            flashBanner("Số \(number) chưa được bốc ra!")
        }
    }

    /// Người chơi bấm nút "HÔ KINH!" trong chế độ dò tay.
    func claimKinhForViewedPlayer() {
        guard !state.isFinished else { return }
        if let winner = LTEngine.claimKinh(forPlayerId: viewedPlayer.id, in: &state) {
            humanCanClaimKinh = false
            triggerKinhCelebration(winners: [winner])
        } else {
            LTHapticManager.shared.invalidTap()
            flashBanner("Chưa đủ 5 số đã bốc trên cùng 1 hàng ngang!")
        }
    }

    // MARK: - Round Control

    func startNewRound() {
        stopAutoDraw()
        drawTask?.cancel()
        LTSoundManager.shared.stopVoices()
        LTSoundManager.shared.play(.uiTap, volume: 0.65)
        LTHapticManager.shared.tap()

        var winMap: [Int: Int] = [:]
        for p in state.players {
            winMap[p.id] = p.wins
        }

        state = LTEngine.newMatch(
            mode: state.mode,
            roundNumber: state.roundNumber + 1,
            existingWins: winMap
        )
        selectedPlayerId = 0
        isDrawingAnimation = false
        displayRollingNumber = nil
        showKinhOverlay = false
        humanCanClaimKinh = false
        currentRhyme = "Ván \(state.roundNumber) — Mỗi người đã nhận tờ giấy dò mới, sẵn sàng bốc số!"
        flashBanner("Đã phát tờ giấy dò ngẫu nhiên mới cho \(state.players.count) người chơi!")
    }

    /// Xem lại tờ giấy của người vừa thắng (ẩn tạm bảng chúc mừng).
    func inspectWinningTicket(playerId: Int) {
        selectedPlayerId = playerId
        showKinhOverlay = false
        LTSoundManager.shared.play(.uiTap, volume: 0.5)
    }

    // MARK: - Private Helpers

    private func triggerKinhCelebration(winners: [LTWinnerInfo]) {
        stopAutoDraw()
        humanCanClaimKinh = false
        if let firstWinner = winners.first {
            selectedPlayerId = firstWinner.playerId
        }
        LTSoundManager.shared.play(.kinhWin, volume: 0.92)
        LTHapticManager.shared.kinhVictory()
        LTSoundManager.shared.speakKinhAnnouncement(winnerNames: winners.map(\.playerName))

        withAnimation(.spring(response: 0.38, dampingFraction: 0.78)) {
            showKinhOverlay = true
        }
    }

    private func flashBanner(_ text: String) {
        bannerClearTask?.cancel()
        withAnimation(.easeInOut(duration: 0.2)) {
            statusBanner = text
        }
        bannerClearTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 2_800_000_000)
            guard let self, !Task.isCancelled else { return }
            withAnimation(.easeInOut(duration: 0.25)) {
                if self.statusBanner == text {
                    self.statusBanner = nil
                }
            }
        }
    }
}
