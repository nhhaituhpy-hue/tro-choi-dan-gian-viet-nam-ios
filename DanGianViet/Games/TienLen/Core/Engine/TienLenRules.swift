import Foundation

/// Bộ luật Tiến Lên Miền Nam đầy đủ & chuẩn xác tuyệt đối theo mọi quy tắc người chơi yêu cầu:
/// 1. Ván 1: 3♠ đi trước và lượt đầu bắt buộc có 3♠; từ ván 2 trở đi người Nhất ván trước đi trước tự do.
/// 2. Chặt Heo đen 10k, Heo đỏ 20k; Đôi heo = tổng giá trị 2 lá heo (20k / 30k / 40k).
/// 3. 3 đôi thông chặt 1 heo (theo lượt) & 3 đôi thông nhỏ hơn;
///    Tứ quý chặt 1 heo (theo lượt) & tứ quý nhỏ hơn — KHÔNG chặt đôi heo và KHÔNG chặt ngược 3 đôi thông;
///    4 đôi thông chặt đôi heo KỂ CẢ NGỒI KHÔNG (đã bỏ lượt), chặt 4 đôi thông nhỏ hơn, còn chặt 1 heo PHẢI theo lượt;
///    Luật CHỐNG ÉP PHE: Đã bỏ chặt heo giá X thì trong vòng đó chỉ được chặt heo có giá > X!
/// 4. Úng Heo đen 10k, Heo đỏ 20k, Úng hàng (3-4 đôi thông / tứ quý) 20k + Cóng phạt gấp đôi (+20k) + Tới trắng.
/// 5. Cấm sảnh 3 lá — sảnh bắt buộc từ 4 lá trở lên (VD: 3-4-5-6); Sám cô (3 lá cùng số) đánh bình thường.
enum TienLenRules {

    // MARK: - Chia bài ngẫu nhiên công bằng (CSPRNG)

    static func dealHands<G: RandomNumberGenerator>(using generator: inout G) -> [[Card]] {
        var deck = Card.standardDeck
        deck.shuffle(using: &generator)
        return (0..<4).map { seat in
            Array(deck[(seat * 13)..<((seat + 1) * 13)]).sorted()
        }
    }

    static func dealHands() -> [[Card]] {
        var rng = SystemRandomNumberGenerator()
        return dealHands(using: &rng)
    }

    /// Tìm ghế đang giữ 3♠ để mở màn Ván 1.
    static func seatHoldingThreeOfSpades(in hands: [[Card]]) -> Int {
        for (idx, hand) in hands.enumerated() {
            if hand.contains(where: \.isThreeOfSpades) {
                return idx
            }
        }
        return 0
    }

    // MARK: - Kiểm tra Tới Trắng (Sảnh rồng / Tứ quý 2 / 6 Đôi)

    static func detectInstantWin(hand: [Card]) -> InstantWinReason? {
        guard hand.count == 13 else { return nil }

        // 1. Tứ quý Heo (đủ 4 lá 2)
        if hand.filter(\.isTwo).count == 4 {
            return .fourTwos
        }

        // 2. Sảnh rồng (có đủ 12 hạng liên tiếp từ 3 đến A)
        let uniqueNonTwos = Set(hand.filter { !$0.isTwo }.map(\.rank))
        if uniqueNonTwos.count == 12 {
            return .dragonStraight
        }

        // 3. 6 Đôi (tổng số cặp cùng hạng >= 6; tứ quý tính 2 đôi)
        var countsByRank: [Rank: Int] = [:]
        for card in hand {
            countsByRank[card.rank, default: 0] += 1
        }
        let totalPairs = countsByRank.values.reduce(0) { $0 + ($1 / 2) }
        if totalPairs >= 6 {
            return .sixPairs
        }

        return nil
    }

    // MARK: - Kiểm tra tính hợp lệ & Chặt Heo / Chống Ép Phe

    static func validatePlay(
        combo: CardCombo,
        over trick: TrickState,
        player: PlayerState,
        isFirstTurnOfRound1: Bool
    ) -> MoveValidation {
        // Ván 1 lượt đầu tiên bắt buộc phải kẹp 3♠
        if isFirstTurnOfRound1 {
            guard combo.cards.contains(where: \.isThreeOfSpades) else {
                return .invalid(reason: "Lượt đầu tiên của Ván 1 bắt buộc phải đánh bộ có lá 3♠!")
            }
            return .valid(isChop: false, chopAmountK: 0, isOutOfTurnFourPair: false)
        }

        // Đánh mở vòng mới (trên chiếu chưa có bài)
        guard let target = trick.lastCombo else {
            return .valid(isChop: false, chopAmountK: 0, isOutOfTurnFourPair: false)
        }

        // 1. Xử lý trường hợp ĐÁNH CHẶT (Hàng: 3 đôi thông, Tứ quý, 4 đôi thông)
        switch combo.kind {
        case .fourPairSequence:
            // 4 đôi thông chặt ĐÔI HEO: NGỒI KHÔNG (kể cả đã bỏ lượt) vẫn chặt được!
            if target.isPairOfHeo {
                let heoVal = target.heoTotalValueK
                if player.skippedHeoValueK > 0 && heoVal <= player.skippedHeoValueK {
                    return .invalid(reason: "Bạn đã bỏ chặt heo \(player.skippedHeoValueK)k — chỉ được chặt heo lớn tiền hơn (tránh ép phe)!")
                }
                return .valid(
                    isChop: true,
                    chopAmountK: heoVal,
                    isOutOfTurnFourPair: player.hasPassedCurrentTrick
                )
            }
            // 4 đôi thông chặt 4 đôi thông nhỏ hơn (kể cả ngồi không hoặc theo lượt)
            if target.kind == .fourPairSequence {
                if combo.highestCard > target.highestCard {
                    let carry = max(20, trick.activeChopChainAmountK + 20)
                    return .valid(
                        isChop: true,
                        chopAmountK: carry,
                        isOutOfTurnFourPair: player.hasPassedCurrentTrick
                    )
                }
                return .invalid(reason: "4 Đôi Thông của bạn nhỏ hơn 4 Đôi Thông trên chiếu!")
            }
            // 4 đôi thông chặt 1 HEO: PHẢI THEO LƯỢT (không được bỏ vòng rồi chặt 1 heo!)
            if target.isSingleHeo {
                if player.hasPassedCurrentTrick {
                    return .invalid(reason: "4 Đôi Thông chặt 1 Heo phải theo lượt (chỉ chặt Đôi Heo mới được ngồi không chặt)!")
                }
                let heoVal = target.heoTotalValueK
                if player.skippedHeoValueK > 0 && heoVal <= player.skippedHeoValueK {
                    return .invalid(reason: "Đã bỏ chặt heo \(player.skippedHeoValueK)k — chỉ được chặt heo lớn tiền hơn (tránh ép phe)!")
                }
                return .valid(isChop: true, chopAmountK: heoVal, isOutOfTurnFourPair: false)
            }
            // Theo luật A2: 4 đôi thông không chặt đè 3 đôi thông / tứ quý
            return .invalid(reason: "4 Đôi Thông chỉ dùng để chặt 1 Heo (theo lượt), Đôi Heo (ngồi không) hoặc 4 Đôi Thông nhỏ hơn!")

        case .fourOfAKind:
            if player.hasPassedCurrentTrick {
                return .invalid(reason: "Bạn đã bỏ lượt ở vòng này!")
            }
            // Tứ quý chặt 1 Heo (theo lượt + chống ép phe)
            if target.isSingleHeo {
                let heoVal = target.heoTotalValueK
                if player.skippedHeoValueK > 0 && heoVal <= player.skippedHeoValueK {
                    return .invalid(reason: "Đã bỏ chặt heo \(player.skippedHeoValueK)k — chỉ được chặt heo lớn tiền hơn (tránh ép phe)!")
                }
                return .valid(isChop: true, chopAmountK: heoVal, isOutOfTurnFourPair: false)
            }
            // Tứ quý chặt Tứ quý nhỏ hơn
            if target.kind == .fourOfAKind {
                if combo.highestCard > target.highestCard {
                    let carry = max(20, trick.activeChopChainAmountK + 20)
                    return .valid(isChop: true, chopAmountK: carry, isOutOfTurnFourPair: false)
                }
                return .invalid(reason: "Tứ Quý của bạn nhỏ hơn Tứ Quý trên chiếu!")
            }
            // Luật rõ: Tứ quý KHÔNG chặt ngược 3 đôi thông và KHÔNG chặt đôi heo!
            if target.kind == .threePairSequence {
                return .invalid(reason: "Luật bàn chơi: Tứ Quý KHÔNG được chặt ngược 3 Đôi Thông!")
            }
            if target.isPairOfHeo {
                return .invalid(reason: "Luật bàn chơi: Tứ Quý KHÔNG chặt Đôi Heo (chỉ 4 Đôi Thông mới chặt Đôi Heo)!")
            }
            return .invalid(reason: "Tứ Quý không thể đánh đè bộ \(target.kind.displayName)!")

        case .threePairSequence:
            if player.hasPassedCurrentTrick {
                return .invalid(reason: "Bạn đã bỏ lượt ở vòng này!")
            }
            // 3 đôi thông chặt 1 Heo (theo lượt + chống ép phe)
            if target.isSingleHeo {
                let heoVal = target.heoTotalValueK
                if player.skippedHeoValueK > 0 && heoVal <= player.skippedHeoValueK {
                    return .invalid(reason: "Đã bỏ chặt heo \(player.skippedHeoValueK)k — chỉ được chặt heo lớn tiền hơn (tránh ép phe)!")
                }
                return .valid(isChop: true, chopAmountK: heoVal, isOutOfTurnFourPair: false)
            }
            // 3 đôi thông chặt 3 đôi thông nhỏ hơn
            if target.kind == .threePairSequence {
                if combo.highestCard > target.highestCard {
                    let carry = max(20, trick.activeChopChainAmountK + 20)
                    return .valid(isChop: true, chopAmountK: carry, isOutOfTurnFourPair: false)
                }
                return .invalid(reason: "3 Đôi Thông của bạn nhỏ hơn 3 Đôi Thông trên chiếu!")
            }
            return .invalid(reason: "3 Đôi Thông chỉ chặt 1 Heo hoặc 3 Đôi Thông nhỏ hơn!")

        default:
            break
        }

        // 2. Các bộ bài thông thường (Rác, Đôi, Sám cô, Sảnh >= 4 lá): PHẢI theo lượt và cùng loại!
        if player.hasPassedCurrentTrick {
            return .invalid(reason: "Bạn đã bỏ lượt ở vòng này!")
        }
        guard combo.kind == target.kind else {
            return .invalid(reason: "Cần đánh bộ cùng loại (\(target.kind.displayName)) lớn hơn!")
        }
        guard combo.highestCard > target.highestCard else {
            return .invalid(reason: "Bộ bài của bạn nhỏ hơn bài đang nằm trên chiếu!")
        }
        return .valid(isChop: false, chopAmountK: 0, isOutOfTurnFourPair: false)
    }

    // MARK: - Chống Ép Phe: Kiểm tra xem người chơi có đang cầm hàng chặt được Heo trên bàn khi bấm Bỏ Lượt không

    static func hasAnyValidHeoChop(for target: CardCombo, in hand: [Card], playerHasPassed: Bool) -> Bool {
        guard target.isSingleHeo || target.isPairOfHeo else { return false }

        // 4 đôi thông chặt được cả đôi heo (kể cả đã bỏ lượt) và 1 heo (nếu chưa bỏ lượt)
        if !findFourPairSequences(in: hand).isEmpty {
            if target.isPairOfHeo || !playerHasPassed {
                return true
            }
        }
        if target.isSingleHeo && !playerHasPassed {
            if !findFourOfAKinds(in: hand).isEmpty { return true }
            if !findThreePairSequences(in: hand).isEmpty { return true }
        }
        return false
    }

    // MARK: - Tìm các bộ Hàng (3 đôi thông, Tứ quý, 4 đôi thông) trong tay

    static func findFourOfAKinds(in hand: [Card]) -> [CardCombo] {
        let grouped = Dictionary(grouping: hand, by: \.rank)
        var result: [CardCombo] = []
        for rank in Rank.allCases {
            if let cards = grouped[rank], cards.count == 4 {
                result.append(CardCombo(kind: .fourOfAKind, cards: cards.sorted()))
            }
        }
        return result
    }

    static func findThreePairSequences(in hand: [Card]) -> [CardCombo] {
        findPairSequences(in: hand, length: 3, kind: .threePairSequence)
    }

    static func findFourPairSequences(in hand: [Card]) -> [CardCombo] {
        findPairSequences(in: hand, length: 4, kind: .fourPairSequence)
    }

    private static func findPairSequences(in hand: [Card], length: Int, kind: ComboKind) -> [CardCombo] {
        let grouped = Dictionary(grouping: hand.filter { !$0.isTwo }, by: \.rank)
        let validRanks = Rank.allCases.filter { $0 != .two }
        var combos: [CardCombo] = []

        guard validRanks.count >= length else { return [] }
        for startIdx in 0...(validRanks.count - length) {
            let slice = validRanks[startIdx..<(startIdx + length)]
            // Kiểm tra từng hạng có ít nhất 2 lá
            guard slice.allSatisfy({ (grouped[$0]?.count ?? 0) >= 2 }) else { continue }

            // Chọn cặp lớn nhất cho hạng cao nhất (để sức chặt mạnh nhất) và cặp nhỏ nhất cho các hạng trước
            var picked: [Card] = []
            for (offset, r) in slice.enumerated() {
                let sortedCards = (grouped[r] ?? []).sorted()
                if offset == length - 1 {
                    picked.append(contentsOf: sortedCards.suffix(2))
                } else {
                    picked.append(contentsOf: sortedCards.prefix(2))
                }
            }
            combos.append(CardCombo(kind: kind, cards: picked.sorted()))
        }
        return combos
    }

    // MARK: - Tính phạt Úng (Heo đen 10k, Heo đỏ 20k, Hàng 20k)

    struct UngPenaltyResult: Equatable, Sendable {
        let totalPenaltyK: Int
        let notes: [String]
    }

    static func calculateUngPenalty(hand: [Card]) -> UngPenaltyResult {
        var penalty = 0
        var notes: [String] = []
        var remaining = hand.sorted()

        // 1. Úng Heo đen (10k) & Heo đỏ (20k)
        let blackTwos = remaining.filter(\.isBlackTwo)
        let redTwos = remaining.filter(\.isRedTwo)
        if !blackTwos.isEmpty {
            let amt = blackTwos.count * 10
            penalty += amt
            notes.append("Úng \(blackTwos.count) Heo đen (-\(amt)k)")
        }
        if !redTwos.isEmpty {
            let amt = redTwos.count * 20
            penalty += amt
            notes.append("Úng \(redTwos.count) Heo đỏ (-\(amt)k)")
        }
        remaining.removeAll(where: \.isTwo)

        // 2. Úng Hàng (không tính trùng lá bài: ưu tiên 4 Đôi Thông -> Tứ Quý -> 3 Đôi Thông, mỗi bộ 20k)
        while let fourPairs = findFourPairSequences(in: remaining).first {
            penalty += 20
            notes.append("Úng 4 Đôi Thông (-20k)")
            let usedIds = Set(fourPairs.cards.map(\.id))
            remaining.removeAll { usedIds.contains($0.id) }
        }
        while let quads = findFourOfAKinds(in: remaining).first {
            penalty += 20
            notes.append("Úng Tứ Quý \(quads.highestCard.rank.label) (-20k)")
            let usedIds = Set(quads.cards.map(\.id))
            remaining.removeAll { usedIds.contains($0.id) }
        }
        while let threePairs = findThreePairSequences(in: remaining).first {
            penalty += 20
            notes.append("Úng 3 Đôi Thông (-20k)")
            let usedIds = Set(threePairs.cards.map(\.id))
            remaining.removeAll { usedIds.contains($0.id) }
        }

        return UngPenaltyResult(totalPenaltyK: penalty, notes: notes)
    }

    // MARK: - Tổng kết ván Nhất – Nhì – Ba – Bét + Chặt + Úng + Cóng

    static func settleRound(
        roundNumber: Int,
        players: [PlayerState],
        chopEvents: [ChopRecord],
        instantWinSeat: Int? = nil,
        instantWinReason: InstantWinReason? = nil
    ) -> RoundSettlement {
        // Tiền chặt đã tích lũy trong ván
        var chopNet: [Int: Int] = [:]
        for ev in chopEvents {
            chopNet[ev.chopperIndex, default: 0] += ev.amountK
            chopNet[ev.victimIndex, default: 0] -= ev.amountK
        }

        // Trường hợp Tới Trắng: Người tới trắng nhận +20k từ mỗi người còn lại (+60k)
        if let winSeat = instantWinSeat, let reason = instantWinReason {
            let entries = players.map { p -> PlayerRoundSummary in
                let isWin = p.seatIndex == winSeat
                let rankDelta = isWin ? 60 : -20
                let cDelta = chopNet[p.seatIndex, default: 0]
                return PlayerRoundSummary(
                    seatIndex: p.seatIndex,
                    name: p.name,
                    finishRank: isWin ? 1 : 4,
                    rankDeltaK: rankDelta,
                    chopDeltaK: cDelta,
                    ungDeltaK: 0,
                    congDeltaK: 0,
                    totalDeltaK: rankDelta + cDelta,
                    ungNotes: [],
                    isCong: false,
                    instantWinReason: isWin ? reason : nil
                )
            }
            return RoundSettlement(
                roundNumber: roundNumber,
                winnerSeatIndex: winSeat,
                instantWinReason: reason,
                entries: entries.sorted { $0.finishRank < $1.finishRank },
                chopEvents: chopEvents
            )
        }

        // Đánh hết tìm Nhất (1) – Nhì (2) – Ba (3) – Bét (4)
        let firstSeat = players.first(where: { $0.finishRank == 1 })?.seatIndex ?? 0
        let lastSeat = players.first(where: { $0.finishRank == 4 || $0.finishRank == nil })?.seatIndex ?? 3

        var rankDelta: [Int: Int] = [:]
        var ungDelta: [Int: Int] = [:]
        var congDelta: [Int: Int] = [:]
        var ungNotesMap: [Int: [String]] = [:]
        var isCongMap: [Int: Bool] = [:]

        for p in players {
            let r = p.finishRank ?? 4
            switch r {
            case 1: rankDelta[p.seatIndex] = 20
            case 2: rankDelta[p.seatIndex] = 10
            case 3: rankDelta[p.seatIndex] = -10
            default: rankDelta[p.seatIndex] = -20
            }
        }

        // Phạt Cóng (chưa đánh được lá bài nào): phạt thêm 20k trả cho người về Nhất
        for p in players where p.seatIndex != firstSeat {
            if p.cardsPlayedCount == 0 {
                isCongMap[p.seatIndex] = true
                congDelta[p.seatIndex, default: 0] -= 20
                congDelta[firstSeat, default: 0] += 20
            }
        }

        // Phạt Úng cho người về Bét (trả cho người về Nhất)
        if let loser = players.first(where: { $0.seatIndex == lastSeat }) {
            let ung = calculateUngPenalty(hand: loser.hand)
            if ung.totalPenaltyK > 0 {
                ungDelta[lastSeat, default: 0] -= ung.totalPenaltyK
                ungDelta[firstSeat, default: 0] += ung.totalPenaltyK
                ungNotesMap[lastSeat] = ung.notes
            }
        }

        let entries = players.map { p -> PlayerRoundSummary in
            let r = p.finishRank ?? 4
            let rD = rankDelta[p.seatIndex, default: 0]
            let cD = chopNet[p.seatIndex, default: 0]
            let uD = ungDelta[p.seatIndex, default: 0]
            let cgD = congDelta[p.seatIndex, default: 0]
            return PlayerRoundSummary(
                seatIndex: p.seatIndex,
                name: p.name,
                finishRank: r,
                rankDeltaK: rD,
                chopDeltaK: cD,
                ungDeltaK: uD,
                congDeltaK: cgD,
                totalDeltaK: rD + cD + uD + cgD,
                ungNotes: ungNotesMap[p.seatIndex] ?? [],
                isCong: isCongMap[p.seatIndex] ?? false,
                instantWinReason: nil
            )
        }

        return RoundSettlement(
            roundNumber: roundNumber,
            winnerSeatIndex: firstSeat,
            instantWinReason: nil,
            entries: entries.sorted { $0.finishRank < $1.finishRank },
            chopEvents: chopEvents
        )
    }
}
