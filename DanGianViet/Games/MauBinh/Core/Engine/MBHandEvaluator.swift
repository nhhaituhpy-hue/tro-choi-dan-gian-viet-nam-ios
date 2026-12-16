import Foundation

/// Bộ định giá bài Mậu Binh siêu nhanh (3 lá, 5 lá, Binh Lủng & Mậu Binh Tới Trắng).
/// Thiết kế thuần giá trị (value-type, tối giản cấp phát bộ nhớ) để AI & Gợi ý xếp bài chạy trong vài mili-giây.
enum MBHandEvaluator {

    // MARK: - 5-Card Hand Evaluation

    /// Định giá chi 5 lá (Chi Giữa hoặc Chi Cuối).
    static func evaluate5(_ cards: [MBCard]) -> MBHandRank {
        guard cards.count == 5 else {
            return MBHandRank(category: .highCard, tiebreakers: cards.map { $0.rank.rawValue }.sorted(by: >))
        }
        return evaluate5Fast(cards[0], cards[1], cards[2], cards[3], cards[4])
    }

    /// Phiên bản tối ưu không cấp phát Dictionary cho vòng lặp AI.
    static func evaluate5Fast(_ c0: MBCard, _ c1: MBCard, _ c2: MBCard, _ c3: MBCard, _ c4: MBCard) -> MBHandRank {
        // Kiểm tra Thùng (cùng chất)
        let s0 = c0.suit
        let isFlush = (c1.suit == s0 && c2.suit == s0 && c3.suit == s0 && c4.suit == s0)

        // Sắp xếp 5 rank giảm dần bằng insertion sort inline (rất nhanh)
        var r0 = c0.rank.rawValue
        var r1 = c1.rank.rawValue
        var r2 = c2.rank.rawValue
        var r3 = c3.rank.rawValue
        var r4 = c4.rank.rawValue

        if r0 < r1 { swap(&r0, &r1) }
        if r3 < r4 { swap(&r3, &r4) }
        if r2 < r4 { swap(&r2, &r4) }
        if r2 < r3 { swap(&r2, &r3) }
        if r0 < r2 { swap(&r0, &r2) }
        if r1 < r3 { swap(&r1, &r3) }
        if r1 < r2 { swap(&r1, &r2) }
        if r2 < r3 { swap(&r2, &r3) }
        if r3 < r4 { swap(&r3, &r4) }
        if r1 < r2 { swap(&r1, &r2) }
        // Đảm bảo chắc chắn thứ tự giảm dần r0 >= r1 >= r2 >= r3 >= r4
        if r0 < r1 { swap(&r0, &r1) }
        if r2 < r3 { swap(&r2, &r3) }
        if r1 < r2 { swap(&r1, &r2) }
        if r3 < r4 { swap(&r3, &r4) }
        if r2 < r3 { swap(&r2, &r3) }

        // Kiểm tra trùng lặp (nhanh từ dãy đã sắp xếp)
        let allDistinct = (r0 != r1 && r1 != r2 && r2 != r3 && r3 != r4)

        if allDistinct {
            // Kiểm tra Sảnh: thường (r0 - r4 == 4) hoặc Sảnh Hạ A-5-4-3-2
            let isNormalStraight = (r0 - r4 == 4)
            let isWheelStraight = (r0 == 14 && r1 == 5 && r2 == 4 && r3 == 3 && r4 == 2)

            if isNormalStraight || isWheelStraight {
                let high = isWheelStraight ? 5 : r0
                return MBHandRank(category: isFlush ? .straightFlush : .straight, tiebreakers: [high])
            }
            if isFlush {
                return MBHandRank(category: .flush, tiebreakers: [r0, r1, r2, r3, r4])
            }
            return MBHandRank(category: .highCard, tiebreakers: [r0, r1, r2, r3, r4])
        }

        // Có ít nhất 1 cặp trùng -> xét Tứ Quý, Cù Lũ, Sám Cô, Thú, Đôi
        // Tứ quý: XXXX_Y hoặc Y_XXXX
        if r0 == r3 {
            return MBHandRank(category: .fourOfAKind, tiebreakers: [r0, r4])
        }
        if r1 == r4 {
            return MBHandRank(category: .fourOfAKind, tiebreakers: [r1, r0])
        }

        // Cù lũ: XXX_YY hoặc YY_XXX
        if r0 == r2 && r3 == r4 {
            return MBHandRank(category: .fullHouse, tiebreakers: [r0, r3])
        }
        if r0 == r1 && r2 == r4 {
            return MBHandRank(category: .fullHouse, tiebreakers: [r2, r0])
        }

        // Nếu Thùng (nhưng 5 lá khác chất mới có đôi trong bộ 52 lá chuẩn, phòng ngừa luôn)
        if isFlush {
            return MBHandRank(category: .flush, tiebreakers: [r0, r1, r2, r3, r4])
        }

        // Sám cô: XXX_Y_Z, Y_XXX_Z, Y_Z_XXX
        if r0 == r2 {
            return MBHandRank(category: .threeOfAKind, tiebreakers: [r0, r3, r4])
        }
        if r1 == r3 {
            return MBHandRank(category: .threeOfAKind, tiebreakers: [r1, r0, r4])
        }
        if r2 == r4 {
            return MBHandRank(category: .threeOfAKind, tiebreakers: [r2, r0, r1])
        }

        // Thú (2 đôi): XX_YY_Z, XX_Z_YY, Z_XX_YY
        if r0 == r1 && r2 == r3 {
            return MBHandRank(category: .twoPair, tiebreakers: [r0, r2, r4])
        }
        if r0 == r1 && r3 == r4 {
            return MBHandRank(category: .twoPair, tiebreakers: [r0, r3, r2])
        }
        if r1 == r2 && r3 == r4 {
            return MBHandRank(category: .twoPair, tiebreakers: [r1, r3, r0])
        }

        // Đôi: XX_A_B_C, A_XX_B_C, A_B_XX_C, A_B_C_XX
        if r0 == r1 {
            return MBHandRank(category: .onePair, tiebreakers: [r0, r2, r3, r4])
        }
        if r1 == r2 {
            return MBHandRank(category: .onePair, tiebreakers: [r1, r0, r3, r4])
        }
        if r2 == r3 {
            return MBHandRank(category: .onePair, tiebreakers: [r2, r0, r1, r4])
        }
        return MBHandRank(category: .onePair, tiebreakers: [r3, r0, r1, r2])
    }

    // MARK: - 3-Card Hand Evaluation (Chi Đầu)

    /// Định giá Chi Đầu (3 lá): chỉ có Mậu Thầu, Đôi hoặc Sám Cô.
    static func evaluate3(_ cards: [MBCard]) -> MBHandRank {
        guard cards.count == 3 else {
            return MBHandRank(category: .highCard, tiebreakers: cards.map { $0.rank.rawValue }.sorted(by: >))
        }
        return evaluate3Fast(cards[0], cards[1], cards[2])
    }

    static func evaluate3Fast(_ c0: MBCard, _ c1: MBCard, _ c2: MBCard) -> MBHandRank {
        var r0 = c0.rank.rawValue
        var r1 = c1.rank.rawValue
        var r2 = c2.rank.rawValue
        if r0 < r1 { swap(&r0, &r1) }
        if r1 < r2 { swap(&r1, &r2) }
        if r0 < r1 { swap(&r0, &r1) }

        if r0 == r2 {
            return MBHandRank(category: .threeOfAKind, tiebreakers: [r0])
        }
        if r0 == r1 {
            return MBHandRank(category: .onePair, tiebreakers: [r0, r2])
        }
        if r1 == r2 {
            return MBHandRank(category: .onePair, tiebreakers: [r1, r0])
        }
        return MBHandRank(category: .highCard, tiebreakers: [r0, r1, r2])
    }

    /// Kiểm tra bộ 3 lá có phải Sảnh 3 lá (dùng riêng cho xét Tới Trắng "Ba Sảnh": A-2-3 hoặc r, r+1, r+2).
    static func isThreeCardStraight(_ cards: [MBCard]) -> Bool {
        guard cards.count == 3 else { return false }
        let r = cards.map { $0.rank.rawValue }.sorted()
        if r[0] + 1 == r[1] && r[1] + 1 == r[2] { return true }
        // A-2-3
        if r == [2, 3, 14] { return true }
        return false
    }

    /// Kiểm tra bộ 3 lá có đồng chất (dùng riêng cho xét Tới Trắng "Ba Thùng").
    static func isThreeCardFlush(_ cards: [MBCard]) -> Bool {
        guard cards.count == 3 else { return false }
        return cards[0].suit == cards[1].suit && cards[1].suit == cards[2].suit
    }

    /// Kiểm tra bộ 5 lá có phải Sảnh (kể cả Thùng Phá Sảnh).
    static func isFiveCardStraight(_ cards: [MBCard]) -> Bool {
        guard cards.count == 5 else { return false }
        let cat = evaluate5(cards).category
        return cat == .straight || cat == .straightFlush
    }

    /// Kiểm tra bộ 5 lá có phải Thùng (kể cả Thùng Phá Sảnh).
    static func isFiveCardFlush(_ cards: [MBCard]) -> Bool {
        guard cards.count == 5 else { return false }
        let s = cards[0].suit
        return cards.allSatisfy { $0.suit == s }
    }

    // MARK: - Binh Lủng (Foul) Validation

    /// Kiểm tra bộ xếp 3 chi có hợp lệ (`Chi Cuối >= Chi Giữa >= Chi Đầu`) hay bị Binh Lủng.
    static func isBinhLung(_ arrangement: MBArrangement) -> Bool {
        guard arrangement.isValidCounts else { return true }
        // Nếu bài đang xếp là Mậu Binh Tới Trắng (kể cả Ba Thùng / Ba Sảnh) thì không bị Binh Lủng!
        if detectNaturalHand(in: arrangement) != nil {
            return false
        }
        let f = evaluate3(arrangement.front)
        let m = evaluate5(arrangement.middle)
        let b = evaluate5(arrangement.back)
        return (b < m) || (m < f)
    }

    /// Kiểm tra chi tiết 2 mối liên kết để UI highlight đúng chỗ sai (Chi Giữa < Chi Đầu, hoặc Chi Cuối < Chi Giữa).
    static func foulLinks(for arrangement: MBArrangement) -> (frontMiddleFoul: Bool, middleBackFoul: Bool) {
        guard arrangement.isValidCounts else { return (true, true) }
        if detectNaturalHand(in: arrangement) != nil {
            return (false, false)
        }
        let f = evaluate3(arrangement.front)
        let m = evaluate5(arrangement.middle)
        let b = evaluate5(arrangement.back)
        return (frontMiddleFoul: m < f, middleBackFoul: b < m)
    }

    // MARK: - Mậu Binh Tới Trắng (Natural Hand Detection)

    /// Kiểm tra Mậu Binh Tới Trắng trên 13 lá đã xếp (gồm cả Ba Thùng & Ba Sảnh theo đúng 3 chi đang xếp).
    static func detectNaturalHand(in arrangement: MBArrangement) -> MBNaturalHand? {
        guard arrangement.isValidCounts else { return nil }
        let cards = arrangement.allCards
        if let deckInvariant = detectDeckInvariantNatural(cards) {
            return deckInvariant
        }
        // Ba Thùng: cả 3 chi đều đồng chất
        if isFiveCardFlush(arrangement.back) &&
           isFiveCardFlush(arrangement.middle) &&
           isThreeCardFlush(arrangement.front) {
            return .threeFlushes
        }
        // Ba Sảnh: cả 3 chi đều liên tiếp
        if isFiveCardStraight(arrangement.back) &&
           isFiveCardStraight(arrangement.middle) &&
           isThreeCardStraight(arrangement.front) {
            return .threeStraights
        }
        return nil
    }

    /// Kiểm tra các dạng Tới Trắng không phụ thuộc cách xếp 3 chi (Sảnh Rồng Đồng Hoa, Sảnh Rồng, Đồng Hoa 13 lá, 5 Đôi 1 Sám, Lục Phé Bôn).
    static func detectDeckInvariantNatural(_ cards: [MBCard]) -> MBNaturalHand? {
        guard cards.count == 13 else { return nil }

        // 1. Sảnh Rồng & Sảnh Rồng Đồng Hoa (đủ 13 giá trị 2...A)
        let distinctRanks = Set(cards.map(\.rank))
        if distinctRanks.count == 13 {
            let allSameSuit = cards.allSatisfy { $0.suit == cards[0].suit }
            return allSameSuit ? .dragonFlush : .dragonStraight
        }

        // 2. Đồng Hoa 13 lá (tất cả 13 lá cùng màu Đỏ hoặc cùng màu Đen)
        let redCount = cards.filter(\.isRed).count
        if redCount == 13 || redCount == 0 {
            return .sameColor13
        }

        // Đếm tần suất từng rank
        var counts: [MBRank: Int] = [:]
        for c in cards { counts[c.rank, default: 0] += 1 }

        // 3. Năm Đôi Một Sám (tổng cặp = 5 và đúng 1 bộ ba, tổng 5*2 + 3 = 13)
        // Lưu ý: Tứ quý có thể tách thành 2 đôi!
        var tripleRankCount = 0
        var pairEquivalentCount = 0
        var oddCount = 0
        for (_, cnt) in counts {
            switch cnt {
            case 4:
                pairEquivalentCount += 2
            case 3:
                tripleRankCount += 1
            case 2:
                pairEquivalentCount += 1
            default:
                oddCount += 1
            }
        }
        if tripleRankCount == 1 && pairEquivalentCount == 5 && oddCount == 0 {
            return .fivePairsOneTriple
        }

        // 4. Lục Phé Bôn (6 đôi + 1 lá lẻ; tứ quý tính 2 đôi; 3 lá tính 1 đôi + 1 lẻ -> chỉ tính Lục Phé Bôn khi đúng 6 đôi và 1 lẻ)
        var totalPairs = 0
        var singles = 0
        for (_, cnt) in counts {
            totalPairs += cnt / 2
            singles += cnt % 2
        }
        if totalPairs == 6 && singles == 1 {
            return .sixPairs
        }

        return nil
    }

    /// Tìm cách xếp tự động để kích hoạt Mậu Binh Tới Trắng từ 13 lá bất kỳ (kể cả Ba Thùng & Ba Sảnh!).
    static func findNaturalArrangement(for cards: [MBCard]) -> (natural: MBNaturalHand, arrangement: MBArrangement)? {
        guard cards.count == 13 else { return nil }

        // Kiểm tra các dạng bất biến trước
        if let nat = detectDeckInvariantNatural(cards) {
            let sorted = cards.sorted { a, b in
                if a.rank != b.rank { return a.rank < b.rank }
                return a.suit < b.suit
            }
            // Xếp đẹp cho Sảnh Rồng / Đồng Hoa / Lục Phé Bôn / 5 Đôi 1 Sám
            let arr = MBArrangement(
                front: Array(sorted[0..<3]),
                middle: Array(sorted[3..<8]),
                back: Array(sorted[8..<13])
            )
            return (nat, arr)
        }

        // Kiểm tra Ba Thùng (có thể chia 13 lá thành 5 cùng chất + 5 cùng chất + 3 cùng chất)
        if let threeFlushesArr = findThreeFlushesArrangement(for: cards) {
            return (.threeFlushes, threeFlushesArr)
        }

        // Kiểm tra Ba Sảnh (có thể chia 13 lá thành sảnh 5 + sảnh 5 + sảnh 3)
        if let threeStraightsArr = findThreeStraightsArrangement(for: cards) {
            return (.threeStraights, threeStraightsArr)
        }

        return nil
    }

    /// Tìm cách xếp Ba Thùng từ 13 lá (nếu tồn tại).
    static func findThreeFlushesArrangement(for cards: [MBCard]) -> MBArrangement? {
        var bySuit: [MBSuit: [MBCard]] = [:]
        for c in cards { bySuit[c.suit, default: []].append(c) }
        for s in bySuit.keys {
            bySuit[s]?.sort(by: >)
        }

        // Điều kiện cần: mỗi chất có số lá là tổ hợp của 5, 5, 3 (tức mỗi chất có count ∈ {0, 3, 5, 8, 10, 13})
        var buckets5: [[MBCard]] = []
        var bucket3: [MBCard]? = nil

        // Gỡ hết các cụm 5 lá, ưu tiên chia chính xác
        for s in MBSuit.allCases {
            let list = bySuit[s] ?? []
            let cnt = list.count
            if cnt == 0 { continue }
            if cnt == 13 {
                return MBArrangement(
                    front: Array(list[10..<13]),
                    middle: Array(list[5..<10]),
                    back: Array(list[0..<5])
                ).withSortedChis()
            } else if cnt == 10 {
                buckets5.append(Array(list[0..<5]))
                buckets5.append(Array(list[5..<10]))
            } else if cnt == 8 {
                buckets5.append(Array(list[0..<5]))
                bucket3 = Array(list[5..<8])
            } else if cnt == 5 {
                buckets5.append(list)
            } else if cnt == 3 {
                bucket3 = list
            } else {
                return nil
            }
        }

        guard buckets5.count == 2, let f = bucket3 else { return nil }
        let r0 = evaluate5(buckets5[0])
        let r1 = evaluate5(buckets5[1])
        let back = r0 >= r1 ? buckets5[0] : buckets5[1]
        let middle = r0 >= r1 ? buckets5[1] : buckets5[0]
        return MBArrangement(front: f, middle: middle, back: back).withSortedChis()
    }

    /// Tìm cách xếp Ba Sảnh từ 13 lá bằng backtracking nhanh trên mảng tần suất 13 rank.
    static func findThreeStraightsArrangement(for cards: [MBCard]) -> MBArrangement? {
        var byRank: [[MBCard]] = Array(repeating: [], count: 15) // index 2..14
        for c in cards { byRank[c.rank.rawValue].append(c) }
        var counts = byRank.map(\.count)

        // Các mẫu sảnh 5 lá khả dĩ (từ lớn xuống nhỏ)
        let straights5: [[Int]] = [
            [10, 11, 12, 13, 14],
            [9, 10, 11, 12, 13],
            [8, 9, 10, 11, 12],
            [7, 8, 9, 10, 11],
            [6, 7, 8, 9, 10],
            [5, 6, 7, 8, 9],
            [4, 5, 6, 7, 8],
            [3, 4, 5, 6, 7],
            [2, 3, 4, 5, 6],
            [14, 2, 3, 4, 5]
        ]

        for sBack in straights5 {
            guard sBack.allSatisfy({ counts[$0] > 0 }) else { continue }
            for r in sBack { counts[r] -= 1 }

            for sMid in straights5 {
                guard sMid.allSatisfy({ counts[$0] > 0 }) else { continue }
                for r in sMid { counts[r] -= 1 }

                // Kiểm tra 3 lá còn lại có tạo thành sảnh 3 lá không
                var remRanks: [Int] = []
                for r in 2...14 where counts[r] > 0 {
                    for _ in 0..<counts[r] { remRanks.append(r) }
                }
                let isFrontStraight = remRanks.count == 3 && (
                    (remRanks[0] + 1 == remRanks[1] && remRanks[1] + 1 == remRanks[2]) ||
                    remRanks == [2, 3, 14]
                )

                if isFrontStraight {
                    // Lấy lá bài thực tế ra
                    var pool = byRank
                    func take(_ ranks: [Int]) -> [MBCard] {
                        ranks.compactMap { pool[$0].popLast() }
                    }
                    let backCards = take(sBack)
                    let midCards = take(sMid)
                    let frontCards = take(remRanks)
                    if backCards.count == 5 && midCards.count == 5 && frontCards.count == 3 {
                        // Đảm bảo Chi Cuối >= Chi Giữa về độ mạnh sảnh
                        let bRank = evaluate5(backCards)
                        let mRank = evaluate5(midCards)
                        if bRank >= mRank {
                            return MBArrangement(front: frontCards, middle: midCards, back: backCards).withSortedChis()
                        } else {
                            return MBArrangement(front: frontCards, middle: backCards, back: midCards).withSortedChis()
                        }
                    }
                }

                for r in sMid { counts[r] += 1 }
            }
            for r in sBack { counts[r] += 1 }
        }
        return nil
    }

    // MARK: - Display Sorting Helper

    /// Sắp xếp các lá trong 1 chi cho đẹp mắt khi hiển thị:
    /// - Nếu là Sảnh / Thùng Phá Sảnh: xếp nối tiếp tăng dần (Sảnh Hạ xếp A-2-3-4-5).
    /// - Nếu có Đôi / Thú / Sám / Cù Lũ / Tứ Quý: xếp nhóm bộ cùng giá trị đứng cạnh nhau trước (tần suất giảm dần, sau đó rank giảm dần).
    /// - Nếu Mậu Thầu / Thùng: xếp tăng dần từ trái sang phải (hoặc giảm dần dễ nhìn).
    static func sortCardsForDisplay(_ cards: [MBCard]) -> [MBCard] {
        guard cards.count >= 2 else { return cards }

        if cards.count == 5 {
            let eval = evaluate5(cards)
            if eval.category == .straight || eval.category == .straightFlush {
                if eval.tiebreakers.first == 5 {
                    // Sảnh Hạ: A-2-3-4-5
                    let order: [MBRank: Int] = [.ace: 1, .two: 2, .three: 3, .four: 4, .five: 5]
                    return cards.sorted { (order[$0.rank] ?? 0) < (order[$1.rank] ?? 0) }
                }
                return cards.sorted { $0.rank < $1.rank }
            }
        }

        if cards.count == 3 && isThreeCardStraight(cards) {
            let ranks = Set(cards.map(\.rank))
            if ranks == [.ace, .two, .three] {
                let order: [MBRank: Int] = [.ace: 1, .two: 2, .three: 3]
                return cards.sorted { (order[$0.rank] ?? 0) < (order[$1.rank] ?? 0) }
            }
            return cards.sorted { $0.rank < $1.rank }
        }

        var counts: [MBRank: Int] = [:]
        for c in cards { counts[c.rank, default: 0] += 1 }
        let hasGroup = counts.values.contains(where: { $0 >= 2 })

        if hasGroup {
            return cards.sorted { a, b in
                let ca = counts[a.rank] ?? 1
                let cb = counts[b.rank] ?? 1
                if ca != cb { return ca > cb }
                if a.rank != b.rank { return a.rank > b.rank }
                return a.suit < b.suit
            }
        } else {
            return cards.sorted { a, b in
                if a.rank != b.rank { return a.rank < b.rank }
                return a.suit < b.suit
            }
        }
    }
}
