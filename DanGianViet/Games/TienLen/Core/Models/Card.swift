import Foundation

/// Chất bài theo đúng thứ tự Tiến Lên Miền Nam: Bích (♠) < Chuồn (♣) < Rô (♦) < Cơ (♥).
enum Suit: Int, CaseIterable, Comparable, Codable, Hashable, Sendable {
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

    static func < (lhs: Suit, rhs: Suit) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

/// Giá trị lá bài trong Tiến Lên Miền Nam: 3 nhỏ nhất, 2 (Heo) lớn nhất.
enum Rank: Int, CaseIterable, Comparable, Codable, Hashable, Sendable {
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
    case two = 15

    var label: String {
        switch self {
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
        case .two: return "2"
        }
    }

    static func < (lhs: Rank, rhs: Rank) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

/// Một lá bài Tây 52 lá chuẩn Tiến Lên Miền Nam.
struct Card: Identifiable, Comparable, Codable, Hashable, Sendable {
    let rank: Rank
    let suit: Suit

    var id: Int { rank.rawValue * 4 + suit.rawValue }

    var isTwo: Bool { rank == .two }
    var isRed: Bool { suit.isRed }
    var isBlackTwo: Bool { isTwo && !isRed }
    var isRedTwo: Bool { isTwo && isRed }
    var isThreeOfSpades: Bool { rank == .three && suit == .spades }

    /// Giá trị điểm chặt / úng của lá Heo (tính theo đơn vị `k`): Heo đen = 10k, Heo đỏ = 20k, lá thường = 0.
    var heoValueK: Int {
        guard isTwo else { return 0 }
        return isRed ? 20 : 10
    }

    var shortText: String {
        "\(rank.label)\(suit.symbol)"
    }

    static func < (lhs: Card, rhs: Card) -> Bool {
        if lhs.rank != rhs.rank {
            return lhs.rank < rhs.rank
        }
        return lhs.suit < rhs.suit
    }

    /// Bộ bài tiêu chuẩn 52 lá.
    static let standardDeck: [Card] = {
        var deck: [Card] = []
        deck.reserveCapacity(52)
        for rank in Rank.allCases {
            for suit in Suit.allCases {
                deck.append(Card(rank: rank, suit: suit))
            }
        }
        return deck
    }()
}
