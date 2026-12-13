import Foundation

/// Trí tuệ nhân tạo cho 3 đối thủ Máy (Tập sự / Làng quê / Trạng nguyên)
/// hiểu trọn vẹn toàn bộ luật Tiến Lên Miền Nam: cấm sảnh 3 lá (tối thiểu 4 lá), chặt heo,
/// tứ quý không chặt ngược 3 đôi thông, 4 đôi thông chặt đôi heo ngồi không và luật chống ép phe!
enum TienLenAI {

    /// Chọn nước đánh tối ưu (hoặc trả về `nil` nếu nên Bỏ lượt).
    static func chooseMove(
        for player: PlayerState,
        trick: TrickState,
        isFirstTurnOfRound1: Bool,
        minOpponentCards: Int,
        difficulty: TLAIDifficulty
    ) -> CardCombo? {
        let legalMoves = allLegalMoves(
            for: player,
            trick: trick,
            isFirstTurnOfRound1: isFirstTurnOfRound1
        )
        guard !legalMoves.isEmpty else { return nil }

        // Ưu tiên tuyệt đối: Đánh 1 phát hết sạch bài về đích ngay!
        if let winningMove = legalMoves.first(where: { $0.cards.count == player.hand.count }) {
            return winningMove
        }

        // Nếu đang mở vòng mới (không được bỏ lượt)
        if trick.isEmpty {
            return chooseLeadMove(
                legalMoves: legalMoves,
                hand: player.hand,
                minOpponentCards: minOpponentCards,
                difficulty: difficulty
            )
        }

        // Nếu đang theo vòng
        guard let target = trick.lastCombo else {
            return chooseLeadMove(
                legalMoves: legalMoves,
                hand: player.hand,
                minOpponentCards: minOpponentCards,
                difficulty: difficulty
            )
        }
        return chooseFollowMove(
            legalMoves: legalMoves,
            target: target,
            hand: player.hand,
            minOpponentCards: minOpponentCards,
            difficulty: difficulty
        )
    }

    /// Gợi ý nước đi tốt nhất cho người chơi thật khi bấm nút Gợi ý (Hint).
    static func suggestMoveForHuman(
        player: PlayerState,
        trick: TrickState,
        isFirstTurnOfRound1: Bool,
        minOpponentCards: Int
    ) -> CardCombo? {
        chooseMove(
            for: player,
            trick: trick,
            isFirstTurnOfRound1: isFirstTurnOfRound1,
            minOpponentCards: minOpponentCards,
            difficulty: .hard
        )
    }

    /// Liệt kê tất cả các nước đánh hợp lệ từ bộ bài hiện tại của người chơi.
    static func allLegalMoves(
        for player: PlayerState,
        trick: TrickState,
        isFirstTurnOfRound1: Bool
    ) -> [CardCombo] {
        let candidates = generateCandidateCombos(in: player.hand)
        return candidates.filter { combo in
            TienLenRules.validatePlay(
                combo: combo,
                over: trick,
                player: player,
                isFirstTurnOfRound1: isFirstTurnOfRound1
            ).isValid
        }
    }

    // MARK: - Sinh các tổ hợp bài hợp lệ từ tay (tối ưu hiệu năng, không duyệt mũ 2^13)

    static func generateCandidateCombos(in rawHand: [Card]) -> [CardCombo] {
        let hand = rawHand.sorted()
        var combos: [CardCombo] = []
        let byRank = Dictionary(grouping: hand, by: \.rank)

        // 1. Rác (1 lá)
        for card in hand {
            combos.append(CardCombo(kind: .single, cards: [card]))
        }

        // 2. Đôi, Sám cô, Tứ quý
        for rank in Rank.allCases {
            guard let group = byRank[rank]?.sorted() else { continue }
            if group.count >= 2 {
                // Đôi thấp nhất và đôi cao nhất (để linh hoạt chặn chất)
                combos.append(CardCombo(kind: .pair, cards: Array(group.prefix(2))))
                if group.count >= 3 {
                    let topPair = Array(group.suffix(2))
                    if topPair != Array(group.prefix(2)) {
                        combos.append(CardCombo(kind: .pair, cards: topPair))
                    }
                    combos.append(CardCombo(kind: .triple, cards: Array(group.prefix(3))))
                    if group.count == 4 {
                        combos.append(CardCombo(kind: .fourOfAKind, cards: group))
                    }
                }
            }
        }

        // 3. Sảnh tối thiểu 4 lá (KHÔNG sinh sảnh 3 lá, KHÔNG chứa 2)
        let nonTwoRanks = Rank.allCases.filter { $0 != .two }
        for start in 0..<nonTwoRanks.count {
            var runRanks: [Rank] = []
            for idx in start..<nonTwoRanks.count {
                let r = nonTwoRanks[idx]
                if byRank[r] != nil {
                    runRanks.append(r)
                    if runRanks.count >= 4 {
                        // Sảnh dùng lá chất nhỏ nhất ở các vị trí đầu, và 2 biến thể chất nhỏ/lớn ở lá cuối
                        var lowStraight: [Card] = []
                        for (pos, sr) in runRanks.enumerated() {
                            let g = (byRank[sr] ?? []).sorted()
                            lowStraight.append(g[0])
                            _ = pos
                        }
                        combos.append(CardCombo(kind: .straight(length: runRanks.count), cards: lowStraight))

                        if let lastRank = runRanks.last,
                           let lastGroup = byRank[lastRank]?.sorted(),
                           lastGroup.count > 1,
                           let topCard = lastGroup.last {
                            var highEndStraight = lowStraight
                            highEndStraight[highEndStraight.count - 1] = topCard
                            combos.append(CardCombo(kind: .straight(length: runRanks.count), cards: highEndStraight))
                        }
                    }
                } else {
                    break
                }
            }
        }

        // 4. 3 Đôi Thông & 4 Đôi Thông
        combos.append(contentsOf: TienLenRules.findThreePairSequences(in: hand))
        combos.append(contentsOf: TienLenRules.findFourPairSequences(in: hand))

        // Loại bỏ trùng lặp
        var seen = Set<CardCombo>()
        return combos.filter { seen.insert($0).inserted }
    }

    // MARK: - Chiến thuật mở vòng & theo vòng

    private static func chooseLeadMove(
        legalMoves: [CardCombo],
        hand: [Card],
        minOpponentCards: Int,
        difficulty: TLAIDifficulty
    ) -> CardCombo {
        // Sắp xếp ưu tiên đánh xả bộ dài (Sảnh >= 4 lá, Sám cô, Đôi) giá trị thấp trước, giữ Heo & Hàng lại!
        let scored = legalMoves.map { combo -> (CardCombo, Double) in
            var score = 0.0
            let highVal = Double(combo.highestCard.rank.rawValue)

            // Không nên mở vòng bằng Hàng (trừ khi sắp hết bài)
            if combo.kind.isHang {
                score -= (hand.count <= 8 ? 5.0 : 45.0)
            }
            // Giữ Heo lại trừ khi đối thủ sắp hết bài (<= 3 lá) để né úng heo
            if combo.isSingleHeo || combo.isPairOfHeo {
                score += (minOpponentCards <= 3 ? 28.0 : -32.0)
            }

            switch combo.kind {
            case .straight(let len):
                score += Double(len) * 9.5 - highVal * 1.1
            case .triple:
                score += 24.0 - highVal * 1.2
            case .pair:
                score += 17.0 - highVal * 1.15
            case .single:
                // Tránh xé đôi/sảnh/hàng ở chế độ Trung bình & Khó
                let rankCount = hand.filter { $0.rank == combo.highestCard.rank }.count
                let breakPenalty = (difficulty == .easy) ? 0.0 : (rankCount >= 2 ? 12.0 : 0.0)
                score += 10.0 - highVal * 1.3 - breakPenalty
            case .threePairSequence, .fourOfAKind, .fourPairSequence:
                score -= highVal
            }

            if difficulty == .easy {
                // Tập sự đánh đơn giản hơn một chút
                score += Double.random(in: -8...8)
            }
            return (combo, score)
        }

        return scored.max(by: { $0.1 < $1.1 })?.0 ?? legalMoves[0]
    }

    private static func chooseFollowMove(
        legalMoves: [CardCombo],
        target: CardCombo,
        hand: [Card],
        minOpponentCards: Int,
        difficulty: TLAIDifficulty
    ) -> CardCombo? {
        // 1. Nếu có thể CHẶT HEO / CHẶT ĐÔI HEO / CHẶT HÀNG -> ưu tiên chặt ngay!
        let chops = legalMoves.filter { $0.kind.isHang && (target.isSingleHeo || target.isPairOfHeo || target.kind.isHang) }
        if let bestChop = chops.sorted(by: { $0.highestCard < $1.highestCard }).first {
            // Ở độ khó Trạng Nguyên: nếu đang cầm heo đen 10k thì vẫn chặt ngay khi cầm 3 đôi thông/tứ quý (tránh bị khóa chống ép phe)
            return bestChop
        }

        // 2. Chọn bộ nhỏ nhất đủ thắng bài trên bàn
        let sortedByStrength = legalMoves.sorted { a, b in
            if a.highestCard != b.highestCard { return a.highestCard < b.highestCard }
            return a.cards.count < b.cards.count
        }
        guard let lowestBeat = sortedByStrength.first else { return nil }

        // Nếu bài đánh ra làm tiêu tốn quá lớn mà đối thủ vẫn còn nhiều bài -> cân nhắc Bỏ lượt giữ lực
        if difficulty != .easy && minOpponentCards >= 5 && hand.count >= 6 {
            // Đừng dùng Heo đỏ (20k) chỉ để chặn 1 lá rác nhỏ (< J) khi chưa gấp
            if lowestBeat.highestCard.isRedTwo && target.highestCard.rank < .jack {
                return nil
            }
            // Đừng xé tứ quý / sám cô lớn để chặn 1 lá rác nhỏ
            if lowestBeat.kind == .single && !lowestBeat.isSingleHeo {
                let sameRankCount = hand.filter { $0.rank == lowestBeat.highestCard.rank }.count
                if sameRankCount >= 4 && target.highestCard.rank < .ace {
                    return nil
                }
            }
        }

        return lowestBeat
    }
}
