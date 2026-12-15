import Foundation
import SwiftUI

/// Cấp độ chơi Đập Niêu Đất Hội Làng (thiết kế thân thiện cho bé lớp 2 tới cả gia đình).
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
        case .easy: return "Chậm rãi • Dễ đập • Toàn niêu quà"
        case .medium: return "Nhịp vừa • Có Niêu Vàng & Niêu Rơm"
        case .hard: return "Nhanh vui • Niêu đung đưa • Thưởng lớn"
        }
    }

    /// Tốc độ lướt của gậy tre (tỷ lệ chiều ngang sân khấu mỗi giây).
    var baseStrikerSpeed: Double {
        switch self {
        case .easy: return 0.38
        case .medium: return 0.56
        case .hard: return 0.76
        }
    }

    /// Bán kính trúng niêu (theo tọa độ chuẩn hóa 0...1).
    var hitRadius: Double {
        switch self {
        case .easy: return 0.088
        case .medium: return 0.072
        case .hard: return 0.060
        }
    }

    /// Biên độ đung đưa ngang của mỗi niêu đất.
    var potSwayAmplitude: Double {
        switch self {
        case .easy: return 0.012
        case .medium: return 0.026
        case .hard: return 0.042
        }
    }

    /// Tốc độ đung đưa (rad/s).
    var potSwaySpeed: Double {
        switch self {
        case .easy: return 1.5
        case .medium: return 2.3
        case .hard: return 3.3
        }
    }

    /// Tổng số lượt đập trong chế độ 1 người.
    var soloTurns: Int {
        switch self {
        case .easy: return 10
        case .medium: return 10
        case .hard: return 12
        }
    }

    /// Số niêu treo mỗi đợt.
    var potsPerWave: Int {
        switch self {
        case .easy: return 4
        case .medium: return 5
        case .hard: return 5
        }
    }

    /// Số niêu rơm vui nhộn mỗi đợt (0 ở cấp Bé Tập Chơi để bé luôn vui!).
    var strawPotCount: Int {
        switch self {
        case .easy: return 0
        case .medium: return 1
        case .hard: return 1
        }
    }
}

/// Chế độ chơi Đập Niêu Đất: 1 Người (bé chơi rèn phản xạ) hoặc 2 Người (thi lượt cùng Ba/Mẹ).
enum DNGameMode: Equatable, Hashable, Codable {
    case solo(difficulty: DNDifficulty, playerName: String)
    case twoPlayers(difficulty: DNDifficulty, player1Name: String, player2Name: String)

    var difficulty: DNDifficulty {
        switch self {
        case .solo(let d, _), .twoPlayers(let d, _, _):
            return d
        }
    }

    var isTwoPlayers: Bool {
        if case .twoPlayers = self { return true }
        return false
    }

    var totalTurns: Int {
        switch self {
        case .solo(let d, _): return d.soloTurns
        case .twoPlayers: return 12 // 6 lượt mỗi người
        }
    }
}

/// 3 loại niêu treo trên dây hội làng.
enum DNPotKind: String, Codable, Hashable {
    case clay   // Niêu đất nung đỏ (+10 điểm + quà dân gian)
    case gold   // Niêu sơn vàng kho báu (+25 điểm + quà đặc biệt)
    case straw  // Niêu rơm vui nhộn (0 điểm, văng rơm hài hước)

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

    var symbolName: String {
        switch self {
        case .banhChung: return "square.grid.2x2.fill"
        case .denOngSao: return "star.fill"
        case .toHe: return "paintpalette.fill"
        case .dieuGiay: return "paperplane.fill"
        case .chongChong: return "wind"
        case .trongCom: return "music.quarternote.3"
        case .keoKeo: return "gift.fill"
        case .hoaMai: return "sun.max.fill"
        case .denLong: return "lamp.desk.fill"
        case .dauLan: return "crown.fill"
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

/// Một chiếc niêu đất đang treo trên dây hội làng.
struct DNPotItem: Equatable, Hashable, Identifiable, Codable {
    let id: UUID
    let slotIndex: Int
    let kind: DNPotKind
    let gift: DNGift?
    /// Vị trí ngang trung tâm chuẩn hóa (0.14...0.86).
    let baseX: Double
    /// Pha đung đưa ban đầu.
    let swayPhase: Double
    /// Chiều dài dây treo (tạo nét tự nhiên sinh động).
    let ropeDropFactor: Double
    var isBroken: Bool

    /// Tọa độ ngang hiện tại của niêu tại thời điểm `elapsed` (giây).
    func currentX(at elapsed: Double, difficulty: DNDifficulty) -> Double {
        let offset = sin(elapsed * difficulty.potSwaySpeed + swayPhase) * difficulty.potSwayAmplitude
        return min(0.92, max(0.08, baseX + offset))
    }

    /// Góc lắc nhẹ (độ) của niêu theo gió.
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

/// Trạng thái điểm số của 1 người chơi.
struct DNPlayerScore: Equatable, Hashable, Identifiable {
    let id: Int
    var name: String
    var score: Int
    var smashedCount: Int
    var goldSmashedCount: Int
    var currentStreak: Int
    var bestStreak: Int
    var collectedGifts: [DNGift]
    var turnsTaken: Int
}

/// Kết quả chi tiết của một cú vung gậy tre đập niêu.
struct DNSwingOutcome: Equatable {
    enum ResultKind: Equatable {
        case bullseye(DNPotKind)   // Đập trúng chính giữa niêu!
        case hit(DNPotKind)        // Đập trúng niêu!
        case strawDummy            // Đập trúng niêu rơm vui nhộn
        case miss                  // Vung gậy hụt
    }

    let playerId: Int
    let strikerX: Double
    let hitPotId: UUID?
    let hitPotX: Double?
    let resultKind: ResultKind
    let pointsEarned: Int
    let unlockedGift: DNGift?
    let newStreak: Int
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
    var turnsRemaining: Int
    var totalTurns: Int

    var isFinished: Bool { turnsRemaining <= 0 }
    var activePlayer: DNPlayerScore { players[activePlayerIndex] }

    /// Số sao thưởng (1...3) cho chế độ 1 người chơi dựa theo điểm đạt được.
    var soloStarRating: Int {
        guard let p = players.first else { return 1 }
        let ratio = Double(p.smashedCount) / Double(max(1, totalTurns))
        if p.score >= 120 || ratio >= 0.8 { return 3 }
        if p.score >= 60 || ratio >= 0.45 { return 2 }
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
