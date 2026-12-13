import Foundation

/// Loại bộ bài hợp lệ theo luật Tiến Lên Miền Nam tùy chỉnh:
/// - Cấm sảnh 3 lá: Sảnh bắt buộc tối thiểu từ 4 lá trở lên (VD: 3-4-5-6).
/// - Bộ ba (Sám cô, VD: 7-7-7) vẫn hợp lệ bình thường.
enum ComboKind: Equatable, Hashable, Sendable {
    case single
    case pair
    case triple
    case straight(length: Int)
    case threePairSequence
    case fourOfAKind
    case fourPairSequence

    var displayName: String {
        switch self {
        case .single: return "Rác"
        case .pair: return "Đôi"
        case .triple: return "Sám cô"
        case .straight(let len): return "Sảnh \(len) lá"
        case .threePairSequence: return "3 Đôi Thông"
        case .fourOfAKind: return "Tứ Quý"
        case .fourPairSequence: return "4 Đôi Thông"
        }
    }

    var isHang: Bool {
        switch self {
        case .threePairSequence, .fourOfAKind, .fourPairSequence:
            return true
        default:
            return false
        }
    }
}

/// Một bộ bài hợp lệ đã được chuẩn hóa (sắp xếp tăng dần).
struct CardCombo: Equatable, Hashable, Sendable {
    let kind: ComboKind
    let cards: [Card]

    var highestCard: Card {
        cards.last ?? Card(rank: .three, suit: .spades)
    }

    var isSingleHeo: Bool {
        kind == .single && highestCard.isTwo
    }

    var isPairOfHeo: Bool {
        kind == .pair && highestCard.isTwo
    }

    /// Tổng giá trị tiền chặt (đơn vị k) nếu bộ này là 1 Heo (10k/20k) hoặc Đôi Heo (20k/30k/40k).
    var heoTotalValueK: Int {
        guard isSingleHeo || isPairOfHeo else { return 0 }
        return cards.reduce(0) { $0 + $1.heoValueK }
    }

    /// Nhận diện và kiểm tra tính hợp lệ của tập lá bài người chơi chọn.
    /// Trả về `nil` nếu không phải bộ bài hợp lệ (kể cả sảnh 3 lá bị cấm theo luật!).
    static func detect(from rawCards: [Card]) -> CardCombo? {
        let cards = rawCards.sorted()
        let count = cards.count
        guard count > 0 else { return nil }

        // 1 lá: Rác / Heo lẻ
        if count == 1 {
            return CardCombo(kind: .single, cards: cards)
        }

        // 2 lá: Đôi
        if count == 2 {
            if cards[0].rank == cards[1].rank {
                return CardCombo(kind: .pair, cards: cards)
            }
            return nil
        }

        // 3 lá: CHỈ cho phép Sám cô (3 lá cùng số). CẤM sảnh 3 lá!
        if count == 3 {
            if cards[0].rank == cards[1].rank && cards[1].rank == cards[2].rank {
                return CardCombo(kind: .triple, cards: cards)
            }
            return nil
        }

        // 4 lá: Tứ quý hoặc Sảnh 4 lá
        if count == 4 {
            if cards.allSatisfy({ $0.rank == cards[0].rank }) {
                return CardCombo(kind: .fourOfAKind, cards: cards)
            }
            if isValidStraight(cards) {
                return CardCombo(kind: .straight(length: 4), cards: cards)
            }
            return nil
        }

        // 6 lá: 3 Đôi Thông hoặc Sảnh 6 lá
        if count == 6 {
            if isConsecutivePairs(cards, pairCount: 3) {
                return CardCombo(kind: .threePairSequence, cards: cards)
            }
            if isValidStraight(cards) {
                return CardCombo(kind: .straight(length: 6), cards: cards)
            }
            return nil
        }

        // 8 lá: 4 Đôi Thông hoặc Sảnh 8 lá
        if count == 8 {
            if isConsecutivePairs(cards, pairCount: 4) {
                return CardCombo(kind: .fourPairSequence, cards: cards)
            }
            if isValidStraight(cards) {
                return CardCombo(kind: .straight(length: 8), cards: cards)
            }
            return nil
        }

        // Các độ dài khác >= 4: Sảnh (5, 7, 9, 10, 11, 12 lá)
        if count >= 4 && isValidStraight(cards) {
            return CardCombo(kind: .straight(length: count), cards: cards)
        }

        return nil
    }

    /// Kiểm tra Sảnh hợp lệ: tối thiểu 4 lá liên tiếp, KHÔNG chứa Heo (2).
    private static func isValidStraight(_ sorted: [Card]) -> Bool {
        guard sorted.count >= 4 else { return false }
        if sorted.contains(where: \.isTwo) { return false }
        for i in 1..<sorted.count {
            if sorted[i].rank.rawValue != sorted[i - 1].rank.rawValue + 1 {
                return false
            }
        }
        return true
    }

    /// Kiểm tra N đôi thông liên tiếp (N = 3 hoặc 4), KHÔNG chứa Heo (2).
    private static func isConsecutivePairs(_ sorted: [Card], pairCount: Int) -> Bool {
        guard sorted.count == pairCount * 2 else { return false }
        if sorted.contains(where: \.isTwo) { return false }
        for p in 0..<pairCount {
            let a = sorted[p * 2]
            let b = sorted[p * 2 + 1]
            if a.rank != b.rank { return false }
            if p > 0 {
                let prevRank = sorted[(p - 1) * 2].rank
                if a.rank.rawValue != prevRank.rawValue + 1 {
                    return false
                }
            }
        }
        return true
    }
}
