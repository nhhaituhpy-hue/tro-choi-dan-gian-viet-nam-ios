import Combine
import Foundation
import SwiftUI

/// Các giai đoạn hoạt ảnh & điều khiển ván chơi Cờ Cá Ngựa.
enum CNTablePhase: Equatable {
    case readyToStart
    case waitingForRoll
    case rollingDice
    case choosingPiece
    case animatingMove
    case gameOver
}

/// Banner sự kiện nổi bật trên bàn cờ (Đá ngựa, Xuất chuồng, Về chuồng, Thêm lượt...).
struct CNEventBanner: Identifiable, Equatable {
    let id = UUID()
    let title: String
    let subtitle: String
    let accentColor: Color
}

/// Hiệu ứng tia sáng khi Đá ngựa hoặc Về chuồng tại một tọa độ trên lưới 15×15.
struct CNBoardBurst: Identifiable, Equatable {
    let id = UUID()
    let unitX: CGFloat
    let unitY: CGFloat
    let color: Color
    let label: String
}

/// ViewModel điều phối ván Cờ Cá Ngựa: tung xúc xắc, di chuyển từng bước mượt mà, AI 3 cấp độ & Chơi Chung 2–4 người.
@MainActor
final class CNViewModel: ObservableObject {
    @Published private(set) var mode: CNGameMode
    @Published private(set) var boardState: CNBoardState
    @Published private(set) var phase: CNTablePhase = .readyToStart

    @Published private(set) var diceValue: Int = 6
    @Published private(set) var diceRollSpinCount: Int = 0
    @Published private(set) var validMoves: [CNMove] = []

    /// Vị trí hiển thị tức thời của từng quân trong khi nhảy từng bước (key = `pieceId`).
    @Published private(set) var displayedPositions: [String: CNPiecePosition] = [:]
    /// Quân đang nhún nhảy giữa bước (tạo đường parabol tự nhiên).
    @Published private(set) var hoppingPieceId: String? = nil
    /// Quân vừa được chọn hoặc vừa di chuyển xong.
    @Published private(set) var highlightedPieceId: String? = nil

    @Published private(set) var statusBanner: String = "Sẵn sàng nhập cuộc!"
    @Published private(set) var eventBanner: CNEventBanner? = nil
    @Published private(set) var activeBurst: CNBoardBurst? = nil
    @Published private(set) var lastBonusTurnGranted: Bool = false

    private let settings: CNSettingsStore
    private var flowTask: Task<Void, Never>?
    private var bannerTask: Task<Void, Never>?

    init(mode: CNGameMode, settings: CNSettingsStore) {
        self.mode = mode
        self.settings = settings
        let initial = CNBoardState.initial(mode: mode)
        self.boardState = initial
        self.displayedPositions = Self.positionMap(from: initial)
        self.statusBanner = "Nhấn Bắt Đầu Ván để tung xúc xắc!"
    }

    deinit {
        flowTask?.cancel()
        bannerTask?.cancel()
    }

    var rules: CNRules {
        settings.rules
    }

    var currentPlayer: CNPlayerInfo {
        boardState.currentPlayer
    }

    var isHumanTurnToRoll: Bool {
        phase == .waitingForRoll && !currentPlayer.isAI && !boardState.isGameOver
    }

    var isHumanTurnToChoose: Bool {
        phase == .choosingPiece && !currentPlayer.isAI && !boardState.isGameOver
    }

    /// Bắt đầu ván mới sau khi bấm nút "Bắt Đầu Ván".
    func startMatch() {
        guard phase == .readyToStart else { return }
        CNSoundManager.shared.play(.deploy, volume: 0.7)
        CNHapticManager.shared.tap()
        phase = .waitingForRoll
        lastBonusTurnGranted = false
        updateTurnStatusText()
        scheduleAIIfNeeded()
    }

    /// Chơi lại ván mới hoàn toàn.
    func restartMatch() {
        cancelAllTasks()
        CNSoundManager.shared.stopVoices()
        let fresh = CNBoardState.initial(mode: mode)
        boardState = fresh
        displayedPositions = Self.positionMap(from: fresh)
        validMoves = []
        hoppingPieceId = nil
        highlightedPieceId = nil
        eventBanner = nil
        activeBurst = nil
        lastBonusTurnGranted = false
        diceValue = 6
        phase = .readyToStart
        statusBanner = "Nhấn Bắt Đầu Ván để tung xúc xắc!"
    }

    func stopAllActivity() {
        cancelAllTasks()
        CNSoundManager.shared.stopVoices()
    }

    /// Người chơi nhấn tung xúc xắc.
    func humanRollDice() {
        guard isHumanTurnToRoll else { return }
        performDiceRoll()
    }

    /// Người chơi chạm trực tiếp vào một quân ngựa đang phát sáng để đi.
    func humanSelectPiece(pieceId: String) {
        guard isHumanTurnToChoose else { return }
        guard let move = validMoves.first(where: { $0.pieceId == pieceId }) else { return }
        executeAnimatedMove(move)
    }

    /// Người chơi chạm vào ô đích đang phát sáng trên bàn cờ để đưa ngựa tới đó.
    func humanSelectMove(_ move: CNMove) {
        guard isHumanTurnToChoose, validMoves.contains(move) else { return }
        executeAnimatedMove(move)
    }

    /// Vị trí hiển thị hiện tại của 1 quân ngựa (ưu tiên tọa độ đang nhảy hoạt ảnh).
    func currentDisplayPosition(for piece: CNHorsePiece) -> CNPiecePosition {
        displayedPositions[piece.id] ?? piece.position
    }

    /// Kiểm tra xem quân có phải lựa chọn hợp lệ cho người chơi hiện tại hay không.
    func validMove(for pieceId: String) -> CNMove? {
        guard isHumanTurnToChoose else { return nil }
        return validMoves.first { $0.pieceId == pieceId }
    }

    // MARK: - Internal Game Flow

    private func performDiceRoll() {
        flowTask?.cancel()
        phase = .rollingDice
        validMoves = []
        highlightedPieceId = nil
        lastBonusTurnGranted = false

        let actor = currentPlayer
        statusBanner = "\(actor.name) đang tung xúc xắc..."
        CNSoundManager.shared.play(.diceRoll, volume: 0.9)
        CNHapticManager.shared.tap()

        let finalRoll = CNEngine.rollDie()

        flowTask = Task { [weak self] in
            guard let self else { return }

            // Hiệu ứng lắc xúc xắc 9 khung hình mượt mà (~0.56s)
            let tumbleFrames = 9
            for step in 0..<tumbleFrames {
                if Task.isCancelled { return }
                let previewFace = ((finalRoll + step * 2 + Int.random(in: 1...5)) % 6) + 1
                withAnimation(.easeOut(duration: 0.055)) {
                    self.diceValue = previewFace
                    self.diceRollSpinCount += 1
                }
                try? await Task.sleep(nanoseconds: 58_000_000)
            }
            if Task.isCancelled { return }

            withAnimation(.spring(response: 0.28, dampingFraction: 0.56)) {
                self.diceValue = finalRoll
                self.diceRollSpinCount += 1
            }
            CNHapticManager.shared.diceLand()

            let moves = CNEngine.validMoves(for: self.boardState, diceValue: finalRoll, rules: self.rules)
            self.validMoves = moves

            if moves.isEmpty {
                let isBonus = CNEngine.isDeployOrBonusRoll(finalRoll, rules: self.rules)
                self.statusBanner = isBonus
                    ? "\(actor.name) đổ \(finalRoll) — Chưa đi được nhưng được tung thêm lượt!"
                    : "\(actor.name) đổ \(finalRoll) — Không có nước đi hợp lệ"
                try? await Task.sleep(nanoseconds: 950_000_000)
                if Task.isCancelled { return }

                let passResult = CNEngine.passTurnAfterNoValidMoves(
                    on: self.boardState,
                    diceValue: finalRoll,
                    rules: self.rules
                )
                self.boardState = passResult.nextState
                self.lastBonusTurnGranted = passResult.grantedBonusTurn
                self.phase = .waitingForRoll
                self.updateTurnStatusText()
                self.scheduleAIIfNeeded()
                return
            }

            self.phase = .choosingPiece

            if actor.isAI {
                self.statusBanner = "\(actor.name) đổ \(finalRoll) — Đang chọn ngựa..."
                try? await Task.sleep(nanoseconds: 620_000_000)
                if Task.isCancelled { return }
                if let aiMove = CNAI.chooseMove(
                    for: self.boardState,
                    diceValue: finalRoll,
                    difficulty: self.mode.aiDifficulty,
                    rules: self.rules
                ) {
                    self.executeAnimatedMove(aiMove)
                }
            } else {
                let bonusHint = CNEngine.isDeployOrBonusRoll(finalRoll, rules: self.rules) ? " (Được tung thêm lượt!)" : ""
                self.statusBanner = "\(actor.name) đổ \(finalRoll)\(bonusHint) — Chạm quân ngựa sáng để đi!"
            }
        }
    }

    private func executeAnimatedMove(_ move: CNMove) {
        flowTask?.cancel()
        phase = .animatingMove
        validMoves = []
        highlightedPieceId = move.pieceId

        let result = CNEngine.executeMove(move, on: boardState, rules: rules)

        flowTask = Task { [weak self] in
            guard let self else { return }

            // Nhảy từng bước dọc theo `stepPath`
            let path = move.stepPath
            for (idx, pos) in path.enumerated() {
                if Task.isCancelled { return }
                let isLastStep = (idx == path.count - 1)

                withAnimation(.easeOut(duration: 0.11)) {
                    self.hoppingPieceId = move.pieceId
                }
                withAnimation(.spring(response: 0.22, dampingFraction: 0.78)) {
                    self.displayedPositions[move.pieceId] = pos
                }

                if case .deploy = move.kind {
                    CNSoundManager.shared.play(.deploy, volume: 0.86)
                    CNHapticManager.shared.diceLand()
                } else {
                    CNSoundManager.shared.play(.horseHop, volume: 0.78)
                    CNHapticManager.shared.hop()
                }

                try? await Task.sleep(nanoseconds: isLastStep ? 160_000_000 : 195_000_000)
                if Task.isCancelled { return }

                withAnimation(.easeIn(duration: 0.09)) {
                    self.hoppingPieceId = nil
                }
            }

            // Xử lý hiệu ứng ĐÁ NGỰA nếu đáp đúng ô quân địch!
            if let kicked = move.kickedPiece {
                let impactPoint = CNBoardGeometry.boardUnitPoint(
                    color: move.color,
                    horseIndex: move.horseIndex,
                    position: move.toPosition
                )
                CNSoundManager.shared.play(.kick, volume: 0.95)
                CNSoundManager.shared.playVoice(.daNgua, volume: 0.94)
                CNHapticManager.shared.kick()

                self.triggerBurst(
                    x: impactPoint.x,
                    y: impactPoint.y,
                    color: move.color.primaryColor,
                    label: "ĐÁ NGỰA!"
                )
                self.showEventBanner(
                    title: "ĐÁ NGỰA RỒI!",
                    subtitle: "Quân \(move.color.displayName) đá quân \(kicked.color.displayName) về chuồng!",
                    accent: move.color.primaryColor
                )

                withAnimation(.spring(response: 0.55, dampingFraction: 0.72)) {
                    self.displayedPositions[kicked.id] = .inStable
                }
                try? await Task.sleep(nanoseconds: 620_000_000)
                if Task.isCancelled { return }
            } else {
                // Thông báo đẹp cho Xuất chuồng hoặc Về chuồng bậc cao
                switch move.kind {
                case .deploy:
                    CNSoundManager.shared.playVoice(.xuatQuan, volume: 0.85)
                    self.showEventBanner(
                        title: "XUẤT CHUỒNG!",
                        subtitle: "Quân \(move.color.displayName) ra trận oai phong",
                        accent: move.color.primaryColor
                    )
                case let .enterHome(toStep):
                    let pt = CNBoardGeometry.boardUnitPoint(color: move.color, horseIndex: move.horseIndex, position: move.toPosition)
                    CNSoundManager.shared.play(.homeStep, volume: 0.9)
                    CNSoundManager.shared.playVoice(.veChuong, volume: 0.9)
                    self.triggerBurst(x: pt.x, y: pt.y, color: FolkTheme.warmGold, label: "BẬC \(toStep)!")
                    self.showEventBanner(
                        title: "VỀ CHUỒNG BẬC \(toStep)!",
                        subtitle: "Quân \(move.color.displayName) đã an toàn vào chuồng",
                        accent: move.color.primaryColor
                    )
                case let .climbHome(_, toStep):
                    let pt = CNBoardGeometry.boardUnitPoint(color: move.color, horseIndex: move.horseIndex, position: move.toPosition)
                    CNSoundManager.shared.play(.homeStep, volume: 0.85)
                    self.triggerBurst(x: pt.x, y: pt.y, color: FolkTheme.warmGold, label: "BẬC \(toStep)!")
                case .advanceTrack:
                    break
                }
            }

            // Đồng bộ trạng thái bàn cờ chính thức
            self.boardState = result.finalState
            self.displayedPositions = Self.positionMap(from: result.finalState)
            self.lastBonusTurnGranted = result.grantedBonusTurn

            if result.didWin {
                self.phase = .gameOver
                let winnerName = self.boardState.players.first(where: { $0.color == result.finalState.winner })?.name ?? move.color.displayName
                self.statusBanner = "\(winnerName) chiến thắng ván Cờ Cá Ngựa!"
                CNSoundManager.shared.play(.victory, volume: 0.95)
                CNSoundManager.shared.playVoice(.chienThang, volume: 0.95)
                CNHapticManager.shared.victory()
                return
            }

            try? await Task.sleep(nanoseconds: 320_000_000)
            if Task.isCancelled { return }

            self.phase = .waitingForRoll
            self.updateTurnStatusText()
            self.scheduleAIIfNeeded()
        }
    }

    private func scheduleAIIfNeeded() {
        guard phase == .waitingForRoll, currentPlayer.isAI, !boardState.isGameOver else { return }
        flowTask?.cancel()
        flowTask = Task { [weak self] in
            guard let self else { return }
            try? await Task.sleep(nanoseconds: 780_000_000)
            if Task.isCancelled { return }
            self.performDiceRoll()
        }
    }

    private func updateTurnStatusText() {
        let actor = currentPlayer
        if lastBonusTurnGranted {
            statusBanner = actor.isAI
                ? "\(actor.name) được tung thêm lượt!"
                : "LƯỢT BẠN! \(actor.name) được tung thêm lượt!"
        } else {
            statusBanner = actor.isAI
                ? "Đến lượt \(actor.name)..."
                : "LƯỢT CỦA \(actor.name.uppercased()) — Bấm Tung Xúc Xắc!"
        }
    }

    private func showEventBanner(title: String, subtitle: String, accent: Color) {
        bannerTask?.cancel()
        withAnimation(.spring(response: 0.34, dampingFraction: 0.78)) {
            eventBanner = CNEventBanner(title: title, subtitle: subtitle, accentColor: accent)
        }
        bannerTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 1_650_000_000)
            if Task.isCancelled { return }
            withAnimation(.easeOut(duration: 0.25)) {
                self?.eventBanner = nil
            }
        }
    }

    private func triggerBurst(x: CGFloat, y: CGFloat, color: Color, label: String) {
        let burst = CNBoardBurst(unitX: x, unitY: y, color: color, label: label)
        withAnimation(.spring(response: 0.3, dampingFraction: 0.65)) {
            activeBurst = burst
        }
        Task { [weak self] in
            try? await Task.sleep(nanoseconds: 1_050_000_000)
            if Task.isCancelled { return }
            if self?.activeBurst?.id == burst.id {
                withAnimation(.easeOut(duration: 0.22)) {
                    self?.activeBurst = nil
                }
            }
        }
    }

    private func cancelAllTasks() {
        flowTask?.cancel()
        flowTask = nil
        bannerTask?.cancel()
        bannerTask = nil
    }

    private static func positionMap(from state: CNBoardState) -> [String: CNPiecePosition] {
        var map: [String: CNPiecePosition] = [:]
        map.reserveCapacity(state.pieces.count)
        for p in state.pieces {
            map[p.id] = p.position
        }
        return map
    }
}
