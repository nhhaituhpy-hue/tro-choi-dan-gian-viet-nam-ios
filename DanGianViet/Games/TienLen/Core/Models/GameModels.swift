import Foundation

/// Độ khó của 3 người chơi máy AI quanh chiếu cói.
enum TLAIDifficulty: String, CaseIterable, Codable, Identifiable, Sendable {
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
        case .easy: return "Đánh thoải mái, dễ làm quen luật"
        case .medium: return "Biết giữ sảnh, đôi & săn chặt heo"
        case .hard: return "Tính bài sâu, né úng heo & bắt bài sắc bén"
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

/// Lý do Tới Trắng (ăn trắng ngay khi chia 13 lá).
enum InstantWinReason: Equatable, Sendable {
    case dragonStraight // Sảnh rồng 3 → A
    case fourTwos       // Tứ quý Heo
    case sixPairs       // 6 Đôi

    var title: String {
        switch self {
        case .dragonStraight: return "TỚI TRẮNG • SẢNH RỒNG!"
        case .fourTwos: return "TỚI TRẮNG • TỨ QUÝ HEO!"
        case .sixPairs: return "TỚI TRẮNG • 6 ĐÔI!"
        }
    }
}

/// Kết quả kiểm tra tính hợp lệ của một nước đánh.
enum MoveValidation: Equatable, Sendable {
    case valid(isChop: Bool, chopAmountK: Int, isOutOfTurnFourPair: Bool)
    case invalid(reason: String)

    var isValid: Bool {
        if case .valid = self { return true }
        return false
    }
}

/// Trạng thái từng người chơi tại bàn 4 người (0 = Bạn ở dưới, 1 = Phải, 2 = Trên, 3 = Trái).
struct PlayerState: Identifiable, Equatable, Sendable {
    let seatIndex: Int
    var name: String
    let isHuman: Bool
    var hand: [Card]
    /// Điểm vui offline tính bằng nghìn (k), khởi đầu 500k mỗi người.
    var scoreK: Int
    var hasPassedCurrentTrick: Bool = false
    /// Thứ hạng khi về hết bài trong ván hiện tại (1 = Nhất, 2 = Nhì, 3 = Ba, 4 = Bét).
    var finishRank: Int? = nil
    /// Tổng số lá đã đánh ra trong ván hiện tại (0 khi hết ván -> bị Cóng!).
    var cardsPlayedCount: Int = 0
    /// Luật chống ép phe: Giá trị tiền (k) của con Heo/Đôi Heo cao nhất mà người chơi này ĐÃ BỎ QUA KHÔNG CHẶT
    /// dù đang có hàng chặt được trong vòng hiện tại. Muốn chặt heo sau trong cùng vòng thì heo sau PHẢI > mức này!
    var skippedHeoValueK: Int = 0

    var id: Int { seatIndex }
    var isFinished: Bool { finishRank != nil }
}

/// Ghi nhận một pha chặt heo / chặt chồng diễn ra trong ván.
struct ChopRecord: Identifiable, Equatable, Sendable {
    let id = UUID()
    let chopperIndex: Int
    let victimIndex: Int
    let amountK: Int
    let summary: String
}

/// Trạng thái một vòng đánh (trick) hiện tại trên chiếu cói.
struct TrickState: Equatable, Sendable {
    var lastCombo: CardCombo? = nil
    var lastPlayerIndex: Int? = nil
    var playedHistory: [(playerIndex: Int, combo: CardCombo)] = []

    /// Tích lũy chuỗi chặt chồng trong vòng hiện tại (chỉ chốt trả tiền khi vòng chặt kết thúc hoặc bị đè).
    var activeChopChainAmountK: Int = 0
    var activeChopVictimIndex: Int? = nil
    var activeChopChopperIndex: Int? = nil

    static func == (lhs: TrickState, rhs: TrickState) -> Bool {
        lhs.lastCombo == rhs.lastCombo &&
        lhs.lastPlayerIndex == rhs.lastPlayerIndex &&
        lhs.activeChopChainAmountK == rhs.activeChopChainAmountK &&
        lhs.activeChopVictimIndex == rhs.activeChopVictimIndex &&
        lhs.activeChopChopperIndex == rhs.activeChopChopperIndex &&
        lhs.playedHistory.count == rhs.playedHistory.count
    }

    var isEmpty: Bool { lastCombo == nil }
}

/// Chi tiết tổng kết cộng/trừ điểm vui (k) của từng người sau một ván.
struct PlayerRoundSummary: Identifiable, Equatable, Sendable {
    let seatIndex: Int
    let name: String
    let finishRank: Int // 1..4
    let rankDeltaK: Int
    let chopDeltaK: Int
    let ungDeltaK: Int
    let congDeltaK: Int
    let totalDeltaK: Int
    let ungNotes: [String]
    let isCong: Bool
    let instantWinReason: InstantWinReason?

    var id: Int { seatIndex }

    var rankLabel: String {
        switch finishRank {
        case 1: return "NHẤT"
        case 2: return "NHÌ"
        case 3: return "BA"
        default: return "BÉT"
        }
    }
}

/// Toàn bộ bảng tổng kết cuối ván.
struct RoundSettlement: Equatable, Sendable {
    let roundNumber: Int
    let winnerSeatIndex: Int
    let instantWinReason: InstantWinReason?
    let entries: [PlayerRoundSummary]
    let chopEvents: [ChopRecord]
}
