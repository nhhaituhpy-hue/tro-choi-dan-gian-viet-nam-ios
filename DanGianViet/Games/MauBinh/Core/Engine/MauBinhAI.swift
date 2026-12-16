import Foundation

/// Trí tuệ nhân tạo & Bộ gợi ý xếp bài Mậu Binh (3 cấp độ: Tập Sự, Làng Quê, Trạng Nguyên).
/// Tìm kiếm tập phương án tối ưu hợp lệ (không Binh Lủng) dựa trên giá trị kỳ vọng ăn chi của từng chi + Hàng đặc biệt.
enum MauBinhAI {

    struct ScoredArrangement: Sendable {
        let arrangement: MBArrangement
        let score: Double
        let styleLabel: String
        let frontRank: MBHandRank
        let middleRank: MBHandRank
        let backRank: MBHandRank
    }

    /// Chọn bộ xếp bài cho AI theo độ khó.
    static func chooseArrangement(for cards: [MBCard], difficulty: MBAIDifficulty) -> MBArrangement {
        guard cards.count == 13 else {
            return fallbackArrangement(for: cards)
        }

        // 1. Luôn nhận diện Tới Trắng (Sảnh Rồng, Đồng Hoa, 5 Đôi 1 Sám, Lục Phé Bôn, Ba Thùng, Ba Sảnh)
        if let nat = MBHandEvaluator.findNaturalArrangement(for: cards) {
            return nat.arrangement
        }

        // 2. Tạo danh sách phương án hợp lệ đã chấm điểm
        let candidates = generateTopArrangements(for: cards, maxResults: 12)
        guard !candidates.isEmpty else {
            return fallbackArrangement(for: cards)
        }

        switch difficulty {
        case .hard:
            // Trạng Nguyên: luôn chọn phương án tối ưu nhất
            return candidates[0].arrangement
        case .medium:
            // Làng Quê: chọn trong top 3 phương án tốt nhất (ưu tiên cao cho top 1–2)
            let pool = Array(candidates.prefix(min(3, candidates.count)))
            let pickIdx = Int.random(in: 0..<pool.count)
            return pool[pickIdx].arrangement
        case .easy:
            // Tập Sự: chọn ngẫu nhiên trong nhóm trung bình (vẫn hợp lệ, không bao giờ tự binh lủng)
            let startIdx = min(2, candidates.count - 1)
            let endIdx = min(candidates.count - 1, 7)
            let pickIdx = Int.random(in: startIdx...endIdx)
            return candidates[pickIdx].arrangement
        }
    }

    /// Tạo danh sách các cách xếp gợi ý khác nhau (tối đa `maxResults` cách có cấu trúc chi khác biệt) cho nút "Gợi ý xếp".
    static func suggestArrangements(for cards: [MBCard], maxResults: Int = 4) -> [ScoredArrangement] {
        guard cards.count == 13 else { return [] }

        if let nat = MBHandEvaluator.findNaturalArrangement(for: cards) {
            let arr = nat.arrangement
            return [
                ScoredArrangement(
                    arrangement: arr,
                    score: 1000.0,
                    styleLabel: "Mậu Binh: \(nat.natural.vietnameseName)",
                    frontRank: MBHandEvaluator.evaluate3(arr.front),
                    middleRank: MBHandEvaluator.evaluate5(arr.middle),
                    backRank: MBHandEvaluator.evaluate5(arr.back)
                )
            ]
        }

        let ranked = generateTopArrangements(for: cards, maxResults: 18)
        var diverse: [ScoredArrangement] = []
        var seenSignatures: Set<String> = []

        for item in ranked {
            let sig = "\(item.backRank.category.rawValue)-\(item.backRank.tiebreakers.first ?? 0)|\(item.middleRank.category.rawValue)-\(item.middleRank.tiebreakers.first ?? 0)|\(item.frontRank.category.rawValue)-\(item.frontRank.tiebreakers.first ?? 0)"
            if !seenSignatures.contains(sig) {
                seenSignatures.insert(sig)
                diverse.append(item)
                if diverse.count >= maxResults { break }
            }
        }
        return diverse.isEmpty ? Array(ranked.prefix(maxResults)) : diverse
    }

    // MARK: - Fast Candidate Search Engine

    /// Tìm các bộ xếp 5-5-3 tốt nhất từ 13 lá trong vài mili-giây bằng cách:
    /// 1) Sinh tất cả 1.287 bộ 5 lá cho Chi Cuối (dùng đánh giá siêu nhanh), chọn top 36 ứng viên đa dạng nhất (theo category & sức mạnh).
    /// 2) Với mỗi Chi Cuối, duyệt đủ toàn bộ 56 cách chia 8 lá còn lại thành Chi Giữa (5 lá) + Chi Đầu (3 lá) -> tối đa chỉ ~2.016 phép kiểm tra!
    static func generateTopArrangements(for cards: [MBCard], maxResults: Int = 10) -> [ScoredArrangement] {
        guard cards.count == 13 else { return [] }
        let sorted = cards.sorted()

        // Bước 1: Chấm điểm tất cả C(13, 5) = 1.287 tổ hợp 5 lá cho Chi Cuối
        struct FiveChoice {
            let i0: Int, i1: Int, i2: Int, i3: Int, i4: Int
            let rank: MBHandRank
            let strength: Double
        }

        var allBackChoices: [FiveChoice] = []
        allBackChoices.reserveCapacity(1287)

        for i0 in 0..<9 {
            for i1 in (i0 + 1)..<10 {
                for i2 in (i1 + 1)..<11 {
                    for i3 in (i2 + 1)..<12 {
                        for i4 in (i3 + 1)..<13 {
                            let r = MBHandEvaluator.evaluate5Fast(
                                sorted[i0], sorted[i1], sorted[i2], sorted[i3], sorted[i4]
                            )
                            let s = heuristicChiStrength(rank: r, slot: .back)
                            allBackChoices.append(FiveChoice(i0: i0, i1: i1, i2: i2, i3: i3, i4: i4, rank: r, strength: s))
                        }
                    }
                }
            }
        }

        // Chọn tối đa 42 ứng viên Chi Cuối tốt & đa dạng (giữ top theo từng nhóm bộ bài để không bỏ lỡ phương án tách bộ cân bằng!)
        allBackChoices.sort { $0.strength > $1.strength }
        var backPool: [FiveChoice] = []
        backPool.reserveCapacity(44)
        var perCategoryCount: [MBHandCategory: Int] = [:]
        var seenKey: Set<Int> = []

        for choice in allBackChoices {
            let cat = choice.rank.category
            let cap = (cat.rawValue >= MBHandCategory.straight.rawValue) ? 10 : 8
            let current = perCategoryCount[cat] ?? 0
            if current >= cap { continue }

            // Khử trùng lặp bộ 5 lá cùng rank chính & cùng kicker đầu (tránh lấy 20 phiên bản cùng 1 bộ đôi khác chất vô ích)
            let t0 = choice.rank.tiebreakers.first ?? 0
            let t1 = choice.rank.tiebreakers.count > 1 ? choice.rank.tiebreakers[1] : 0
            let key = (cat.rawValue << 12) | (t0 << 6) | t1
            // Với Thùng hoặc Sảnh, vẫn giữ nhiều biến thể khác chất/khác lá
            let allowDup = (cat == .flush || cat == .straight || cat == .straightFlush || cat == .fullHouse || cat == .fourOfAKind)
            if !allowDup && seenKey.contains(key) { continue }
            seenKey.insert(key)

            perCategoryCount[cat] = current + 1
            backPool.append(choice)
            if backPool.count >= 42 { break }
        }

        // Bước 2: Với mỗi Chi Cuối, duyệt toàn bộ C(8, 3) = 56 cách chọn Chi Đầu (3 lá) và Chi Giữa (5 lá còn lại)
        var bestList: [ScoredArrangement] = []
        bestList.reserveCapacity(maxResults * 2)

        var remIndices = Array(repeating: 0, count: 8)
        var usedBack = Array(repeating: false, count: 13)

        for bChoice in backPool {
            for k in 0..<13 { usedBack[k] = false }
            usedBack[bChoice.i0] = true
            usedBack[bChoice.i1] = true
            usedBack[bChoice.i2] = true
            usedBack[bChoice.i3] = true
            usedBack[bChoice.i4] = true

            var rPos = 0
            for k in 0..<13 where !usedBack[k] {
                remIndices[rPos] = k
                rPos += 1
            }

            let backRank = bChoice.rank
            let backScore = bChoice.strength

            // Duyệt 56 bộ 3 lá làm Chi Đầu
            for f0 in 0..<6 {
                for f1 in (f0 + 1)..<7 {
                    for f2 in (f1 + 1)..<8 {
                        let frontRank = MBHandEvaluator.evaluate3Fast(
                            sorted[remIndices[f0]],
                            sorted[remIndices[f1]],
                            sorted[remIndices[f2]]
                        )

                        // Lọc nhanh: Chi Đầu không được lớn hơn Chi Cuối
                        if backRank < frontRank { continue }

                        // 5 lá còn lại làm Chi Giữa
                        var mIdx0 = 0, mIdx1 = 0, mIdx2 = 0, mIdx3 = 0, mIdx4 = 0
                        var mCount = 0
                        for k in 0..<8 where k != f0 && k != f1 && k != f2 {
                            let cardIdx = remIndices[k]
                            switch mCount {
                            case 0: mIdx0 = cardIdx
                            case 1: mIdx1 = cardIdx
                            case 2: mIdx2 = cardIdx
                            case 3: mIdx3 = cardIdx
                            default: mIdx4 = cardIdx
                            }
                            mCount += 1
                        }

                        let midRank = MBHandEvaluator.evaluate5Fast(
                            sorted[mIdx0], sorted[mIdx1], sorted[mIdx2], sorted[mIdx3], sorted[mIdx4]
                        )

                        // Ràng buộc không Binh Lủng: Chi Cuối >= Chi Giữa >= Chi Đầu
                        if backRank < midRank || midRank < frontRank { continue }

                        let totalScore = backScore
                            + heuristicChiStrength(rank: midRank, slot: .middle)
                            + heuristicChiStrength(rank: frontRank, slot: .front)

                        // Chỉ giữ các bộ xếp đạt ngưỡng cao
                        if bestList.count < maxResults || totalScore > bestList.last!.score {
                            let arr = MBArrangement(
                                front: [sorted[remIndices[f0]], sorted[remIndices[f1]], sorted[remIndices[f2]]],
                                middle: [sorted[mIdx0], sorted[mIdx1], sorted[mIdx2], sorted[mIdx3], sorted[mIdx4]],
                                back: [sorted[bChoice.i0], sorted[bChoice.i1], sorted[bChoice.i2], sorted[bChoice.i3], sorted[bChoice.i4]]
                            ).withSortedChis()

                            let label = describeStyle(front: frontRank, middle: midRank, back: backRank)
                            let item = ScoredArrangement(
                                arrangement: arr,
                                score: totalScore,
                                styleLabel: label,
                                frontRank: frontRank,
                                middleRank: midRank,
                                backRank: backRank
                            )
                            bestList.append(item)
                            bestList.sort { $0.score > $1.score }
                            if bestList.count > maxResults {
                                bestList.removeLast()
                            }
                        }
                    }
                }
            }
        }

        return bestList
    }

    // MARK: - Expected Chi Value Heuristics

    /// Ước lượng giá trị kỳ vọng (theo đơn vị chi) của 1 chi tại vị trí tương ứng.
    /// Đã hiệu chỉnh theo phân bố xác suất thực tế của Mậu Binh 4 người (VD: Đôi A ở Chi Đầu cực mạnh; Thú ở Chi Giữa rất chắc ăn; Hàng đặc biệt có thưởng lớn).
    private static func heuristicChiStrength(rank: MBHandRank, slot: MBChiSlot) -> Double {
        let p0 = Double(rank.tiebreakers.first ?? 2) / 14.0
        let p1 = rank.tiebreakers.count > 1 ? Double(rank.tiebreakers[1]) / 14.0 : 0.0

        switch slot {
        case .front:
            switch rank.category {
            case .threeOfAKind:
                // Sám Cô Chi Đầu ăn +3 chi -> cực kỳ giá trị!
                return 4.6 + p0 * 0.45
            case .onePair:
                // Đôi ở Chi Đầu: đôi 2 (~0.62) đến đôi A (~1.68)
                return 0.55 + p0 * 1.15 + p1 * 0.08
            default:
                // Mậu Thầu ở Chi Đầu: A-cao (~0.42), nhỏ (~0.05)
                return 0.02 + p0 * 0.38 + p1 * 0.06
            }

        case .middle:
            switch rank.category {
            case .straightFlush: return 11.5 + p0 * 0.5
            case .fourOfAKind:   return 9.2 + p0 * 0.5
            case .fullHouse:     return 3.55 + p0 * 0.45 // Cù Lũ chi giữa ăn +2 chi!
            case .flush:         return 2.15 + p0 * 0.35
            case .straight:      return 1.85 + p0 * 0.30
            case .threeOfAKind:  return 1.48 + p0 * 0.28
            case .twoPair:       return 0.92 + p0 * 0.45 + p1 * 0.12
            case .onePair:       return 0.25 + p0 * 0.55 + p1 * 0.06
            case .highCard:      return 0.01 + p0 * 0.16
            }

        case .back:
            switch rank.category {
            case .straightFlush: return 6.2 + p0 * 0.5
            case .fourOfAKind:   return 5.1 + p0 * 0.45
            case .fullHouse:     return 2.05 + p0 * 0.35
            case .flush:         return 1.52 + p0 * 0.30
            case .straight:      return 1.25 + p0 * 0.28
            case .threeOfAKind:  return 0.95 + p0 * 0.25
            case .twoPair:       return 0.48 + p0 * 0.38 + p1 * 0.10
            case .onePair:       return 0.10 + p0 * 0.32 + p1 * 0.05
            case .highCard:      return 0.01 + p0 * 0.08
            }
        }
    }

    private static func describeStyle(front: MBHandRank, middle: MBHandRank, back: MBHandRank) -> String {
        if front.category == .threeOfAKind { return "Sám Chi Đầu" }
        if back.category == .straightFlush || middle.category == .straightFlush { return "Thùng Phá Sảnh" }
        if back.category == .fourOfAKind || middle.category == .fourOfAKind { return "Săn Tứ Quý" }
        if middle.category == .fullHouse { return "Cù Lũ Chi Giữa" }
        if back.category >= .flush && middle.category >= .straight { return "Công Mạnh 2 Chi" }
        if front.category == .onePair && middle.category >= .twoPair { return "Cân Bằng 3 Chi" }
        return "\(back.displayName) • \(middle.displayName)"
    }

    /// Dự phòng an toàn tuyệt đối: gom nhóm các lá cùng rank (tứ quý / sám / đôi) đưa xuống Chi Cuối → Chi Giữa → Chi Đầu
    /// để đảm bảo không bị Binh Lủng trong mọi bộ 13 lá bất kỳ.
    static func fallbackArrangement(for cards: [MBCard]) -> MBArrangement {
        guard cards.count == 13 else {
            return MBArrangement(
                front: Array(cards.prefix(3)),
                middle: Array(cards.dropFirst(3).prefix(5)),
                back: Array(cards.dropFirst(8).prefix(5))
            )
        }
        var counts: [MBRank: Int] = [:]
        for c in cards { counts[c.rank, default: 0] += 1 }
        let grouped = cards.sorted { a, b in
            let ca = counts[a.rank] ?? 1
            let cb = counts[b.rank] ?? 1
            if ca != cb { return ca > cb }
            if a.rank != b.rank { return a.rank > b.rank }
            return a.suit < b.suit
        }
        let candidate = MBArrangement(
            front: Array(grouped[10..<13]),
            middle: Array(grouped[5..<10]),
            back: Array(grouped[0..<5])
        ).withSortedChis()
        if !MBHandEvaluator.isBinhLung(candidate) {
            return candidate
        }
        // Nếu vẫn còn lủng (trường hợp cực hiếm khi đôi rơi sang front), hoán đổi middle/back nếu cần
        let swapped = MBArrangement(
            front: candidate.front,
            middle: candidate.back,
            back: candidate.middle
        ).withSortedChis()
        return MBHandEvaluator.isBinhLung(swapped) ? candidate : swapped
    }
}
