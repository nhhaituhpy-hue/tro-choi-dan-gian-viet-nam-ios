import Foundation

/// Chất bài Tây trong Mậu Binh (không phân biệt độ lớn chất khi so chi — chỉ dùng để xét Thùng & Đồng Hoa).
enum MBSuit: Int, CaseIterable, Comparable, Codable, Hashable, Sendable {
    case spades = 0
    case clubs = 1
    case diamonds = 2
    case hearts = 3

    var symbol: String {
        switch self {
        case .spades: return "♠"
        case .clubs: return "♣"
        case .diamonds: return "♦"
        case .hearts: return "♥"
        }
    }

    var vietnameseName: String {
        switch self {
        case .spades: return "Bích"
        case .clubs: return "Chuồn"
        case .diamonds: return "Rô"
        case .hearts: return "Cơ"
        }
    }

    var isRed: Bool {
        self == .diamonds || self == .hearts
    }

    static func < (lhs: MBSuit, rhs: MBSuit) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

/// Giá trị lá bài chuẩn Mậu Binh (Binh Xập Xám): 2 nhỏ nhất, Át (A) lớn nhất!
enum MBRank: Int, CaseIterable, Comparable, Codable, Hashable, Sendable {
    case two = 2
    case three = 3
    case four = 4
    case five = 5
    case six = 6
    case seven = 7
    case eight = 8
    case nine = 9
    case ten = 10
    case jack = 11
    case queen = 12
    case king = 13
    case ace = 14

    var label: String {
        switch self {
        case .two: return "2"
        case .three: return "3"
        case .four: return "4"
        case .five: return "5"
        case .six: return "6"
        case .seven: return "7"
        case .eight: return "8"
        case .nine: return "9"
        case .ten: return "10"
        case .jack: return "J"
        case .queen: return "Q"
        case .king: return "K"
        case .ace: return "A"
        }
    }

    static func < (lhs: MBRank, rhs: MBRank) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

/// Một lá bài Tây 52 lá chuẩn Mậu Binh (2 < 3 < ... < K < A).
struct MBCard: Identifiable, Comparable, Codable, Hashable, Sendable {
    let rank: MBRank
    let suit: MBSuit

    var id: Int { rank.rawValue * 4 + suit.rawValue }
    var isRed: Bool { suit.isRed }
    var isAce: Bool { rank == .ace }

    var shortText: String {
        "\(rank.label)\(suit.symbol)"
    }

    static func < (lhs: MBCard, rhs: MBCard) -> Bool {
        if lhs.rank != rhs.rank {
            return lhs.rank < rhs.rank
        }
        return lhs.suit < rhs.suit
    }

    /// Bộ bài Tây tiêu chuẩn 52 lá.
    static let standardDeck: [MBCard] = {
        var deck: [MBCard] = []
        deck.reserveCapacity(52)
        for rank in MBRank.allCases {
            for suit in MBSuit.allCases {
                deck.append(MBCard(rank: rank, suit: suit))
            }
        }
        return deck
    }()
}

/// 3 chi xếp bài của mỗi người chơi trong Mậu Binh.
enum MBChiSlot: Int, CaseIterable, Identifiable, Codable, Sendable {
    case front = 0  // Chi Đầu: 3 lá
    case middle = 1 // Chi Giữa: 5 lá
    case back = 2   // Chi Cuối: 5 lá

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .front: return "Chi Đầu"
        case .middle: return "Chi Giữa"
        case .back: return "Chi Cuối"
        }
    }

    var shortTitle: String {
        switch self {
        case .front: return "Chi 1 (3 lá)"
        case .middle: return "Chi 2 (5 lá)"
        case .back: return "Chi 3 (5 lá)"
        }
    }

    var expectedCount: Int {
        self == .front ? 3 : 5
    }
}

/// 9 bậc độ mạnh của 1 chi trong Mậu Binh từ yếu đến mạnh.
enum MBHandCategory: Int, Comparable, Codable, Hashable, Sendable {
    case highCard = 0      // Mậu Thầu
    case onePair = 1       // Đôi
    case twoPair = 2       // Thú (2 Đôi)
    case threeOfAKind = 3  // Sám Cô
    case straight = 4      // Sảnh
    case flush = 5         // Thùng
    case fullHouse = 6     // Cù Lũ
    case fourOfAKind = 7   // Tứ Quý
    case straightFlush = 8 // Thùng Phá Sảnh

    var vietnameseName: String {
        switch self {
        case .highCard: return "Mậu Thầu"
        case .onePair: return "Đôi"
        case .twoPair: return "Thú"
        case .threeOfAKind: return "Sám Cô"
        case .straight: return "Sảnh"
        case .flush: return "Thùng"
        case .fullHouse: return "Cù Lũ"
        case .fourOfAKind: return "Tứ Quý"
        case .straightFlush: return "Thùng Phá Sảnh"
        }
    }

    var isHighlight: Bool {
        rawValue >= MBHandCategory.straight.rawValue
    }

    static func < (lhs: MBHandCategory, rhs: MBHandCategory) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

/// Kết quả định giá 1 chi (3 lá hoặc 5 lá) để so sánh trực tiếp theo chuẩn Mậu Binh (chỉ so giá trị, không so chất).
struct MBHandRank: Comparable, Equatable, Hashable, Sendable {
    let category: MBHandCategory
    /// Danh sách giá trị rank (2...14) sắp xếp theo thứ tự ưu tiên so bài (VD: Cù lũ 9-9-9-K-K -> [9, 13]).
    let tiebreakers: [Int]

    static func < (lhs: MBHandRank, rhs: MBHandRank) -> Bool {
        if lhs.category != rhs.category {
            return lhs.category < rhs.category
        }
        let maxLen = max(lhs.tiebreakers.count, rhs.tiebreakers.count)
        for i in 0..<maxLen {
            let l = i < lhs.tiebreakers.count ? lhs.tiebreakers[i] : 0
            let r = i < rhs.tiebreakers.count ? rhs.tiebreakers[i] : 0
            if l != r { return l < r }
        }
        return false
    }

    private static func rankLabel(_ raw: Int) -> String {
        MBRank(rawValue: raw)?.label ?? "\(raw)"
    }

    var displayName: String {
        let primary = tiebreakers.first.map(Self.rankLabel) ?? ""
        switch category {
        case .highCard:
            return primary.isEmpty ? "Mậu Thầu" : "Mậu Thầu \(primary)"
        case .onePair:
            return primary.isEmpty ? "Đôi" : "Đôi \(primary)"
        case .twoPair:
            if tiebreakers.count >= 2 {
                return "Thú \(Self.rankLabel(tiebreakers[0]))-\(Self.rankLabel(tiebreakers[1]))"
            }
            return "Thú"
        case .threeOfAKind:
            return primary.isEmpty ? "Sám Cô" : "Sám \(primary)"
        case .straight:
            if tiebreakers.first == 14 { return "Sảnh Thượng" }
            if tiebreakers.first == 5 { return "Sảnh Hạ" }
            return primary.isEmpty ? "Sảnh" : "Sảnh \(primary)"
        case .flush:
            return primary.isEmpty ? "Thùng" : "Thùng \(primary)"
        case .fullHouse:
            return primary.isEmpty ? "Cù Lũ" : "Cù Lũ \(primary)"
        case .fourOfAKind:
            return primary.isEmpty ? "Tứ Quý" : "Tứ Quý \(primary)"
        case .straightFlush:
            if tiebreakers.first == 14 { return "Thùng Phá Sảnh Thượng" }
            return "Thùng Phá Sảnh"
        }
    }
}

/// Các trường hợp Mậu Binh Tới Trắng (Ăn Trắng ngay không cần so 3 chi).
enum MBNaturalHand: Int, Comparable, Codable, Hashable, Sendable {
    case threeStraights = 1     // Ba Sảnh (Chi 3 sảnh 5, Chi 2 sảnh 5, Chi 1 sảnh 3) -> +3 chi/nhà
    case threeFlushes = 2       // Ba Thùng (Chi 3 thùng 5, Chi 2 thùng 5, Chi 1 thùng 3) -> +3 chi/nhà
    case sixPairs = 3           // Lục Phé Bôn (6 đôi + 1 lá lẻ) -> +3 chi/nhà
    case fivePairsOneTriple = 4 // Năm Đôi Một Sám -> +6 chi/nhà
    case sameColor13 = 5        // Đồng Hoa 13 Lá (13 lá cùng màu đỏ hoặc cùng màu đen) -> +10 chi/nhà
    case dragonStraight = 6     // Sảnh Rồng (2 → A khác chất) -> +12 chi/nhà
    case dragonFlush = 7        // Sảnh Rồng Đồng Hoa (2 → A cùng chất) -> +26 chi/nhà

    var vietnameseName: String {
        switch self {
        case .threeStraights: return "Ba Sảnh"
        case .threeFlushes: return "Ba Thùng"
        case .sixPairs: return "Lục Phé Bôn"
        case .fivePairsOneTriple: return "5 Đôi 1 Sám"
        case .sameColor13: return "Đồng Hoa 13 Lá"
        case .dragonStraight: return "Sảnh Rồng"
        case .dragonFlush: return "Sảnh Rồng Đồng Hoa"
        }
    }

    var chiPerOpponent: Int {
        switch self {
        case .threeStraights: return 3
        case .threeFlushes: return 3
        case .sixPairs: return 3
        case .fivePairsOneTriple: return 6
        case .sameColor13: return 10
        case .dragonStraight: return 12
        case .dragonFlush: return 26
        }
    }

    static func < (lhs: MBNaturalHand, rhs: MBNaturalHand) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

/// Bộ xếp 3 chi (3 + 5 + 5 = 13 lá) của 1 người chơi.
struct MBArrangement: Equatable, Hashable, Sendable {
    var front: [MBCard]  // 3 lá (Chi Đầu)
    var middle: [MBCard] // 5 lá (Chi Giữa)
    var back: [MBCard]   // 5 lá (Chi Cuối)

    var allCards: [MBCard] {
        front + middle + back
    }

    var isValidCounts: Bool {
        front.count == 3 && middle.count == 5 && back.count == 5
    }

    func cards(for slot: MBChiSlot) -> [MBCard] {
        switch slot {
        case .front: return front
        case .middle: return middle
        case .back: return back
        }
    }

    mutating func setCards(_ cards: [MBCard], for slot: MBChiSlot) {
        switch slot {
        case .front: front = cards
        case .middle: middle = cards
        case .back: back = cards
        }
    }

    /// Trả về bản sao với các lá trong từng chi được sắp xếp đẹp mắt (nhóm bộ trước, sau đó theo giá trị tăng/giảm).
    func withSortedChis() -> MBArrangement {
        MBArrangement(
            front: MBHandEvaluator.sortCardsForDisplay(front),
            middle: MBHandEvaluator.sortCardsForDisplay(middle),
            back: MBHandEvaluator.sortCardsForDisplay(back)
        )
    }
}

/// Độ khó của 3 người chơi máy AI quanh bàn Mậu Binh.
enum MBAIDifficulty: String, CaseIterable, Codable, Identifiable, Sendable {
    case easy
    case medium
    case hard

    var id: String { rawValue }

    var title: String {
        switch self {
        case .easy: return "Tập Sự"
        case .medium: return "Làng Quê"
        case .hard: return "Trạng Nguyên"
        }
    }

    var subtitle: String {
        switch self {
        case .easy: return "Xếp bài cơ bản, dễ làm quen luật 3 chi"
        case .medium: return "Biết giữ thùng, sảnh & cân đối chi giữa"
        case .hard: return "Tối ưu xác suất ăn chi, săn hàng & né binh lủng"
        }
    }

    var iconName: String {
        switch self {
        case .easy: return "leaf.fill"
        case .medium: return "flame.fill"
        case .hard: return "crown.fill"
        }
    }
}

/// Chế độ thời gian xếp bài (có thể chọn thư thả không giới hạn hoặc đếm ngược).
enum MBTimerMode: String, CaseIterable, Codable, Identifiable, Sendable {
    case unlimited
    case relaxed60
    case fast45

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .unlimited: return "Thư thả"
        case .relaxed60: return "60 giây"
        case .fast45: return "45 giây"
        }
    }

    var seconds: Int? {
        switch self {
        case .unlimited: return nil
        case .relaxed60: return 60
        case .fast45: return 45
        }
    }
}

/// Trạng thái từng người chơi tại bàn 4 người (0 = Bạn ở dưới, 1 = Phải, 2 = Trên, 3 = Trái).
struct MBPlayerState: Identifiable, Equatable, Sendable {
    let seatIndex: Int
    var name: String
    let isHuman: Bool
    /// Điểm vui offline tính bằng nghìn (k), khởi đầu 500k mỗi người (1 chi = 5k).
    var scoreK: Int
    var arrangement: MBArrangement
    var isReady: Bool = false

    var id: Int { seatIndex }
}

/// Kết quả so bài giữa 2 người chơi (seatA đối với seatB).
struct MBPairwiseComparison: Equatable, Sendable {
    let seatA: Int
    let seatB: Int
    let frontChiForA: Int
    let middleChiForA: Int
    let backChiForA: Int
    /// Chênh lệch tổng chi của seatA trước seatB (đã tính Hàng đặc biệt, Sập 3 chi ×2, Binh Lủng hoặc Tới Trắng).
    let totalChiForA: Int
    let isSweepByA: Bool // A thắng trắng cả 3 chi trước B (Sập 3 chi)
    let isSweepByB: Bool // B thắng trắng cả 3 chi trước A
    let specialNotes: [String]
}

/// Tổng kết 1 ván cho từng người chơi.
struct MBPlayerRoundSummary: Identifiable, Equatable, Sendable {
    let seatIndex: Int
    let name: String
    let arrangement: MBArrangement
    let frontRank: MBHandRank
    let middleRank: MBHandRank
    let backRank: MBHandRank
    let isBinhLung: Bool
    let naturalHand: MBNaturalHand?
    /// Tổng chi thắng/thua riêng từng chi trên cả 3 đối thủ (đã gồm hàng đặc biệt chi đó).
    let frontChiNet: Int
    let middleChiNet: Int
    let backChiNet: Int
    /// Chi cộng/trừ thêm do Sập 3 chi (×2), Sập Làng, Binh Lủng hoặc Tới Trắng.
    let bonusChiNet: Int
    let totalChiNet: Int
    /// Điểm vui đổi từ chi (1 chi = 5k).
    let scoreDeltaK: Int
    let isSapLang: Bool
    let sweptCount: Int
    let highlights: [String]

    var id: Int { seatIndex }
}

/// Toàn bộ bảng tổng kết cuối ván Mậu Binh.
struct MBRoundSettlement: Equatable, Sendable {
    static let kPerChi: Int = 5

    let roundNumber: Int
    let entries: [MBPlayerRoundSummary]
    let pairwiseResults: [MBPairwiseComparison]
    let hasAnyNaturalWin: Bool
    let sapLangSeatIndex: Int?
    let topWinnerSeatIndex: Int
}
