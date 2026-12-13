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

/// Banner sự kiện nổi bật giữa bàn cờ (Chiếu Tướng, Gợi Ý, Đi Lại...).
struct CTBannerAlert: Identifiable, Equatable {
    let id = UUID()
    let title: String
    let subtitle: String
    let isDanger: Bool
}

/// ViewModel điều phối toàn bộ ván Cờ Tướng: Đấu Máy (AI chạy nền mượt 60fps), 2 Người Chơi Chung, Undo, Gợi Ý & Đồng Hồ tùy chọn.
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
    }

    var canUndo: Bool {
        guard hasStarted, !isAIThinking, !boardState.isGameOver else { return false }
        if mode.isVsAI {
            return history.count >= 2 || (history.count == 1 && boardState.currentTurn == .black)
        }
        return !history.isEmpty
    }

    var isHumanInteractable: Bool {
        guard hasStarted, !boardState.isGameOver, !isAIThinking else { return false }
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

    /// Bắt đầu ván đấu.
    func startMatch() {
        guard !hasStarted else { return }
        hasStarted = true
        CTSoundManager.shared.play(.move, volume: 0.75)
        CTHapticManager.shared.select()
        startClockIfNeeded()
    }

    /// Chơi lại ván mới hoàn toàn.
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
        bannerAlert = nil
        redRemainingSeconds = settings.timeControl.initialSeconds
        blackRemainingSeconds = settings.timeControl.initialSeconds
        hasStarted = false
    }

    func stopAllActivity() {
        stopAllTasks()
        CTSoundManager.shared.stopVoices()
    }

    /// Chạm vào một giao điểm `(col, row)` trên bàn Cờ Tướng.
    func tapIntersection(_ coord: CTCoord) {
        guard isHumanInteractable else { return }

        // 1. Nếu đang chọn 1 quân và chạm vào 1 ô đích hợp lệ -> Thực hiện nước đi ngay!
        if let chosenMove = legalTargetsForSelected.first(where: { $0.to == coord }) {
            commitMove(chosenMove)
            return
        }

        // 2. Nếu chạm vào quân cùng phe đang tới lượt -> Chọn quân đó và hiển thị nước đi hợp lệ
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

        // 3. Chạm ra ngoài -> Hủy chọn
        selectedCoord = nil
        legalTargetsForSelected = []
    }

    /// Đi lại nước vừa đi (Undo).
    func undoLastTurn() {
        guard canUndo else { return }
        hintTask?.cancel()
        suggestedMove = nil
        selectedCoord = nil
        legalTargetsForSelected = []

        // Trong chế độ Đấu Máy, lùi 2 nửa nước (cả nước máy lẫn nước bạn) để về đúng lượt bạn!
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

        withAnimation(.easeInOut(duration: 0.22)) {
            boardState = snap.state
        }
        positionCounts = snap.positionCounts
        redRemainingSeconds = snap.redRemainingSeconds
        blackRemainingSeconds = snap.blackRemainingSeconds
        checkedSide = CTEngine.isInCheck(boardState.currentTurn, in: boardState) ? boardState.currentTurn : nil
        CTSoundManager.shared.play(.select, volume: 0.7)
        CTHapticManager.shared.select()
    }

    /// Gợi ý một nước đi hay cho người chơi hiện tại (chạy nền không giật giao diện).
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
                subtitle: "Chạm ô sáng để đi theo gợi ý",
                isDanger: false
            )
        }
    }

    /// Nhận thua ván hiện tại.
    func resignCurrentTurn() {
        guard hasStarted, !boardState.isGameOver else { return }
        stopAllTasks()
        let loser: CTSide = mode.isVsAI ? .red : boardState.currentTurn
        var ended = boardState
        ended.outcome = .resign(winner: loser.opponent)
        boardState = ended
        CTSoundManager.shared.play(.defeat, volume: 0.85)
    }

    // MARK: - Internal Move & AI Flow

    private func commitMove(_ move: CTMove) {
        hintTask?.cancel()
        suggestedMove = nil
        selectedCoord = nil
        legalTargetsForSelected = []

        // Lưu snapshot trước nước đi cho Undo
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

        withAnimation(.spring(response: 0.24, dampingFraction: 0.82)) {
            boardState = nextState
        }

        // Kiểm tra Chiếu Tướng / Kết thúc ván + âm thanh gỗ chân thực
        if let outcome = nextState.outcome {
            clockTask?.cancel()
            checkedSide = nil
            switch outcome {
            case let .checkmate(winner):
                checkedSide = winner.opponent
                let playerWon = !mode.isVsAI || winner == .red
                CTSoundManager.shared.play(playerWon ? .victory : .defeat, volume: 0.95)
                CTSoundManager.shared.playVoice(.chieuBi, volume: 0.95)
                CTHapticManager.shared.gameOver(won: playerWon)
            case let .stalemateLoss(winner), let .timeout(winner), let .resign(winner):
                let playerWon = !mode.isVsAI || winner == .red
                CTSoundManager.shared.play(playerWon ? .victory : .defeat, volume: 0.95)
                CTHapticManager.shared.gameOver(won: playerWon)
            case .draw:
                CTSoundManager.shared.play(.move, volume: 0.85)
                CTSoundManager.shared.playVoice(.hoaCo, volume: 0.92)
            }
            return
        }

        let opponentInCheck = CTEngine.isInCheck(nextState.currentTurn, in: nextState)
        checkedSide = opponentInCheck ? nextState.currentTurn : nil

        if opponentInCheck {
            CTSoundManager.shared.play(.check, volume: 0.95)
            CTSoundManager.shared.playVoice(.chieuTuong, volume: 0.94)
            CTHapticManager.shared.captureOrCheck()
            showBanner(
                title: "CHIẾU TƯỚNG!",
                subtitle: "\(nextState.currentTurn.displayName) đang bị chiếu — phải hóa giải ngay",
                isDanger: true
            )
        } else if move.captured != nil {
            CTSoundManager.shared.play(.capture, volume: 0.92)
            CTHapticManager.shared.captureOrCheck()
        } else {
            CTSoundManager.shared.play(.move, volume: 0.90)
            CTHapticManager.shared.move()
        }

        // Nếu đang Đấu Máy và tới lượt Đen -> AI suy nghĩ trên luồng nền
        if mode.isVsAI && nextState.currentTurn == .black {
            scheduleAIMove()
        }
    }

    private func scheduleAIMove() {
        aiTask?.cancel()
        isAIThinking = true
        let snapshot = boardState
        let diff = mode.aiDifficulty

        aiTask = Task { [weak self] in
            // Nghỉ nhẹ 260ms để người chơi kịp nhìn nước đi của mình trước khi máy phản đòn
            let start = Date()
            let chosen = await Task.detached(priority: .userInitiated) {
                CTAI.bestMove(for: snapshot, difficulty: diff)
            }.value
            let elapsed = Date().timeIntervalSince(start)
            if elapsed < 0.32 {
                let remainingNs = UInt64((0.32 - elapsed) * 1_000_000_000)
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
    }
}
