import Foundation

/// Trí tuệ nhân tạo Cờ Tướng sử dụng Negamax + Cắt tỉa Alpha-Beta + Tìm kiếm Tĩnh (Quiescence Search)
/// + Sắp xếp nước đi MVV-LVA + Bảng giá trị vị trí (Piece-Square Tables) cổ điển cho 7 loại quân.
struct CTAI: Sendable {

    private static let infinity = 100_000
    private static let checkmateScore = 50_000

    /// Tìm nước đi tốt nhất cho phe đang tới lượt (`state.currentTurn`).
    static func bestMove(for state: CTBoardState, difficulty: CTAIDifficulty) -> CTMove? {
        let side = state.currentTurn
        let moves = orderedMoves(CTEngine.allLegalMoves(for: side, in: state))
        guard !moves.isEmpty else { return nil }
        if moves.count == 1 { return moves[0] }

        // Tập Sự: thêm chút tự nhiên ở khai cuộc để người mới dễ thở
        if difficulty == .easy {
            var rng = SystemRandomNumberGenerator()
            if Double.random(in: 0...1, using: &rng) < 0.22 {
                return moves.prefix(min(5, moves.count)).randomElement(using: &rng)
            }
        }

        let depth = difficulty.searchDepth
        var bestScore = -infinity
        var bestCandidates: [CTMove] = []
        var alpha = -infinity
        let beta = infinity

        for move in moves {
            let child = CTEngine.applyMoveFast(move, on: state)
            let score = -negamax(
                state: child,
                depth: depth - 1,
                alpha: -beta,
                beta: -alpha,
                ply: 1
            )

            if score > bestScore {
                bestScore = score
                bestCandidates = [move]
                if score > alpha {
                    alpha = score
                }
            } else if score == bestScore && score < checkmateScore - 100 {
                bestCandidates.append(move)
            }
        }

        var rng = SystemRandomNumberGenerator()
        return bestCandidates.randomElement(using: &rng) ?? moves.first
    }

    /// Gợi ý nước đi hay cho người chơi (dùng cấp độ Làng Xã để phản hồi tức thì).
    static func suggestedMove(for state: CTBoardState) -> CTMove? {
        bestMove(for: state, difficulty: .medium)
    }

    // MARK: - Negamax + Alpha-Beta + Quiescence

    private static func negamax(
        state: CTBoardState,
        depth: Int,
        alpha: Int,
        beta: Int,
        ply: Int
    ) -> Int {
        if depth <= 0 {
            return quiescence(state: state, alpha: alpha, beta: beta, qDepth: 3)
        }

        let side = state.currentTurn
        let moves = orderedMoves(CTEngine.allLegalMoves(for: side, in: state))

        // Hết nước đi (cả Chiếu Bí lẫn Khốn Bí trong Cờ Tướng đều là THUA!)
        if moves.isEmpty {
            return -checkmateScore + ply
        }

        var alpha = alpha
        var best = -infinity

        for move in moves {
            let child = CTEngine.applyMoveFast(move, on: state)
            let score = -negamax(
                state: child,
                depth: depth - 1,
                alpha: -beta,
                beta: -alpha,
                ply: ply + 1
            )
            if score > best { best = score }
            if score > alpha { alpha = score }
            if alpha >= beta { break }
        }
        return best
    }

    /// Tìm kiếm Tĩnh chuẩn Fail-Soft (chỉ xét tiếp nước ăn quân ở nút lá; trả về `standPat`/`score` thay vì `beta`
    /// để không bao giờ làm sai lệch so sánh điểm ở gốc!).
    private static func quiescence(state: CTBoardState, alpha: Int, beta: Int, qDepth: Int) -> Int {
        let standPat = evaluate(state: state, perspective: state.currentTurn)
        if qDepth <= 0 { return standPat }
        if standPat >= beta { return standPat }

        var best = standPat
        var alpha = max(alpha, standPat)
        let captures = orderedMoves(
            CTEngine.allLegalMoves(for: state.currentTurn, in: state).filter { $0.captured != nil }
        )

        for move in captures {
            let child = CTEngine.applyMoveFast(move, on: state)
            let score = -quiescence(state: child, alpha: -beta, beta: -alpha, qDepth: qDepth - 1)
            if score > best { best = score }
            if score >= beta { return best }
            if score > alpha { alpha = score }
        }
        return best
    }

    /// Sắp xếp nước đi MVV-LVA (ưu tiên ăn quân giá trị cao bằng quân giá trị thấp, và tiến quân trung lộ).
    private static func orderedMoves(_ moves: [CTMove]) -> [CTMove] {
        moves.sorted { a, b in
            movePriority(a) > movePriority(b)
        }
    }

    private static func movePriority(_ move: CTMove) -> Int {
        var p = 0
        if let cap = move.captured {
            p += 10_000 + cap.type.baseValue * 10 - move.piece.type.baseValue
        }
        // Ưu tiên pháo trung lộ (Pháo đầu) và xe/mã linh hoạt
        if move.piece.type == .cannon && move.to.col == 4 {
            p += 45
        }
        if move.piece.type == .chariot || move.piece.type == .horse {
            p += 20
        }
        return p
    }

    // MARK: - Evaluation (Material + Classic Xiangqi Positional Tables)

    static func evaluate(state: CTBoardState, perspective: CTSide) -> Int {
        var redScore = 0
        var blackScore = 0

        for idx in 0..<90 {
            guard let piece = state.grid[idx] else { continue }
            let col = idx % 9
            let row = idx / 9
            // Quy đổi hàng về góc nhìn của quân Đỏ (row 9 = đáy nhà mình, row 0 = đáy nhà địch)
            let relRow = (piece.side == .red) ? row : (9 - row)
            let val = piece.type.baseValue + positionalBonus(type: piece.type, col: col, relRow: relRow)
            if piece.side == .red {
                redScore += val
            } else {
                blackScore += val
            }
        }

        let diff = redScore - blackScore
        return (perspective == .red) ? diff : -diff
    }

    private static func positionalBonus(type: CTPieceType, col: Int, relRow: Int) -> Int {
        let centerDist = abs(col - 4) // 0 ở trung lộ (cột 5), 4 ở biên
        switch type {
        case .general:
            // Tướng an toàn ở đáy cung (relRow == 9) và trục giữa
            return (relRow == 9 ? 16 : (relRow == 8 ? 6 : -8)) + (col == 4 ? 10 : 0)

        case .advisor:
            // Sĩ trung tâm (4, 8) bảo vệ Cửu cung cực chắc
            return (col == 4 && relRow == 8) ? 20 : 6

        case .elephant:
            // Tượng trung tâm (4, 7) liên kết tốt
            return (col == 4 && relRow == 7) ? 18 : 5

        case .chariot:
            // Xe kiểm soát tuyến tuần hà (relRow 5, 6), tuyến chốt địch (relRow 3) & trung lộ
            var b = (4 - centerDist) * 7
            if relRow <= 4 { b += 26 }
            else if relRow <= 6 { b += 16 }
            else if relRow == 9 && (col == 0 || col == 8) { b -= 18 } // Xe nằm góc chưa xuất động
            return b

        case .cannon:
            // Pháo đầu (trung lộ cột 4) & pháo tuyến hà rất uy lực
            var b = (col == 4) ? 28 : (4 - centerDist) * 5
            if relRow == 7 || relRow == 5 { b += 14 }
            if relRow <= 3 { b += 18 }
            return b

        case .horse:
            // Mã tránh biên (cột 0, 8), thích tuyến hà và áp sát cửu cung địch
            var b = (col == 0 || col == 8) ? -16 : (4 - centerDist) * 8
            if relRow <= 4 { b += 28 }
            else if relRow <= 6 { b += 16 }
            else if relRow == 9 { b -= 10 }
            return b

        case .soldier:
            // Tốt qua sông (relRow <= 4) tăng giá trị mạnh mẽ, áp sát cửu cung cực nguy hiểm!
            if relRow >= 5 {
                return (relRow == 5) ? 12 : 0
            } else {
                let advanceBonus = (5 - relRow) * 26
                let centerBonus = (4 - centerDist) * 10
                return 65 + advanceBonus + centerBonus
            }
        }
    }
}
