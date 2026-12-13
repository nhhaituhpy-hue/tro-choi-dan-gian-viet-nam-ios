import Combine
import Foundation
import SwiftUI

/// Ảnh chụp lịch sử từng nước đi để hỗ trợ Đi Lại (Undo) chính xác tuyệt đối.
struct CTHistorySnapshot {
    let state: CTBoardState
    let positionCounts: [String: Int]
    let redRemainingSeconds: Int?
    let blackRemainingSeconds: Int?
    let notation: String?
}

/// Banner sự kiện nổi bật trên đỉnh bàn cờ (Gợi ý, Thông báo...).
struct CTBannerAlert: Identifiable, Equatable {
    let id = UUID()
    let title: String
    let subtitle: String
    let isDanger: Bool
}

/// Hiệu ứng sóng gỗ lan tỏa khi quân cờ hạ xuống giao điểm.
struct CTLandingRipple: Identifiable, Equatable {
    let id = UUID()
    let coord: CTCoord
    let isCapture: Bool
    let side: CTSide
}

/// Hiệu ứng bùng nổ ánh kim & nhãn thư pháp khi ăn quân địch!
struct CTCaptureBurst: Identifiable, Equatable {
    let id = UUID()
    let coord: CTCoord
    let capturedPiece: CTPiece
    let attackerSide: CTSide
    let label: String
}

/// Hiệu ứng biểu ngữ đại ấn "將軍 • CHIẾU TƯỚNG!" quét ngang sàn đấu khi chiếu tướng!
struct CTCheckSplash: Identifiable, Equatable {
    let id = UUID()
    let targetGeneralCoord: CTCoord
    let checkedSide: CTSide
    let isCheckmate: Bool
}

/// ViewModel điều phối toàn bộ ván Cờ Tướng: hoạt ảnh trượt quân 3D mượt mà, hiệu ứng ăn quân & chiếu tướng, AI chạy nền 60fps.
@MainActor
final class CTViewModel: ObservableObject {
    @Published private(set) var mode: CTGameMode
    @Published private(set) var boardState: CTBoardState
    @Published private(set) var hasStarted: Bool = false

    @Published private(set) var selectedCoord: CTCoord? = nil
    @Published private(set) var legalTargetsForSelected: [CTMove] = []
    @Published private(set) var suggestedMove: CTMove? = nil
    @Published private(set) var isAIThinking: Bool = false
    @Published private(set) var checkedSide: CTSide? = nil

    // Trạng thái hiệu ứng trực quan (trượt quân 3D, ăn quân, chiếu tướng, rung bàn)
    @Published private(set) var movingPieceId: Int? = nil
    @Published private(set) var landingRipple: CTLandingRipple? = nil
    @Published private(set) var captureBurst: CTCaptureBurst? = nil
    @Published private(set) var checkSplash: CTCheckSplash? = nil
    @Published private(set) var boardShakeOffset: CGFloat = 0

    @Published private(set) var moveNotations: [String] = []
    @Published private(set) var redRemainingSeconds: Int? = nil
    @Published private(set) var blackRemainingSeconds: Int? = nil
    @Published private(set) var bannerAlert: CTBannerAlert? = nil

    private let settings: CTSettingsStore
    private var history: [CTHistorySnapshot] = []
    private var positionCounts: [String: Int] = [:]
    private var aiTask: Task<Void, Never>?
    private var hintTask: Task<Void, Never>?
    private var clockTask: Task<Void, Never>?
    private var bannerTask: Task<Void, Never>?
    private var fxTask: Task<Void, Never>?

    init(mode: CTGameMode, settings: CTSettingsStore) {
        self.mode = mode
        self.settings = settings
        let initial = CTBoardState.initial()
        self.boardState = initial
        self.positionCounts = [initial.positionKey: 1]
        self.redRemainingSeconds = settings.timeControl.initialSeconds
        self.blackRemainingSeconds = settings.timeControl.initialSeconds
    }

    deinit {
        aiTask?.cancel()
        hintTask?.cancel()
        clockTask?.cancel()
        bannerTask?.cancel()
        fxTask?.cancel()
    }

    var canUndo: Bool {
        guard hasStarted, !isAIThinking, movingPieceId == nil, !boardState.isGameOver else { return false }
        if mode.isVsAI {
            return history.count >= 2 || (history.count == 1 && boardState.currentTurn == .black)
        }
        return !history.isEmpty
    }

    var isHumanInteractable: Bool {
        guard hasStarted, !boardState.isGameOver, !isAIThinking, movingPieceId == nil else { return false }
        if mode.isVsAI {
            return boardState.currentTurn == .red
        }
        return true
    }

    var currentTurnLabel: String {
        if !hasStarted { return "Sẵn sàng khai cuộc" }
        if let outcome = boardState.outcome {
            switch outcome {
            case let .checkmate(w): return "\(w.displayName) Chiếu Bí!"
            case let .stalemateLoss(w): return "\(w.displayName) thắng (Khốn bí)"
            case let .timeout(w): return "\(w.displayName) thắng (Hết giờ)"
            case let .resign(w): return "\(w.displayName) thắng (Đối thủ nhận thua)"
            case let .draw(reason): return "Hòa cờ • \(reason)"
            }
        }
        if mode.isVsAI {
            return boardState.currentTurn == .red ? "LƯỢT BẠN (QUÂN ĐỎ)" : "Lượt Máy (Quân Đen)..."
        } else {
            return boardState.currentTurn == .red ? "LƯỢT QUÂN ĐỎ" : "LƯỢT QUÂN ĐEN"
        }
    }

    func startMatch() {
        guard !hasStarted else { return }
        hasStarted = true
        CTSoundManager.shared.play(.move, volume: 0.78)
        CTHapticManager.shared.select()
        startClockIfNeeded()
    }

    func restartMatch() {
        stopAllTasks()
        let fresh = CTBoardState.initial()
        boardState = fresh
        positionCounts = [fresh.positionKey: 1]
        history = []
        moveNotations = []
        selectedCoord = nil
        legalTargetsForSelected = []
        suggestedMove = nil
        checkedSide = nil
        isAIThinking = false
        movingPieceId = nil
        landingRipple = nil
        captureBurst = nil
        checkSplash = nil
        boardShakeOffset = 0
        bannerAlert = nil
        redRemainingSeconds = settings.timeControl.initialSeconds
        blackRemainingSeconds = settings.timeControl.initialSeconds
        hasStarted = false
    }

    func stopAllActivity() {
        stopAllTasks()
        CTSoundManager.shared.stopVoices()
    }

    func tapIntersection(_ coord: CTCoord) {
        guard isHumanInteractable else { return }

        if let chosenMove = legalTargetsForSelected.first(where: { $0.to == coord }) {
            commitMove(chosenMove)
            return
        }

        if let piece = boardState.piece(at: coord), piece.side == boardState.currentTurn {
            if selectedCoord == coord {
                selectedCoord = nil
                legalTargetsForSelected = []
            } else {
                selectedCoord = coord
                legalTargetsForSelected = CTEngine.legalMoves(from: coord, in: boardState)
                CTSoundManager.shared.play(.select, volume: 0.72)
                CTHapticManager.shared.select()
            }
            return
        }

        selectedCoord = nil
        legalTargetsForSelected = []
    }

    func undoLastTurn() {
        guard canUndo else { return }
        hintTask?.cancel()
        fxTask?.cancel()
        suggestedMove = nil
        selectedCoord = nil
        legalTargetsForSelected = []
        landingRipple = nil
        captureBurst = nil
        checkSplash = nil

        let stepsBack = (mode.isVsAI && history.count >= 2 && boardState.currentTurn == .red) ? 2 : 1
        var targetSnap: CTHistorySnapshot?
        for _ in 0..<stepsBack {
            if let popped = history.popLast() {
                targetSnap = popped
                if !moveNotations.isEmpty {
                    moveNotations.removeLast()
                }
            }
        }
        guard let snap = targetSnap else { return }

        withAnimation(.easeInOut(duration: 0.28)) {
            boardState = snap.state
        }
        positionCounts = snap.positionCounts
        redRemainingSeconds = snap.redRemainingSeconds
        blackRemainingSeconds = snap.blackRemainingSeconds
        checkedSide = CTEngine.isInCheck(boardState.currentTurn, in: boardState) ? boardState.currentTurn : nil
        CTSoundManager.shared.play(.select, volume: 0.7)
        CTHapticManager.shared.select()
    }

    func requestHint() {
        guard isHumanInteractable else { return }
        hintTask?.cancel()
        let snapshot = boardState

        hintTask = Task { [weak self] in
            let hint = await Task.detached(priority: .userInitiated) {
                CTAI.suggestedMove(for: snapshot)
            }.value
            guard let self, !Task.isCancelled else { return }
            guard self.boardState == snapshot, let hint else { return }
            self.suggestedMove = hint
            self.selectedCoord = hint.from
            self.legalTargetsForSelected = CTEngine.legalMoves(from: hint.from, in: self.boardState)
            CTSoundManager.shared.play(.select, volume: 0.7)
            self.showBanner(
                title: "Gợi ý: \(hint.vietnameseNotation)",
                subtitle: "Chạm vòng vàng để đi theo gợi ý",
                isDanger: false
            )
        }
    }

    func resignCurrentTurn() {
        guard hasStarted, !boardState.isGameOver else { return }
        stopAllTasks()
        let loser: CTSide = mode.isVsAI ? .red : boardState.currentTurn
        var ended = boardState
        ended.outcome = .resign(winner: loser.opponent)
        boardState = ended
        CTSoundManager.shared.play(.defeat, volume: 0.85)
    }

    // MARK: - Animated Move Execution + Rich Capture & Check FX

    private func commitMove(_ move: CTMove) {
        hintTask?.cancel()
        fxTask?.cancel()
        suggestedMove = nil
        selectedCoord = nil
        legalTargetsForSelected = []

        history.append(CTHistorySnapshot(
            state: boardState,
            positionCounts: positionCounts,
            redRemainingSeconds: redRemainingSeconds,
            blackRemainingSeconds: blackRemainingSeconds,
            notation: move.vietnameseNotation
        ))

        let nextState = CTEngine.executeMove(move, on: boardState, positionCounts: positionCounts)
        let key = nextState.positionKey
        positionCounts[key, default: 0] += 1

        let notationPrefix = move.piece.side == .red ? "Đỏ" : "Đen"
        moveNotations.append("\(boardState.moveCount + 1). \(notationPrefix): \(move.vietnameseNotation)")

        // Pha 1: Nhấc quân cờ 3D & trượt mượt mà từ `from` -> `to` (0.32s)
        movingPieceId = move.piece.id
        withAnimation(.easeInOut(duration: 0.32)) {
            boardState = nextState
        }

        let opponentInCheck = !nextState.isGameOver && CTEngine.isInCheck(nextState.currentTurn, in: nextState)

        // Pha 2: Đúng khoảnh khắc quân cờ hạ xuống mặt bàn gỗ -> Sóng gỗ, Ăn quân, Chiếu tướng, Rung nhẹ & Âm thanh!
        fxTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 280_000_000)
            guard let self, !Task.isCancelled else { return }

            withAnimation(.spring(response: 0.18, dampingFraction: 0.72)) {
                self.movingPieceId = nil
            }

            // Sóng gỗ lan tỏa tại ô hạ quân
            let ripple = CTLandingRipple(coord: move.to, isCapture: move.captured != nil, side: move.piece.side)
            self.landingRipple = ripple

            // Hiệu ứng Ăn Quân cực đã mắt!
            if let cap = move.captured {
                let burstLabel = "ĂN \(cap.type.vietnameseUpperBadge)!"
                let burst = CTCaptureBurst(
                    coord: move.to,
                    capturedPiece: cap,
                    attackerSide: move.piece.side,
                    label: burstLabel
                )
                withAnimation(.spring(response: 0.25, dampingFraction: 0.65)) {
                    self.captureBurst = burst
                }
                if cap.type == .chariot || cap.type == .cannon || cap.type == .horse {
                    self.triggerBoardShake(intensity: 4.5)
                }
            }

            // Xử lý kết thúc ván hoặc Chiếu Tướng
            if let outcome = nextState.outcome {
                self.clockTask?.cancel()
                switch outcome {
                case let .checkmate(winner):
                    self.checkedSide = winner.opponent
                    if let gCoord = CTEngine.generalCoord(for: winner.opponent, in: nextState) {
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.68)) {
                            self.checkSplash = CTCheckSplash(targetGeneralCoord: gCoord, checkedSide: winner.opponent, isCheckmate: true)
                        }
                    }
                    self.triggerBoardShake(intensity: 6.0)
                    let playerWon = !self.mode.isVsAI || winner == .red
                    CTSoundManager.shared.play(playerWon ? .victory : .defeat, volume: 0.95)
                    CTSoundManager.shared.playVoice(.chieuBi, volume: 0.95)
                    CTHapticManager.shared.gameOver(won: playerWon)
                case let .stalemateLoss(winner), let .timeout(winner), let .resign(winner):
                    let playerWon = !self.mode.isVsAI || winner == .red
                    CTSoundManager.shared.play(playerWon ? .victory : .defeat, volume: 0.95)
                    CTHapticManager.shared.gameOver(won: playerWon)
                case .draw:
                    CTSoundManager.shared.play(.move, volume: 0.85)
                    CTSoundManager.shared.playVoice(.hoaCo, volume: 0.92)
                }
                return
            }

            self.checkedSide = opponentInCheck ? nextState.currentTurn : nil

            if opponentInCheck {
                CTSoundManager.shared.play(.check, volume: 0.96)
                CTSoundManager.shared.playVoice(.chieuTuong, volume: 0.95)
                CTHapticManager.shared.captureOrCheck()
                self.triggerBoardShake(intensity: 5.5)

                if let gCoord = CTEngine.generalCoord(for: nextState.currentTurn, in: nextState) {
                    withAnimation(.spring(response: 0.26, dampingFraction: 0.68)) {
                        self.checkSplash = CTCheckSplash(targetGeneralCoord: gCoord, checkedSide: nextState.currentTurn, isCheckmate: false)
                    }
                }
            } else if move.captured != nil {
                CTSoundManager.shared.play(.capture, volume: 0.94)
                CTHapticManager.shared.captureOrCheck()
            } else {
                CTSoundManager.shared.play(.move, volume: 0.92)
                CTHapticManager.shared.move()
            }

            // Nếu đang Đấu Máy và tới lượt Đen -> AI suy nghĩ mượt trên luồng nền
            if self.mode.isVsAI && nextState.currentTurn == .black {
                self.scheduleAIMove()
            }

            // Thu dọn sóng hạ quân / tia ăn quân / biểu ngữ Chiếu Tướng sau khi diễn hoạt xong
            try? await Task.sleep(nanoseconds: 950_000_000)
            guard !Task.isCancelled else { return }
            if self.landingRipple?.id == ripple.id {
                self.landingRipple = nil
            }
            if let b = self.captureBurst, b.coord == move.to {
                withAnimation(.easeOut(duration: 0.25)) {
                    self.captureBurst = nil
                }
            }
            if let s = self.checkSplash, !s.isCheckmate {
                withAnimation(.easeOut(duration: 0.28)) {
                    self.checkSplash = nil
                }
            }
        }
    }

    private func triggerBoardShake(intensity: CGFloat) {
        Task { [weak self] in
            let offsets: [CGFloat] = [-intensity, intensity * 0.8, -intensity * 0.5, intensity * 0.25, 0]
            for val in offsets {
                guard let self else { return }
                withAnimation(.linear(duration: 0.042)) {
                    self.boardShakeOffset = val
                }
                try? await Task.sleep(nanoseconds: 42_000_000)
            }
        }
    }

    private func scheduleAIMove() {
        aiTask?.cancel()
        isAIThinking = true
        let snapshot = boardState
        let diff = mode.aiDifficulty

        aiTask = Task { [weak self] in
            let start = Date()
            let chosen = await Task.detached(priority: .userInitiated) {
                CTAI.bestMove(for: snapshot, difficulty: diff)
            }.value
            let elapsed = Date().timeIntervalSince(start)
            if elapsed < 0.36 {
                let remainingNs = UInt64((0.36 - elapsed) * 1_000_000_000)
                try? await Task.sleep(nanoseconds: remainingNs)
            }
            guard let self, !Task.isCancelled else { return }
            self.isAIThinking = false
            guard self.boardState == snapshot, let chosen else { return }
            self.commitMove(chosen)
        }
    }

    private func startClockIfNeeded() {
        clockTask?.cancel()
        guard redRemainingSeconds != nil && blackRemainingSeconds != nil else { return }
        clockTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                guard let self, !Task.isCancelled else { return }
                guard self.hasStarted, !self.boardState.isGameOver else { return }
                if self.boardState.currentTurn == .red {
                    if let sec = self.redRemainingSeconds {
                        if sec <= 1 {
                            self.redRemainingSeconds = 0
                            var ended = self.boardState
                            ended.outcome = .timeout(winner: .black)
                            self.boardState = ended
                            CTSoundManager.shared.play(.defeat, volume: 0.9)
                            return
                        } else {
                            self.redRemainingSeconds = sec - 1
                        }
                    }
                } else {
                    if let sec = self.blackRemainingSeconds {
                        if sec <= 1 {
                            self.blackRemainingSeconds = 0
                            var ended = self.boardState
                            ended.outcome = .timeout(winner: .red)
                            self.boardState = ended
                            CTSoundManager.shared.play(.victory, volume: 0.9)
                            return
                        } else {
                            self.blackRemainingSeconds = sec - 1
                        }
                    }
                }
            }
        }
    }

    private func showBanner(title: String, subtitle: String, isDanger: Bool) {
        bannerTask?.cancel()
        withAnimation(.spring(response: 0.3, dampingFraction: 0.78)) {
            bannerAlert = CTBannerAlert(title: title, subtitle: subtitle, isDanger: isDanger)
        }
        bannerTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 1_750_000_000)
            if Task.isCancelled { return }
            withAnimation(.easeOut(duration: 0.22)) {
                self?.bannerAlert = nil
            }
        }
    }

    private func stopAllTasks() {
        aiTask?.cancel()
        aiTask = nil
        hintTask?.cancel()
        hintTask = nil
        clockTask?.cancel()
        clockTask = nil
        bannerTask?.cancel()
        bannerTask = nil
        fxTask?.cancel()
        fxTask = nil
    }
}
