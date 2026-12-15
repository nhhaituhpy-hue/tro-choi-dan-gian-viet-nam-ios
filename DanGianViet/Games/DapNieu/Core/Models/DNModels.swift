import Foundation
import SwiftUI

/// Hình thức chơi Đập Niêu Đất: Theo Mạng (3 mạng, trúng 10 cái liên tiếp hồi +1 mạng) hoặc Đếm Ngược 1 Phút.
enum DNPlayRule: String, CaseIterable, Identifiable, Codable, Hashable {
    case lives
    case timed60s

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .lives: return "Theo Mạng (3 ❤️)"
        case .timed60s: return "1 Phút (60s)"
        }
    }

    var shortName: String {
        switch self {
        case .lives: return "3 Mạng"
        case .timed60s: return "1 Phút"
        }
    }

    var description: String {
        switch self {
        case .lives: return "Có 3 mạng (hụt mất 1 mạng) • Trúng liên tiếp 10 niêu hồi +1 mạng!"
        case .timed60s: return "Chơi 60 giây • Hụt thoải mái • Trúng liên tiếp 10 niêu cộng +10 giây!"
        }
    }

    static let maxLives: Int = 3
    static let healStreakStep: Int = 10
    static let timedDurationSeconds: Double = 60.0
    static let timedBonusSeconds: Double = 10.0
}

/// Cấp độ tốc độ & độ đung đưa của Đập Niêu Đất.
enum DNDifficulty: String, CaseIterable, Identifiable, Codable, Hashable {
    case easy
    case medium
    case hard

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .easy: return "Bé Tập Chơi"
        case .medium: return "Hội Xuân"
        case .hard: return "Trạng Nguyên"
        }
    }

    var shortSubtitle: String {
        switch self {
        case .easy: return "Gậy chậm rãi • Dễ canh • Toàn niêu có quà bí mật"
        case .medium: return "Nhịp vừa vui • Lẫn niêu kho báu & niêu rơm bất ngờ"
        case .hard: return "Nhịp nhanh kịch tính • Niêu đung đưa mạnh • Thưởng lớn"
        }
    }

    var baseStrikerSpeed: Double {
        switch self {
        case .easy: return 0.38
        case .medium: return 0.56
        case .hard: return 0.76
        }
    }

    var hitRadius: Double {
        switch self {
        case .easy: return 0.088
        case .medium: return 0.072
        case .hard: return 0.060
        }
    }

    var potSwayAmplitude: Double {
        switch self {
        case .easy: return 0.012
        case .medium: return 0.026
        case .hard: return 0.042
        }
    }

    var potSwaySpeed: Double {
        switch self {
        case .easy: return 1.5
        case .medium: return 2.3
        case .hard: return 3.3
        }
    }

    var potsPerWave: Int {
        switch self {
        case .easy: return 4
        case .medium: return 5
        case .hard: return 5
        }
    }

    /// Số niêu rơm bí mật lẫn trong mỗi đợt (0 ở Bé Tập Chơi).
    var strawPotCount: Int {
        switch self {
        case .easy: return 0
        case .medium: return 1
        case .hard: return 1
        }
    }
}

/// Chế độ chơi Đập Niêu Đất: 1 Người hoặc 2 Người, kết hợp với hình thức (3 Mạng / 1 Phút) và cấp độ.
enum DNGameMode: Equatable, Hashable, Codable {
    case solo(rule: DNPlayRule, difficulty: DNDifficulty, playerName: String)
    case twoPlayers(rule: DNPlayRule, difficulty: DNDifficulty, player1Name: String, player2Name: String)

    var playRule: DNPlayRule {
        switch self {
        case .solo(let r, _, _), .twoPlayers(let r, _, _, _):
            return r
        }
    }

    var difficulty: DNDifficulty {
        switch self {
        case .solo(_, let d, _), .twoPlayers(_, let d, _, _):
            return d
        }
    }

    var isTwoPlayers: Bool {
        if case .twoPlayers = self { return true }
        return false
    }
}

/// Phần thưởng ẩn bên trong chiếc niêu đất (bên ngoài tất cả niêu đều giống hệt nhau để tạo bất ngờ!).
enum DNPotKind: String, Codable, Hashable {
    case clay   // Quà dân gian thường (+10 điểm)
    case gold   // Kho báu vàng bí mật (+25 điểm + hiệu ứng vàng rực rỡ!)
    case straw  // Niêu rơm bất ngờ (0 điểm, văng rơm vui nhộn, không mất mạng)

    var basePoints: Int {
        switch self {
        case .clay: return 10
        case .gold: return 25
        case .straw: return 0
        }
    }

    var isRewardPot: Bool {
        self != .straw
    }
}

/// 10 món quà tuổi thơ dân gian Việt Nam rơi ra khi bé đập vỡ niêu!
enum DNGift: String, CaseIterable, Identifiable, Codable, Hashable {
    case banhChung
    case denOngSao
    case toHe
    case dieuGiay
    case chongChong
    case trongCom
    case keoKeo
    case hoaMai
    case denLong
    case dauLan

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .banhChung: return "Bánh Chưng"
        case .denOngSao: return "Đèn Ông Sao"
        case .toHe: return "Tò He"
        case .dieuGiay: return "Diều Giấy"
        case .chongChong: return "Chóng Chóng"
        case .trongCom: return "Trống Cơm"
        case .keoKeo: return "Kẹo Kéo"
        case .hoaMai: return "Hoa Mai Vàng"
        case .denLong: return "Đèn Lồng Đỏ"
        case .dauLan: return "Đầu Lân Xuân"
        }
    }

    var emoji: String {
        switch self {
        case .banhChung: return "🟩"
        case .denOngSao: return "⭐️"
        case .toHe: return "🎨"
        case .dieuGiay: return "🪁"
        case .chongChong: return "🌀"
        case .trongCom: return "🥁"
        case .keoKeo: return "🍬"
        case .hoaMai: return "🌼"
        case .denLong: return "🏮"
        case .dauLan: return "🦁"
        }
    }

    var accentColor: Color {
        switch self {
        case .banhChung: return Color(red: 0.18, green: 0.58, blue: 0.30)
        case .denOngSao: return Color(red: 0.96, green: 0.72, blue: 0.14)
        case .toHe: return Color(red: 0.88, green: 0.34, blue: 0.56)
        case .dieuGiay: return Color(red: 0.22, green: 0.56, blue: 0.88)
        case .chongChong: return Color(red: 0.18, green: 0.68, blue: 0.66)
        case .trongCom: return Color(red: 0.78, green: 0.26, blue: 0.16)
        case .keoKeo: return Color(red: 0.92, green: 0.48, blue: 0.20)
        case .hoaMai: return Color(red: 0.96, green: 0.78, blue: 0.18)
        case .denLong: return Color(red: 0.84, green: 0.16, blue: 0.14)
        case .dauLan: return Color(red: 0.88, green: 0.22, blue: 0.14)
        }
    }

    static var standardGifts: [DNGift] {
        [.banhChung, .denOngSao, .toHe, .dieuGiay, .chongChong, .trongCom, .keoKeo, .hoaMai]
    }

    static var rareGifts: [DNGift] {
        [.denLong, .dauLan, .denOngSao]
    }
}

/// Một chiếc niêu đất đang treo trên dây hội làng (bên ngoài giống hệt nhau, bên trong chứa bí mật!).
struct DNPotItem: Equatable, Hashable, Identifiable, Codable {
    let id: UUID
    let slotIndex: Int
    let kind: DNPotKind
    let gift: DNGift?
    let baseX: Double
    let swayPhase: Double
    let ropeDropFactor: Double
    var isBroken: Bool

    func currentX(at elapsed: Double, difficulty: DNDifficulty) -> Double {
        let offset = sin(elapsed * difficulty.potSwaySpeed + swayPhase) * difficulty.potSwayAmplitude
        return min(0.92, max(0.08, baseX + offset))
    }

    func swayDegrees(at elapsed: Double, difficulty: DNDifficulty) -> Double {
        let maxDeg: Double = {
            switch difficulty {
            case .easy: return 3.5
            case .medium: return 6.0
            case .hard: return 9.0
            }
        }()
        return cos(elapsed * difficulty.potSwaySpeed + swayPhase) * maxDeg
    }
}

/// Trạng thái điểm, mạng & quà của 1 người chơi.
struct DNPlayerScore: Equatable, Hashable, Identifiable {
    let id: Int
    var name: String
    var score: Int
    var lives: Int
    var smashedCount: Int
    var missedCount: Int
    var goldSmashedCount: Int
    /// Chuỗi đập trúng niêu liên tiếp (đủ 10 cái liên tiếp sẽ hồi +1 mạng trong chế độ Theo Mạng!).
    var currentStreak: Int
    var bestStreak: Int
    var collectedGifts: [DNGift]
    var turnsTaken: Int
    var hasFinishedTimedRound: Bool

    var isEliminatedInLivesMode: Bool { lives <= 0 }
}

/// Kết quả chi tiết của một cú vung gậy tre đập niêu.
struct DNSwingOutcome: Equatable {
    enum ResultKind: Equatable {
        case bullseye(DNPotKind)
        case hit(DNPotKind)
        case strawDummy
        case miss
    }

    let playerId: Int
    let strikerX: Double
    let hitPotId: UUID?
    let hitPotX: Double?
    let resultKind: ResultKind
    let pointsEarned: Int
    let unlockedGift: DNGift?
    let newStreak: Int
    /// Người chơi vừa mất 1 mạng do đánh hụt (chỉ trong chế độ Theo Mạng).
    let lostLife: Bool
    /// Người chơi vừa được tự hồi +1 mạng nhờ đập trúng liên tiếp 10 niêu!
    let healedLife: Bool
    /// Số giây thưởng cộng dồn thêm (10s cho mỗi mốc 10 niêu liên tiếp ở chế độ 1 Phút).
    let bonusSecondsAdded: Double
    let headline: String
    let subtitle: String
    let waveCleared: Bool
}

/// Toàn bộ trạng thái thuần túy của một ván Đập Niêu Đất Hội Làng.
struct DNMatchState: Equatable {
    let mode: DNGameMode
    var waveNumber: Int
    var pots: [DNPotItem]
    var players: [DNPlayerScore]
    var activePlayerIndex: Int
    /// Thời gian còn lại (giây) cho lượt hiện tại trong chế độ 1 Phút (`60 -> 0`).
    var timeRemainingSeconds: Double
    /// Đang tạm dừng chuyển lượt giữa Người 1 và Người 2 trong chế độ 2 Người (1 Phút).
    var awaitingSecondPlayerStart: Bool
    var isFinished: Bool

    var activePlayer: DNPlayerScore { players[activePlayerIndex] }

    /// Số sao thưởng (1...3) cho chế độ 1 người chơi.
    var soloStarRating: Int {
        guard let p = players.first else { return 1 }
        if p.score >= 220 || p.smashedCount >= 14 { return 3 }
        if p.score >= 100 || p.smashedCount >= 7 { return 2 }
        return 1
    }

    /// Người thắng cuộc trong chế độ 2 người (`nil` nếu hòa điểm).
    var twoPlayerWinnerIndex: Int? {
        guard players.count >= 2 else { return 0 }
        if players[0].score > players[1].score { return 0 }
        if players[1].score > players[0].score { return 1 }
        return nil
    }
}
