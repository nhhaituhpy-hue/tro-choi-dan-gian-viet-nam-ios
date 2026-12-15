import Foundation
import SwiftUI

/// Chế độ chơi Lô Tô Việt Nam.
enum LTGameMode: Equatable, Hashable, Codable {
    /// 1 người chơi thật ("Bạn") cùng các người chơi máy (tổng 2–8 người).
    case vsAI(playerCount: Int, playerNames: [String])
    /// Chơi chung nhiều người trên cùng 1 thiết bị (2–8 người), mỗi người một tờ giấy dò ngẫu nhiên.
    case passAndPlay(playerCount: Int, playerNames: [String])

    var playerCount: Int {
        switch self {
        case .vsAI(let count, _), .passAndPlay(let count, _):
            return min(8, max(2, count))
        }
    }

    var customPlayerNames: [String] {
        switch self {
        case .vsAI(_, let names), .passAndPlay(_, let names):
            return names
        }
    }

    var isVsAI: Bool {
        if case .vsAI = self { return true }
        return false
    }

    var displayTitle: String {
        switch self {
        case .vsAI(let n, _):
            return "Chơi Với Máy (\(n) Người)"
        case .passAndPlay(let n, _):
            return "Chơi Chung (\(n) Người)"
        }
    }
}

/// Tốc độ bốc số tự động.
enum LTDrawSpeed: String, CaseIterable, Identifiable, Codable {
    case slow
    case normal
    case fast

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .slow: return "Chậm (3.5s)"
        case .normal: return "Vừa (2.2s)"
        case .fast: return "Nhanh (1.2s)"
        }
    }

    var shortLabel: String {
        switch self {
        case .slow: return "Chậm"
        case .normal: return "Vừa"
        case .fast: return "Nhanh"
        }
    }

    var intervalSeconds: Double {
        switch self {
        case .slow: return 3.5
        case .normal: return 2.2
        case .fast: return 1.2
        }
    }
}

/// 8 sắc màu giấy dò Lô Tô cổ truyền ngày Tết Việt Nam.
enum LTTicketColor: Int, CaseIterable, Identifiable, Codable, Hashable {
    case crimson = 0   // Đỏ Son
    case jade = 1      // Xanh Ngọc
    case cobalt = 2    // Lam Chàm
    case saffron = 3   // Vàng Nghệ
    case plum = 4      // Tím Huế
    case lotus = 5     // Hồng Đào
    case amber = 6     // Cam Đất
    case pine = 7      // Xanh Rêu

    var id: Int { rawValue }

    var displayName: String {
        switch self {
        case .crimson: return "Đỏ Son"
        case .jade: return "Xanh Ngọc"
        case .cobalt: return "Lam Chàm"
        case .saffron: return "Vàng Nghệ"
        case .plum: return "Tím Huế"
        case .lotus: return "Hồng Đào"
        case .amber: return "Cam Đất"
        case .pine: return "Xanh Rêu"
        }
    }

    /// Màu ô trống đặc trưng của tờ vé Lô Tô (đậm đà, ấm áp).
    var blankCellColor: Color {
        switch self {
        case .crimson: return Color(red: 0.72, green: 0.19, blue: 0.16)
        case .jade:    return Color(red: 0.16, green: 0.50, blue: 0.36)
        case .cobalt:  return Color(red: 0.18, green: 0.35, blue: 0.62)
        case .saffron: return Color(red: 0.78, green: 0.56, blue: 0.12)
        case .plum:    return Color(red: 0.48, green: 0.22, blue: 0.54)
        case .lotus:   return Color(red: 0.76, green: 0.28, blue: 0.45)
        case .amber:   return Color(red: 0.76, green: 0.36, blue: 0.14)
        case .pine:    return Color(red: 0.24, green: 0.44, blue: 0.20)
        }
    }

    /// Màu viền khung & tiêu đề tờ giấy dò.
    var headerColor: Color {
        switch self {
        case .crimson: return Color(red: 0.56, green: 0.11, blue: 0.09)
        case .jade:    return Color(red: 0.10, green: 0.36, blue: 0.25)
        case .cobalt:  return Color(red: 0.11, green: 0.23, blue: 0.46)
        case .saffron: return Color(red: 0.58, green: 0.39, blue: 0.06)
        case .plum:    return Color(red: 0.34, green: 0.13, blue: 0.40)
        case .lotus:   return Color(red: 0.58, green: 0.16, blue: 0.31)
        case .amber:   return Color(red: 0.58, green: 0.24, blue: 0.08)
        case .pine:    return Color(red: 0.15, green: 0.31, blue: 0.13)
        }
    }

    /// Màu nền giấy kem nhẹ cho ô chứa số.
    var paperTint: Color {
        switch self {
        case .crimson: return Color(red: 0.99, green: 0.95, blue: 0.91)
        case .jade:    return Color(red: 0.94, green: 0.99, blue: 0.95)
        case .cobalt:  return Color(red: 0.94, green: 0.96, blue: 1.00)
        case .saffron: return Color(red: 1.00, green: 0.97, blue: 0.89)
        case .plum:    return Color(red: 0.98, green: 0.94, blue: 0.99)
        case .lotus:   return Color(red: 1.00, green: 0.94, blue: 0.96)
        case .amber:   return Color(red: 1.00, green: 0.96, blue: 0.91)
        case .pine:    return Color(red: 0.95, green: 0.98, blue: 0.93)
        }
    }

    /// Màu chấm đại diện trên thanh người chơi.
    var badgeColor: Color {
        switch self {
        case .crimson: return Color(red: 0.90, green: 0.28, blue: 0.22)
        case .jade:    return Color(red: 0.24, green: 0.72, blue: 0.52)
        case .cobalt:  return Color(red: 0.32, green: 0.56, blue: 0.90)
        case .saffron: return Color(red: 0.95, green: 0.74, blue: 0.22)
        case .plum:    return Color(red: 0.72, green: 0.42, blue: 0.82)
        case .lotus:   return Color(red: 0.94, green: 0.44, blue: 0.62)
        case .amber:   return Color(red: 0.95, green: 0.54, blue: 0.24)
        case .pine:    return Color(red: 0.42, green: 0.70, blue: 0.34)
        }
    }
}

/// Tờ giấy dò Lô Tô truyền thống Việt Nam: 9 hàng × 9 cột (chia 3 cụm 3 hàng),
/// mỗi hàng đúng 5 số & 4 ô trống, tổng cộng 45 số không trùng lặp từ 1 đến 90.
struct LTTicket: Equatable, Hashable, Codable, Identifiable {
    let id: UUID
    /// Số sê-ri tờ vé (01–99) để tạo không khí Tết dân gian.
    let serialNumber: Int
    /// Màu giấy của tờ dò.
    let color: LTTicketColor
    /// Ma trận 9 hàng × 9 cột (`nil` là ô màu trống, `Int` là số từ 1 đến 90).
    let grid: [[Int?]]

    static let rowCount = 9
    static let colCount = 9
    static let numbersPerRow = 5

    /// Tập toàn bộ 45 số có trên tờ giấy dò.
    var allNumbers: Set<Int> {
        var result = Set<Int>()
        result.reserveCapacity(Self.rowCount * Self.numbersPerRow)
        for row in grid {
            for cell in row {
                if let n = cell { result.insert(n) }
            }
        }
        return result
    }

    /// Lấy 5 số trên một hàng ngang (0..<9).
    func numbers(inRow row: Int) -> [Int] {
        guard row >= 0 && row < grid.count else { return [] }
        return grid[row].compactMap { $0 }
    }

    /// Kiểm tra tờ giấy có chứa số `number` hay không và trả về tọa độ `(row, col)` nếu có.
    func position(of number: Int) -> (row: Int, col: Int)? {
        for r in 0..<grid.count {
            for c in 0..<grid[r].count {
                if grid[r][c] == number {
                    return (r, c)
                }
            }
        }
        return nil
    }
}

/// Trạng thái từng hàng trên tờ giấy dò dựa theo tập số đã đánh dấu.
struct LTRowProgress: Equatable, Hashable {
    let rowIndex: Int
    let rowNumbers: [Int]
    let markedCount: Int

    var isWaitingKinh: Bool { markedCount == LTTicket.numbersPerRow - 1 }
    var isKinh: Bool { markedCount >= LTTicket.numbersPerRow }
}

/// Một người chơi trong ván Lô Tô.
struct LTPlayer: Equatable, Hashable, Codable, Identifiable {
    let id: Int
    var name: String
    let isAI: Bool
    var ticket: LTTicket
    /// Các số đã được đánh dấu (đặt hạt dò) trên tờ giấy của người chơi này.
    var markedNumbers: Set<Int>
    /// Tổng số ván đã "Kinh" thắng trong phiên chơi hiện tại.
    var wins: Int

    /// Tiến độ 9 hàng ngang trên tờ giấy dò.
    func rowProgresses() -> [LTRowProgress] {
        (0..<LTTicket.rowCount).map { row in
            let nums = ticket.numbers(inRow: row)
            let hit = nums.filter { markedNumbers.contains($0) }.count
            return LTRowProgress(rowIndex: row, rowNumbers: nums, markedCount: hit)
        }
    }

    /// Các hàng đã đủ 5/5 số (Kinh!) theo tập số đã đánh dấu.
    var kinhRows: [LTRowProgress] {
        rowProgresses().filter { $0.isKinh }
    }

    /// Các hàng đang "Chờ Kinh!" (đủ 4/5 số đã đánh dấu).
    var waitingKinhRows: [LTRowProgress] {
        rowProgresses().filter { $0.isWaitingKinh }
    }

    /// Số lượng số trúng lớn nhất trên 1 hàng ngang hiện tại (0...5).
    var bestRowCount: Int {
        rowProgresses().map(\.markedCount).max() ?? 0
    }

    /// Tổng số ô đã đánh dấu trên toàn tờ giấy (0...45).
    var totalMarkedCount: Int {
        markedNumbers.count
    }

    /// Kiểm tra người chơi có hàng nào đủ 5/5 số đã được gọi (bất kể đã bấm dò tay hay chưa).
    func calledKinhRows(given drawnSet: Set<Int>) -> [LTRowProgress] {
        (0..<LTTicket.rowCount).compactMap { row in
            let nums = ticket.numbers(inRow: row)
            let hit = nums.filter { drawnSet.contains($0) }.count
            guard hit >= LTTicket.numbersPerRow else { return nil }
            return LTRowProgress(rowIndex: row, rowNumbers: nums, markedCount: hit)
        }
    }
}

/// Thông tin người thắng cuộc ("Kinh!") khi kết thúc ván.
struct LTWinnerInfo: Equatable, Hashable, Identifiable {
    let playerId: Int
    let playerName: String
    let ticketColor: LTTicketColor
    let winningRowIndex: Int
    let winningNumbers: [Int]
    let winningNumber: Int

    var id: Int { playerId }
}

/// Kết quả chi tiết sau mỗi lần bốc 1 con số mới.
struct LTDrawOutcome: Equatable {
    let drawnNumber: Int
    let rhyme: String
    /// Danh sách ID người chơi có số vừa bốc trên tờ giấy của họ.
    let matchedPlayerIds: [Int]
    /// Danh sách ID người chơi vừa bước vào trạng thái "Chờ Kinh!" (4/5).
    let newlyWaitingPlayerIds: [Int]
    /// Danh sách người chơi vừa đạt "KINH!" (5/5) sau lượt bốc này (khi tự dò hoặc máy tự dò).
    let kinhWinners: [LTWinnerInfo]
    /// Người chơi thật có hàng đủ 5/5 số đã gọi nhưng đang ở chế độ dò tay (chờ bấm Hô Kinh).
    let humanReadyToClaimKinh: Bool
}

/// Toàn bộ trạng thái thuần túy của một ván Lô Tô.
struct LTMatchState: Equatable {
    let mode: LTGameMode
    var roundNumber: Int
    var players: [LTPlayer]
    /// Các con cờ còn lại trong túi (đã xáo trộn ngẫu nhiên).
    var remainingBag: [Int]
    /// Lịch sử các con số đã bốc theo đúng thứ tự thời gian.
    var drawnNumbers: [Int]
    /// Người chơi thắng ván (có thể nhiều hơn 1 nếu Đồng Kinh trên cùng một con số).
    var winners: [LTWinnerInfo]

    var currentNumber: Int? { drawnNumbers.last }
    var drawnSet: Set<Int> { Set(drawnNumbers) }
    var isFinished: Bool { !winners.isEmpty || remainingBag.isEmpty }
    var hasStarted: Bool { !drawnNumbers.isEmpty }

    func player(withId id: Int) -> LTPlayer? {
        players.first { $0.id == id }
    }

    static let defaultAINames: [String] = [
        "Cô Ba", "Chú Tư", "Bác Năm", "Chị Hai", "Anh Sáu", "Út Bảy", "Ông Tám"
    ]

    static func defaultNames(for mode: LTGameMode) -> [String] {
        let count = mode.playerCount
        let provided = mode.customPlayerNames
        var names: [String] = []
        names.reserveCapacity(count)

        switch mode {
        case .vsAI:
            let p0 = (provided.first?.trimmingCharacters(in: .whitespacesAndNewlines)).flatMap { $0.isEmpty ? nil : $0 } ?? "Bạn"
            names.append(p0)
            for idx in 1..<count {
                let fallback = defaultAINames[(idx - 1) % defaultAINames.count]
                if idx < provided.count {
                    let trimmed = provided[idx].trimmingCharacters(in: .whitespacesAndNewlines)
                    names.append(trimmed.isEmpty ? fallback : trimmed)
                } else {
                    names.append(fallback)
                }
            }

        case .passAndPlay:
            for idx in 0..<count {
                let fallback = "Người \(idx + 1)"
                if idx < provided.count {
                    let trimmed = provided[idx].trimmingCharacters(in: .whitespacesAndNewlines)
                    names.append(trimmed.isEmpty ? fallback : trimmed)
                } else {
                    names.append(fallback)
                }
            }
        }
        return names
    }
}
