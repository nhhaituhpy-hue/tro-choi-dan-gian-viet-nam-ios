import Foundation

/// Lõi xử lý luật Lô Tô Việt Nam (100% thuần túy, không phụ thuộc UI, dễ kiểm thử).
enum LTEngine {
    static let allNumbers: [Int] = Array(1...90)

    /// Khởi tạo một ván Lô Tô mới: phát ngẫu nhiên mỗi người 1 tờ giấy dò riêng & xáo trộn túi 90 con số.
    static func newMatch(
        mode: LTGameMode,
        roundNumber: Int = 1,
        existingWins: [Int: Int] = [:]
    ) -> LTMatchState {
        var rng = SystemRandomNumberGenerator()
        return newMatch(mode: mode, roundNumber: roundNumber, existingWins: existingWins, using: &rng)
    }

    /// Khởi tạo ván mới với `RandomNumberGenerator` tùy chọn (dùng cho unit tests).
    static func newMatch<R: RandomNumberGenerator>(
        mode: LTGameMode,
        roundNumber: Int = 1,
        existingWins: [Int: Int] = [:],
        using rng: inout R
    ) -> LTMatchState {
        let count = mode.playerCount
        let names = LTMatchState.defaultNames(for: mode)
        let colors = LTTicketColor.allCases.shuffled(using: &rng)
        var usedSerials = Set<Int>()

        var players: [LTPlayer] = []
        players.reserveCapacity(count)

        for idx in 0..<count {
            var serial = Int.random(in: 1...99, using: &rng)
            while usedSerials.contains(serial) {
                serial = (serial % 99) + 1
            }
            usedSerials.insert(serial)

            let color = colors[idx % colors.count]
            let ticket = LTTicketGenerator.generateTicket(color: color, serialNumber: serial, using: &rng)
            let isAI = mode.isVsAI && idx > 0
            players.append(
                LTPlayer(
                    id: idx,
                    name: names[idx],
                    isAI: isAI,
                    ticket: ticket,
                    markedNumbers: [],
                    wins: existingWins[idx] ?? 0
                )
            )
        }

        let bag = allNumbers.shuffled(using: &rng)
        return LTMatchState(
            mode: mode,
            roundNumber: roundNumber,
            players: players,
            remainingBag: bag,
            drawnNumbers: [],
            winners: []
        )
    }

    /// Bốc 1 con số tiếp theo từ túi 90 số.
    /// - Parameter autoMarkHuman: Nếu `true`, tự động đánh dấu (dò số) cho cả người chơi thật;
    ///   nếu `false` (chế độ tự tay dò trong Đấu Máy), chỉ tự động đánh dấu cho máy AI.
    static func drawNextNumber(
        state: inout LTMatchState,
        autoMarkHuman: Bool
    ) -> LTDrawOutcome? {
        guard !state.isFinished, !state.remainingBag.isEmpty else { return nil }

        let number = state.remainingBag.removeLast()
        state.drawnNumbers.append(number)
        let drawnSet = state.drawnSet

        var matchedIds: [Int] = []
        var newlyWaitingIds: [Int] = []
        var winners: [LTWinnerInfo] = []
        var humanReadyToClaim = false

        for idx in state.players.indices {
            let hadWaitingBefore = !state.players[idx].waitingKinhRows.isEmpty
            let hasNumber = state.players[idx].ticket.allNumbers.contains(number)
            if hasNumber {
                matchedIds.append(state.players[idx].id)
            }

            let shouldAutoMark = state.players[idx].isAI || autoMarkHuman
            if hasNumber && shouldAutoMark {
                state.players[idx].markedNumbers.insert(number)
            }

            let hasWaitingAfter = !state.players[idx].waitingKinhRows.isEmpty
            if !hadWaitingBefore && hasWaitingAfter {
                newlyWaitingIds.append(state.players[idx].id)
            }

            if shouldAutoMark, let winningRow = state.players[idx].kinhRows.first {
                winners.append(
                    LTWinnerInfo(
                        playerId: state.players[idx].id,
                        playerName: state.players[idx].name,
                        ticketColor: state.players[idx].ticket.color,
                        winningRowIndex: winningRow.rowIndex,
                        winningNumbers: winningRow.rowNumbers,
                        winningNumber: number
                    )
                )
            } else if !shouldAutoMark {
                // Trong chế độ dò tay, kiểm tra xem người chơi thật đã có hàng nào đủ 5/5 số đã gọi chưa
                if !state.players[idx].calledKinhRows(given: drawnSet).isEmpty {
                    humanReadyToClaim = true
                }
            }
        }

        if !winners.isEmpty {
            for w in winners {
                if let pIdx = state.players.firstIndex(where: { $0.id == w.playerId }) {
                    state.players[pIdx].wins += 1
                }
            }
            state.winners = winners
        }

        return LTDrawOutcome(
            drawnNumber: number,
            rhyme: LTRhymes.call(for: number),
            matchedPlayerIds: matchedIds,
            newlyWaitingPlayerIds: newlyWaitingIds,
            kinhWinners: winners,
            humanReadyToClaimKinh: humanReadyToClaim
        )
    }

    /// Người chơi chạm vào 1 ô số trên tờ giấy của mình để đặt hạt dò (chế độ dò tay).
    /// - Returns: `true` nếu số đó hợp lệ (đã được bốc và có trên tờ giấy) và vừa được đánh dấu mới.
    @discardableResult
    static func markNumber(
        _ number: Int,
        forPlayerId playerId: Int,
        in state: inout LTMatchState
    ) -> Bool {
        guard !state.isFinished else { return false }
        guard state.drawnSet.contains(number) else { return false }
        guard let idx = state.players.firstIndex(where: { $0.id == playerId }) else { return false }
        guard state.players[idx].ticket.allNumbers.contains(number) else { return false }

        let (inserted, _) = state.players[idx].markedNumbers.insert(number)
        return inserted
    }

    /// Tự động dò bù tất cả các số đã bốc còn sót trên tờ giấy của 1 người chơi (khi người chơi bật "Tự dò" giữa ván).
    static func syncAllDrawnNumbers(forPlayerId playerId: Int, in state: inout LTMatchState) -> LTWinnerInfo? {
        guard !state.isFinished else { return nil }
        guard let idx = state.players.firstIndex(where: { $0.id == playerId }) else { return nil }

        let intersection = state.players[idx].ticket.allNumbers.intersection(state.drawnSet)
        state.players[idx].markedNumbers.formUnion(intersection)

        if let winningRow = state.players[idx].kinhRows.first {
            let winNum = state.currentNumber ?? winningRow.rowNumbers.last ?? 0
            let winner = LTWinnerInfo(
                playerId: state.players[idx].id,
                playerName: state.players[idx].name,
                ticketColor: state.players[idx].ticket.color,
                winningRowIndex: winningRow.rowIndex,
                winningNumbers: winningRow.rowNumbers,
                winningNumber: winNum
            )
            state.players[idx].wins += 1
            state.winners = [winner]
            return winner
        }
        return nil
    }

    /// Kiểm tra và xác nhận người chơi bấm nút "HÔ KINH!" (chế độ tự tay dò).
    /// Tự động đánh dấu những số đã gọi nằm trên hàng thắng để tôn vinh rõ ràng.
    static func claimKinh(forPlayerId playerId: Int, in state: inout LTMatchState) -> LTWinnerInfo? {
        guard !state.isFinished else { return nil }
        guard let idx = state.players.firstIndex(where: { $0.id == playerId }) else { return nil }

        let drawnSet = state.drawnSet
        guard let validRow = state.players[idx].calledKinhRows(given: drawnSet).first else {
            return nil
        }

        // Đảm bảo cả 5 số trên hàng Kinh đều được đánh dấu rõ ràng
        for n in validRow.rowNumbers {
            state.players[idx].markedNumbers.insert(n)
        }

        let lastNum = state.drawnNumbers.last(where: { validRow.rowNumbers.contains($0) })
            ?? state.currentNumber
            ?? validRow.rowNumbers.last
            ?? 0

        let winner = LTWinnerInfo(
            playerId: state.players[idx].id,
            playerName: state.players[idx].name,
            ticketColor: state.players[idx].ticket.color,
            winningRowIndex: validRow.rowIndex,
            winningNumbers: validRow.rowNumbers,
            winningNumber: lastNum
        )

        state.players[idx].wins += 1
        state.winners = [winner]
        return winner
    }
}
