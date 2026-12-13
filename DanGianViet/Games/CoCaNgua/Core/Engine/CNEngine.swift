import Foundation

/// Bộ xử lý luật chơi Cờ Cá Ngựa cổ điển Việt Nam (thuần hàm, bất biến, tất định).
/// Luật chuẩn:
/// - 1 viên xúc xắc (1...6) dùng CSPRNG (`SystemRandomNumberGenerator`).
/// - Đổ 1 hoặc 6 được xuất chuồng và tung thêm lượt.
/// - Không được nhảy qua đầu ngựa cản (kể cả ngựa mình lẫn ngựa địch).
/// - Đáp đúng ô ngựa địch trên đường vòng sẽ ĐÁ NGỰA đó về chuồng.
/// - Phải dừng đúng cửa chuồng (ô thứ 55), sau đó đổ đúng số bậc trống 1...6 để leo vào chuồng (không nhảy qua ngựa mình).
/// - Thắng ván khi 4 quân chiếm đủ 4 bậc cao nhất 3-4-5-6 (chuẩn cổ điển VN).
struct CNEngine: Sendable {

    /// Tung 1 viên xúc xắc công bằng bằng CSPRNG của hệ điều hành iOS.
    static func rollDie() -> Int {
        var rng = SystemRandomNumberGenerator()
        return Int.random(in: 1...6, using: &rng)
    }

    /// Xác định số xúc xắc có được phép xuất chuồng & tung thêm lượt hay không.
    static func isDeployOrBonusRoll(_ diceValue: Int, rules: CNRules = .classicVietnamese) -> Bool {
        if rules.deployOnOneOrSix {
            return diceValue == 1 || diceValue == 6
        }
        return diceValue == 6
    }

    /// Tìm quân đang đứng ở một ô đường vòng tuyệt đối `0...55` (nếu có).
    static func pieceAtTrackIndex(_ trackIndex: Int, in state: CNBoardState) -> CNHorsePiece? {
        let normalized = ((trackIndex % 56) + 56) % 56
        return state.pieces.first { $0.globalTrackIndex == normalized }
    }

    /// Tìm quân cùng màu đang đứng ở một bậc trong chuồng (`1...6`) (nếu có).
    static func pieceAtHomeStep(_ step: Int, color: CNPlayerColor, in state: CNBoardState) -> CNHorsePiece? {
        state.pieces.first {
            $0.color == color && $0.position == .inHome(step: step)
        }
    }

    /// Liệt kê toàn bộ nước đi hợp lệ cho người chơi đang tới lượt với kết quả xúc xắc `diceValue`.
    static func validMoves(
        for state: CNBoardState,
        diceValue: Int,
        rules: CNRules = .classicVietnamese
    ) -> [CNMove] {
        guard !state.isGameOver, (1...6).contains(diceValue) else { return [] }
        let color = state.currentColor
        let myPieces = state.pieces(for: color)
        var moves: [CNMove] = []
        moves.reserveCapacity(4)

        let canDeploy = isDeployOrBonusRoll(diceValue, rules: rules)

        for piece in myPieces {
            switch piece.position {
            case .inStable:
                guard canDeploy else { continue }
                let spawnTrack = color.startTrackIndex
                if let occupant = pieceAtTrackIndex(spawnTrack, in: state) {
                    if occupant.color == color {
                        // Bị ngựa mình chặn ngay ô xuất chuồng -> không xuất thêm được
                        continue
                    } else {
                        // Đá ngựa địch đang chắn ngay ô xuất quân!
                        moves.append(CNMove(
                            pieceId: piece.id,
                            color: color,
                            horseIndex: piece.horseIndex,
                            diceValue: diceValue,
                            kind: .deploy,
                            fromPosition: .inStable,
                            toPosition: .onTrack(progress: 0),
                            kickedPiece: occupant,
                            stepPath: [.onTrack(progress: 0)]
                        ))
                    }
                } else {
                    moves.append(CNMove(
                        pieceId: piece.id,
                        color: color,
                        horseIndex: piece.horseIndex,
                        diceValue: diceValue,
                        kind: .deploy,
                        fromPosition: .inStable,
                        toPosition: .onTrack(progress: 0),
                        kickedPiece: nil,
                        stepPath: [.onTrack(progress: 0)]
                    ))
                }

            case let .onTrack(progress):
                if progress == 55 {
                    // Đang đứng đúng Cửa Chuồng -> đổ d (1...6) leo thẳng vào bậc d nếu các bậc 1...d đều trống!
                    let targetStep = diceValue
                    let blocked = (1...targetStep).contains { step in
                        pieceAtHomeStep(step, color: color, in: state) != nil
                    }
                    guard !blocked else { continue }

                    let path: [CNPiecePosition] = (1...targetStep).map { .inHome(step: $0) }
                    moves.append(CNMove(
                        pieceId: piece.id,
                        color: color,
                        horseIndex: piece.horseIndex,
                        diceValue: diceValue,
                        kind: .enterHome(toStep: targetStep),
                        fromPosition: .onTrack(progress: 55),
                        toPosition: .inHome(step: targetStep),
                        kickedPiece: nil,
                        stepPath: path
                    ))
                } else {
                    // Đang chạy trên đường vòng 0...54 -> không được vượt quá cửa chuồng (55)
                    let targetProgress = progress + diceValue
                    guard targetProgress <= 55 else { continue }

                    // Kiểm tra cản đường: mọi ô trung gian (progress+1 ..< targetProgress) phải hoàn toàn trống
                    var isBlocked = false
                    if targetProgress > progress + 1 {
                        for midProgress in (progress + 1)..<targetProgress {
                            let midTrack = (color.startTrackIndex + midProgress) % 56
                            if pieceAtTrackIndex(midTrack, in: state) != nil {
                                isBlocked = true
                                break
                            }
                        }
                    }
                    guard !isBlocked else { continue }

                    let targetTrack = (color.startTrackIndex + targetProgress) % 56
                    let occupant = pieceAtTrackIndex(targetTrack, in: state)
                    if let occupant = occupant, occupant.color == color {
                        // Không thể đáp chồng lên ngựa cùng màu
                        continue
                    }

                    let path: [CNPiecePosition] = ((progress + 1)...targetProgress).map { .onTrack(progress: $0) }
                    moves.append(CNMove(
                        pieceId: piece.id,
                        color: color,
                        horseIndex: piece.horseIndex,
                        diceValue: diceValue,
                        kind: .advanceTrack(fromProgress: progress, toProgress: targetProgress),
                        fromPosition: .onTrack(progress: progress),
                        toPosition: .onTrack(progress: targetProgress),
                        kickedPiece: occupant,
                        stepPath: path
                    ))
                }

            case let .inHome(currentStep):
                // Đã ở trong chuồng: đổ đúng số bậc cao hơn (`diceValue > currentStep`) và không bị ngựa mình cản!
                guard diceValue > currentStep else { continue }
                let targetStep = diceValue
                let blocked = ((currentStep + 1)...targetStep).contains { step in
                    pieceAtHomeStep(step, color: color, in: state) != nil
                }
                guard !blocked else { continue }

                let path: [CNPiecePosition] = ((currentStep + 1)...targetStep).map { .inHome(step: $0) }
                moves.append(CNMove(
                    pieceId: piece.id,
                    color: color,
                    horseIndex: piece.horseIndex,
                    diceValue: diceValue,
                    kind: .climbHome(fromStep: currentStep, toStep: targetStep),
                    fromPosition: .inHome(step: currentStep),
                    toPosition: .inHome(step: targetStep),
                    kickedPiece: nil,
                    stepPath: path
                ))
            }
        }

        return moves
    }

    /// Kiểm tra điều kiện chiến thắng của một màu.
    static func hasWon(color: CNPlayerColor, in state: CNBoardState, rules: CNRules = .classicVietnamese) -> Bool {
        let colorPieces = state.pieces(for: color)
        guard colorPieces.count == 4 else { return false }

        if rules.requireTopFourStepsToWin {
            let occupiedSteps = Set(colorPieces.compactMap { $0.position.homeStep })
            return occupiedSteps == Set([3, 4, 5, 6])
        } else {
            return colorPieces.allSatisfy { $0.position.homeStep != nil }
        }
    }

    /// Thực thi một nước đi hợp lệ và trả về trạng thái bàn cờ mới.
    static func executeMove(
        _ move: CNMove,
        on state: CNBoardState,
        rules: CNRules = .classicVietnamese
    ) -> CNMoveExecutionResult {
        var nextState = state

        // Đưa quân địch bị đá về chuồng (nếu có)
        if let kicked = move.kickedPiece,
           let kickedIdx = nextState.pieces.firstIndex(where: { $0.id == kicked.id }) {
            nextState.pieces[kickedIdx].position = .inStable
            nextState.kickCounts[move.color, default: 0] += 1
        }

        // Cập nhật vị trí quân vừa đi
        if let pieceIdx = nextState.pieces.firstIndex(where: { $0.id == move.pieceId }) {
            nextState.pieces[pieceIdx].position = move.toPosition
        }

        nextState.turnCount += 1

        // Kiểm tra chiến thắng
        if hasWon(color: move.color, in: nextState, rules: rules) {
            nextState.winner = move.color
            return CNMoveExecutionResult(
                move: move,
                finalState: nextState,
                didWin: true,
                grantedBonusTurn: false
            )
        }

        // Kiểm tra thưởng lượt khi đổ 1 hoặc 6
        let bonusTurn = isDeployOrBonusRoll(move.diceValue, rules: rules)
        if !bonusTurn, !nextState.players.isEmpty {
            nextState.currentTurnIndex = (nextState.currentTurnIndex + 1) % nextState.players.count
        }

        return CNMoveExecutionResult(
            move: move,
            finalState: nextState,
            didWin: false,
            grantedBonusTurn: bonusTurn
        )
    }

    /// Xử lý khi người chơi tung xúc xắc nhưng không có nước đi hợp lệ nào.
    /// Theo luật dân gian: nếu đổ 1 hoặc 6 vẫn được quyền tung lại thêm lượt; ngược lại chuyển lượt kế tiếp.
    static func passTurnAfterNoValidMoves(
        on state: CNBoardState,
        diceValue: Int,
        rules: CNRules = .classicVietnamese
    ) -> (nextState: CNBoardState, grantedBonusTurn: Bool) {
        var nextState = state
        nextState.turnCount += 1
        let bonusTurn = isDeployOrBonusRoll(diceValue, rules: rules)
        if !bonusTurn, !nextState.players.isEmpty {
            nextState.currentTurnIndex = (nextState.currentTurnIndex + 1) % nextState.players.count
        }
        return (nextState, bonusTurn)
    }
}
