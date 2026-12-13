import Foundation

/// Trí tuệ nhân tạo cho Cờ Cá Ngựa theo 3 cấp độ: Tập Sự, Làng Xã, Cao Thủ.
/// Đánh giá toàn diện: chiến thắng tức thì, đá ngựa địch (ưu tiên đá ngựa chạy xa),
/// leo lên bậc chuồng cao, xuất chuồng mở rộng thế trận, và tránh vùng nguy hiểm 1...6 ô trước mặt đối thủ.
struct CNAI: Sendable {

    static func chooseMove(
        for state: CNBoardState,
        diceValue: Int,
        difficulty: CNAIDifficulty,
        rules: CNRules = .classicVietnamese
    ) -> CNMove? {
        let moves = CNEngine.validMoves(for: state, diceValue: diceValue, rules: rules)
        guard !moves.isEmpty else { return nil }
        if moves.count == 1 { return moves[0] }

        if difficulty == .easy {
            // Tập Sự: 35% chọn ngẫu nhiên, còn lại ưu tiên đơn giản
            var rng = SystemRandomNumberGenerator()
            if Double.random(in: 0...1, using: &rng) < 0.35 {
                return moves.randomElement(using: &rng)
            }
        }

        let scored: [(CNMove, Double)] = moves.map { move in
            let score = evaluateMove(move, on: state, difficulty: difficulty, rules: rules)
            return (move, score)
        }

        guard let maxScore = scored.map(\.1).max() else { return moves.first }
        let topMoves = scored.filter { $0.1 >= maxScore - 0.01 }.map(\.0)
        var rng = SystemRandomNumberGenerator()
        return topMoves.randomElement(using: &rng) ?? moves.first
    }

    private static func evaluateMove(
        _ move: CNMove,
        on state: CNBoardState,
        difficulty: CNAIDifficulty,
        rules: CNRules
    ) -> Double {
        let exec = CNEngine.executeMove(move, on: state, rules: rules)
        if exec.didWin {
            return 100_000.0
        }

        var score: Double = 0.0

        // 1. Giá trị cốt lõi theo loại nước đi
        switch move.kind {
        case .deploy:
            let onBoardCount = state.pieces(for: move.color).filter { !$0.position.isInStable }.count
            // Ưu tiên rất cao khi chưa có quân nào trên bàn hoặc ít quân
            score += onBoardCount == 0 ? 95.0 : (onBoardCount == 1 ? 65.0 : 42.0)

        case let .enterHome(toStep):
            // Về tới chuồng là an toàn tuyệt đối khỏi bị đá! Bậc càng cao điểm càng lớn.
            score += 90.0 + Double(toStep) * 14.0

        case let .climbHome(fromStep, toStep):
            // Leo bậc cao hơn trong chuồng để dọn chỗ cho các ngựa sau về 3-4-5-6
            let gain = toStep - fromStep
            score += 58.0 + Double(toStep) * 11.0 + Double(gain) * 6.0

        case let .advanceTrack(fromProgress, toProgress):
            score += Double(toProgress - fromProgress) * 4.2
            // Thưởng đậm khi áp sát hoặc chạm đúng cửa chuồng (progress == 55)
            if toProgress == 55 {
                score += 78.0
            } else if toProgress >= 48 {
                score += Double(toProgress - 45) * 4.5
            }
            // Nhẹ nhàng ưu tiên đẩy quân đã chạy xa về trước
            score += Double(fromProgress) * 0.45
        }

        // 2. Giá trị ĐÁ NGỰA ĐỊCH!
        if let kicked = move.kickedPiece {
            let enemyProgress = kicked.position.trackProgress ?? 0
            // Đá ngựa địch sắp về chuồng (progress cao) cực kỳ giá trị!
            score += 88.0 + Double(enemyProgress) * 2.1
        }

        // 3. Chiến thuật nâng cao (Mức Làng Xã & Cao Thủ): Đánh giá mức độ nguy hiểm bị địch đá!
        if difficulty != .easy {
            let riskWeight: Double = (difficulty == .hard) ? 1.0 : 0.45

            // Nếu vị trí cũ đang gặp nguy hiểm, thoát khỏi đó được cộng điểm
            if case let .onTrack(oldProgress) = move.fromPosition {
                let oldTrack = (move.color.startTrackIndex + oldProgress) % 56
                let oldDanger = threatCount(atTrackIndex: oldTrack, for: move.color, in: state)
                score += Double(oldDanger) * 24.0 * riskWeight
            }

            // Nếu vị trí mới dễ bị địch đá trong 1...6 bước tới -> trừ điểm
            if case let .onTrack(newProgress) = move.toPosition {
                let newTrack = (move.color.startTrackIndex + newProgress) % 56
                let newDanger = threatCount(atTrackIndex: newTrack, for: move.color, in: exec.finalState)
                // Ngựa chạy càng xa, bị đá càng đau!
                let lossFactor = 1.0 + Double(newProgress) / 38.0
                score -= Double(newDanger) * 26.0 * lossFactor * riskWeight

                // Nếu đứng ngay trên ô xuất quân của đối thủ vẫn còn ngựa trong chuồng -> rất dễ bị đá ra!
                for opp in state.players where opp.color != move.color {
                    if newTrack == opp.color.startTrackIndex {
                        let oppInStable = exec.finalState.pieces(for: opp.color).contains { $0.position.isInStable }
                        if oppInStable {
                            score -= 34.0 * riskWeight
                        }
                    }
                }
            }

            // Cao Thủ: thưởng điểm khi chặn mặt (đứng trước ngựa địch 1..5 ô để cản đường đối thủ về chuồng)
            if difficulty == .hard, case let .onTrack(newProgress) = move.toPosition {
                let newTrack = (move.color.startTrackIndex + newProgress) % 56
                if isBlockingCloseEnemy(atTrackIndex: newTrack, by: move.color, in: exec.finalState) {
                    score += 14.0
                }
            }
        }

        return score
    }

    /// Đếm số quân địch đang ở cách phía sau 1...6 ô (không bị cản đường) có khả năng đá quân tại `trackIndex`.
    private static func threatCount(atTrackIndex trackIndex: Int, for color: CNPlayerColor, in state: CNBoardState) -> Int {
        var threats = 0
        for enemy in state.pieces where enemy.color != color {
            guard let enemyTrack = enemy.globalTrackIndex,
                  let enemyProgress = enemy.position.trackProgress else { continue }
            let dist = (trackIndex - enemyTrack + 56) % 56
            guard (1...6).contains(dist), enemyProgress + dist <= 55 else { continue }

            // Kiểm tra giữa quân địch và mục tiêu có bị chặn không
            var blocked = false
            if dist > 1 {
                for step in 1..<dist {
                    let mid = (enemyTrack + step) % 56
                    if CNEngine.pieceAtTrackIndex(mid, in: state) != nil {
                        blocked = true
                        break
                    }
                }
            }
            if !blocked {
                threats += 1
            }
        }
        return threats
    }

    /// Kiểm tra xem đứng ở `trackIndex` có đang chặn trước ngựa địch sắp vào cửa chuồng hay không.
    private static func isBlockingCloseEnemy(atTrackIndex trackIndex: Int, by color: CNPlayerColor, in state: CNBoardState) -> Bool {
        for enemy in state.pieces where enemy.color != color {
            guard let enemyTrack = enemy.globalTrackIndex,
                  let enemyProgress = enemy.position.trackProgress,
                  enemyProgress >= 42 else { continue }
            let dist = (trackIndex - enemyTrack + 56) % 56
            if (2...5).contains(dist) && enemyProgress + dist <= 55 {
                return true
            }
        }
        return false
    }
}
