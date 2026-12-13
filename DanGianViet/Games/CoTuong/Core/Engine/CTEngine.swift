import Foundation

/// Bộ xử lý luật chơi Cờ Tướng Việt Nam chuẩn quốc tế (thuần hàm, bất biến, siêu nhanh cho AI Alpha-Beta).
/// Đầy đủ:
/// - Luật đi 7 quân (Tướng, Sĩ, Tượng cản mắt & không qua sông, Xe, Pháo ăn nhảy 1 ngòi, Mã cản chân, Tốt qua sông đi ngang).
/// - Luật Lộ Mặt Tướng (2 Tướng không được nhìn thẳng mặt nhau trên cùng 1 cột trống).
/// - Cấm tự để Tướng bị chiếu; phát hiện Chiếu Tướng, Chiếu Bí, Khốn Bí (hết nước đi = thua), Hòa 60 nước không ăn & Hòa tàn cuộc không đủ quân công sát.
struct CTEngine: Sendable {

    /// Tìm tọa độ quân Tướng của phe `side`.
    static func generalCoord(for side: CTSide, in state: CTBoardState) -> CTCoord? {
        let rowRange = (side == .red) ? 7...9 : 0...2
        for row in rowRange {
            for col in 3...5 {
                let idx = row * 9 + col
                if let p = state.grid[idx], p.side == side, p.type == .general {
                    return CTCoord(col: col, row: row)
                }
            }
        }
        return nil
    }

    /// Kiểm tra hai Tướng có đang "Lộ mặt" (đứng cùng cột và không có quân nào chắn giữa) hay không.
    static func areGeneralsFacing(in state: CTBoardState) -> Bool {
        guard let redG = generalCoord(for: .red, in: state),
              let blackG = generalCoord(for: .black, in: state),
              redG.col == blackG.col else {
            return false
        }
        let col = redG.col
        let minR = min(redG.row, blackG.row)
        let maxR = max(redG.row, blackG.row)
        if maxR - minR <= 1 { return true }
        for r in (minR + 1)..<maxR {
            if state.grid[r * 9 + col] != nil {
                return false
            }
        }
        return true
    }

    /// Kiểm tra phe `side` có đang bị Chiếu Tướng hay không (bao gồm kiểm tra Lộ Mặt Tướng).
    static func isInCheck(_ side: CTSide, in state: CTBoardState) -> Bool {
        guard let gCoord = generalCoord(for: side, in: state) else { return true }
        if areGeneralsFacing(in: state) { return true }

        let enemy = side.opponent
        let gCol = gCoord.col
        let gRow = gCoord.row

        // 1. Kiểm tra Xe & Pháo trên 4 tia thẳng từ Tướng
        let orthoDirs = [(0, -1), (0, 1), (-1, 0), (1, 0)]
        for (dc, dr) in orthoDirs {
            var c = gCol + dc
            var r = gRow + dr
            var screenCount = 0
            while c >= 0 && c < 9 && r >= 0 && r < 10 {
                if let p = state.grid[r * 9 + c] {
                    if screenCount == 0 {
                        if p.side == enemy && p.type == .chariot {
                            return true
                        }
                        screenCount = 1
                    } else {
                        if p.side == enemy && p.type == .cannon {
                            return true
                        }
                        break
                    }
                }
                c += dc
                r += dr
            }
        }

        // 2. Kiểm tra Mã địch tấn công Tướng (kiểm tra đúng chân cản của con Mã địch!)
        let horseChecks: [(dc: Int, dr: Int, legDC: Int, legDR: Int)] = [
            (-1, -2, -1, -1), (1, -2, 1, -1),
            (-1,  2, -1,  1), (1,  2, 1,  1),
            (-2, -1, -1, -1), (-2, 1, -1, 1),
            ( 2, -1,  1, -1), ( 2, 1,  1, 1)
        ]
        for hc in horseChecks {
            let hcCol = gCol + hc.dc
            let hcRow = gRow + hc.dr
            guard hcCol >= 0 && hcCol < 9 && hcRow >= 0 && hcRow < 10 else { continue }
            if let p = state.grid[hcRow * 9 + hcCol], p.side == enemy, p.type == .horse {
                // Chân Mã nằm sát quân Mã theo chiều tiến về Tướng -> chính là (gCol + legDC, gRow + legDR)!
                let legCol = gCol + hc.legDC
                let legRow = gRow + hc.legDR
                if state.grid[legRow * 9 + legCol] == nil {
                    return true
                }
            }
        }

        // 3. Kiểm tra Tốt địch tấn công Tướng (phía trước mặt hoặc hai bên ngang sau khi qua sông)
        let soldierAttackFromRow = (side == .red) ? (gRow - 1) : (gRow + 1)
        if soldierAttackFromRow >= 0 && soldierAttackFromRow < 10 {
            if let p = state.grid[soldierAttackFromRow * 9 + gCol], p.side == enemy, p.type == .soldier {
                return true
            }
        }
        for dc in [-1, 1] {
            let sc = gCol + dc
            if sc >= 0 && sc < 9,
               let p = state.grid[gRow * 9 + sc],
               p.side == enemy,
               p.type == .soldier {
                // Tốt địch đứng trong Cửu cung nhà mình nghĩa là chắc chắn đã qua sông -> ăn ngang được!
                return true
            }
        }

        return false
    }

    /// Sinh danh sách nước đi giả hợp lệ (chưa lọc tự chiếu) của một quân tại `from`.
    static func pseudoLegalMoves(from: CTCoord, in state: CTBoardState) -> [CTMove] {
        guard let piece = state.piece(at: from) else { return [] }
        var moves: [CTMove] = []
        moves.reserveCapacity(14)

        let side = piece.side
        let c = from.col
        let r = from.row

        func tryAdd(col nc: Int, row nr: Int) {
            guard nc >= 0 && nc < 9 && nr >= 0 && nr < 10 else { return }
            let target = state.grid[nr * 9 + nc]
            if let target, target.side == side { return }
            moves.append(CTMove(from: from, to: CTCoord(col: nc, row: nr), piece: piece, captured: target))
        }

        switch piece.type {
        case .general:
            let rowMin = (side == .red) ? 7 : 0
            let rowMax = (side == .red) ? 9 : 2
            for (dc, dr) in [(0, -1), (0, 1), (-1, 0), (1, 0)] {
                let nc = c + dc
                let nr = r + dr
                if nc >= 3 && nc <= 5 && nr >= rowMin && nr <= rowMax {
                    tryAdd(col: nc, row: nr)
                }
            }

        case .advisor:
            let rowMin = (side == .red) ? 7 : 0
            let rowMax = (side == .red) ? 9 : 2
            for (dc, dr) in [(-1, -1), (1, -1), (-1, 1), (1, 1)] {
                let nc = c + dc
                let nr = r + dr
                if nc >= 3 && nc <= 5 && nr >= rowMin && nr <= rowMax {
                    tryAdd(col: nc, row: nr)
                }
            }

        case .elephant:
            let rowMin = (side == .red) ? 5 : 0
            let rowMax = (side == .red) ? 9 : 4
            for (dc, dr) in [(-2, -2), (2, -2), (-2, 2), (2, 2)] {
                let nc = c + dc
                let nr = r + dr
                guard nc >= 0 && nc < 9 && nr >= rowMin && nr <= rowMax else { continue }
                let eyeCol = c + dc / 2
                let eyeRow = r + dr / 2
                // Mắt Tượng phải trống
                if state.grid[eyeRow * 9 + eyeCol] == nil {
                    tryAdd(col: nc, row: nr)
                }
            }

        case .chariot:
            for (dc, dr) in [(0, -1), (0, 1), (-1, 0), (1, 0)] {
                var nc = c + dc
                var nr = r + dr
                while nc >= 0 && nc < 9 && nr >= 0 && nr < 10 {
                    if let occ = state.grid[nr * 9 + nc] {
                        if occ.side != side {
                            moves.append(CTMove(from: from, to: CTCoord(col: nc, row: nr), piece: piece, captured: occ))
                        }
                        break
                    } else {
                        moves.append(CTMove(from: from, to: CTCoord(col: nc, row: nr), piece: piece, captured: nil))
                    }
                    nc += dc
                    nr += dr
                }
            }

        case .cannon:
            for (dc, dr) in [(0, -1), (0, 1), (-1, 0), (1, 0)] {
                var nc = c + dc
                var nr = r + dr
                var jumpedScreen = false
                while nc >= 0 && nc < 9 && nr >= 0 && nr < 10 {
                    if let occ = state.grid[nr * 9 + nc] {
                        if !jumpedScreen {
                            jumpedScreen = true
                        } else {
                            if occ.side != side {
                                moves.append(CTMove(from: from, to: CTCoord(col: nc, row: nr), piece: piece, captured: occ))
                            }
                            break
                        }
                    } else if !jumpedScreen {
                        moves.append(CTMove(from: from, to: CTCoord(col: nc, row: nr), piece: piece, captured: nil))
                    }
                    nc += dc
                    nr += dr
                }
            }

        case .horse:
            let steps: [(dc: Int, dr: Int, legDC: Int, legDR: Int)] = [
                (-1, -2,  0, -1), (1, -2, 0, -1),
                (-1,  2,  0,  1), (1,  2, 0,  1),
                (-2, -1, -1,  0), (-2, 1, -1, 0),
                ( 2, -1,  1,  0), ( 2, 1,  1, 0)
            ]
            for s in steps {
                let nc = c + s.dc
                let nr = r + s.dr
                guard nc >= 0 && nc < 9 && nr >= 0 && nr < 10 else { continue }
                let legCol = c + s.legDC
                let legRow = r + s.legDR
                // Chân Mã phải trống (không bị cản mã)
                if state.grid[legRow * 9 + legCol] == nil {
                    tryAdd(col: nc, row: nr)
                }
            }

        case .soldier:
            let forwardDR = (side == .red) ? -1 : 1
            tryAdd(col: c, row: r + forwardDR)
            let hasCrossedRiver = (side == .red) ? (r <= 4) : (r >= 5)
            if hasCrossedRiver {
                tryAdd(col: c - 1, row: r)
                tryAdd(col: c + 1, row: r)
            }
        }

        return moves
    }

    /// Thực hiện nước đi thô (không kiểm tra kết thúc ván, dùng siêu nhanh trong vòng lặp AI).
    static func applyMoveFast(_ move: CTMove, on state: CTBoardState) -> CTBoardState {
        var next = state
        next.grid[move.from.flatIndex] = nil
        next.grid[move.to.flatIndex] = move.piece
        next.currentTurn = state.currentTurn.opponent
        next.moveCount += 1
        next.lastMove = move
        if let cap = move.captured {
            next.halfMoveClock = 0
            if move.piece.side == .red {
                next.capturedByRed.append(cap)
            } else {
                next.capturedByBlack.append(cap)
            }
        } else {
            next.halfMoveClock += 1
        }
        return next
    }

    /// Tất cả nước đi hợp lệ của một quân cụ thể (đã loại bỏ nước tự chiếu / lộ mặt Tướng).
    static func legalMoves(from coord: CTCoord, in state: CTBoardState) -> [CTMove] {
        guard !state.isGameOver,
              let piece = state.piece(at: coord),
              piece.side == state.currentTurn else {
            return []
        }
        return pseudoLegalMoves(from: coord, in: state).filter { move in
            let after = applyMoveFast(move, on: state)
            return !isInCheck(piece.side, in: after)
        }
    }

    /// Toàn bộ nước đi hợp lệ của phe đang tới lượt.
    static func allLegalMoves(for side: CTSide, in state: CTBoardState) -> [CTMove] {
        var result: [CTMove] = []
        result.reserveCapacity(42)
        for idx in 0..<90 {
            guard let p = state.grid[idx], p.side == side else { continue }
            let coord = CTCoord.fromFlatIndex(idx)
            for move in pseudoLegalMoves(from: coord, in: state) {
                let after = applyMoveFast(move, on: state)
                if !isInCheck(side, in: after) {
                    result.append(move)
                }
            }
        }
        return result
    }

    /// Kiểm tra cả hai bên đều không còn quân công sát (chỉ còn Tướng, Sĩ, Tượng).
    static func hasInsufficientMaterial(in state: CTBoardState) -> Bool {
        for p in state.grid {
            guard let p else { continue }
            switch p.type {
            case .chariot, .cannon, .horse, .soldier:
                return false
            case .general, .advisor, .elephant:
                continue
            }
        }
        return true
    }

    /// Thực thi nước đi đầy đủ và đánh giá trạng thái Chiếu Bí / Khốn Bí / Hòa cờ.
    static func executeMove(
        _ move: CTMove,
        on state: CTBoardState,
        positionCounts: [String: Int] = [:]
    ) -> CTBoardState {
        var next = applyMoveFast(move, on: state)
        let defender = next.currentTurn
        let attacker = move.piece.side

        let defenderMoves = allLegalMoves(for: defender, in: next)
        if defenderMoves.isEmpty {
            if isInCheck(defender, in: next) {
                next.outcome = .checkmate(winner: attacker)
            } else {
                next.outcome = .stalemateLoss(winner: attacker)
            }
            return next
        }

        if hasInsufficientMaterial(in: next) {
            next.outcome = .draw(reason: "Cả hai bên không còn quân công sát")
            return next
        }

        if next.halfMoveClock >= 120 {
            next.outcome = .draw(reason: "60 nước liên tiếp không ăn quân")
            return next
        }

        let key = next.positionKey
        let seenCount = (positionCounts[key] ?? 0) + 1
        if seenCount >= 3 {
            next.outcome = .draw(reason: "Lặp lại thế cờ 3 lần")
        }

        return next
    }
}
