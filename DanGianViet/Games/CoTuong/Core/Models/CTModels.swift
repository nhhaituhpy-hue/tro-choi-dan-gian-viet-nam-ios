import Foundation
import SwiftUI

/// Hai phe trong Cờ Tướng: Đỏ đi trước (ở dưới), Đen đi sau (ở trên).
enum CTSide: Int, CaseIterable, Identifiable, Codable, Hashable, Sendable {
    case red = 0
    case black = 1

    var id: Int { rawValue }

    var opponent: CTSide {
        self == .red ? .black : .red
    }

    var displayName: String {
        self == .red ? "Quân Đỏ" : "Quân Đen"
    }

    var shortName: String {
        self == .red ? "Đỏ" : "Đen"
    }

    var inkColor: Color {
        self == .red
            ? Color(red: 0.64, green: 0.11, blue: 0.10) // Son ta trầm cổ điển
            : Color(red: 0.13, green: 0.10, blue: 0.08) // Mực tàu cổ
    }
}

/// 7 loại quân Cờ Tướng chuẩn Việt Nam.
enum CTPieceType: Int, CaseIterable, Codable, Hashable, Sendable {
    case general = 0   // Tướng (帥 / 將)
    case advisor = 1   // Sĩ (仕 / 士)
    case elephant = 2  // Tượng (相 / 象)
    case chariot = 3   // Xe (俥 / 車)
    case cannon = 4    // Pháo (炮 / 砲)
    case horse = 5     // Mã (傌 / 馬)
    case soldier = 6   // Tốt (兵 / 卒)

    func hanCharacter(for side: CTSide) -> String {
        switch (self, side) {
        case (.general, .red): return "帥"
        case (.general, .black): return "將"
        case (.advisor, .red): return "仕"
        case (.advisor, .black): return "士"
        case (.elephant, .red): return "相"
        case (.elephant, .black): return "象"
        case (.chariot, .red): return "俥"
        case (.chariot, .black): return "車"
        case (.cannon, .red): return "炮"
        case (.cannon, .black): return "砲"
        case (.horse, .red): return "傌"
        case (.horse, .black): return "馬"
        case (.soldier, .red): return "兵"
        case (.soldier, .black): return "卒"
        }
    }

    var vietnameseShortName: String {
        switch self {
        case .general: return "Tướng"
        case .advisor: return "Sĩ"
        case .elephant: return "Tượng"
        case .chariot: return "Xe"
        case .cannon: return "Pháo"
        case .horse: return "Mã"
        case .soldier: return "Tốt"
        }
    }

    var vietnameseUpperBadge: String {
        switch self {
        case .general: return "TƯỚNG"
        case .advisor: return "SĨ"
        case .elephant: return "TƯỢNG"
        case .chariot: return "XE"
        case .cannon: return "PHÁO"
        case .horse: return "MÃ"
        case .soldier: return "TỐT"
        }
    }

    /// Giá trị vật chất tương đối dùng cho AI đánh giá & sắp xếp nước ăn quân (MVV-LVA).
    var baseValue: Int {
        switch self {
        case .general: return 10_000
        case .chariot: return 900
        case .cannon: return 460
        case .horse: return 420
        case .advisor: return 210
        case .elephant: return 210
        case .soldier: return 110
        }
    }
}

/// Kiểu chữ hiển thị trên quân cờ gỗ tiện.
enum CTPieceScriptStyle: String, CaseIterable, Identifiable, Codable, Sendable {
    case traditionalHan       // Chữ Hán truyền thống (帥 / 將 / 俥 / 炮...)
    case hanWithVietnameseSub // Chữ Hán + chú thích nhỏ tiếng Việt bên dưới
    case pureVietnamese       // Thuần chữ Việt (TƯỚNG, XE, PHÁO, MÃ...)

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .traditionalHan: return "Chữ Hán cổ điển"
        case .hanWithVietnameseSub: return "Chữ Hán + Phụ đề Việt"
        case .pureVietnamese: return "Thuần chữ Việt"
        }
    }
}

/// Tùy chọn đồng hồ tính giờ mỗi ván (mặc định: Tự do không giới hạn).
enum CTTimeControl: String, CaseIterable, Identifiable, Codable, Sendable {
    case unlimited
    case tenMinutes
    case fifteenMinutes
    case thirtyMinutes

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .unlimited: return "Tự do (Không giới hạn)"
        case .tenMinutes: return "10 phút / bên"
        case .fifteenMinutes: return "15 phút / bên"
        case .thirtyMinutes: return "30 phút / bên"
        }
    }

    var initialSeconds: Int? {
        switch self {
        case .unlimited: return nil
        case .tenMinutes: return 600
        case .fifteenMinutes: return 900
        case .thirtyMinutes: return 1800
        }
    }
}

/// Cấp độ AI Cờ Tướng.
enum CTAIDifficulty: String, CaseIterable, Identifiable, Codable, Sendable {
    case easy
    case medium
    case hard

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .easy: return "Tập Sự"
        case .medium: return "Làng Xã"
        case .hard: return "Cao Thủ"
        }
    }

    var subtitle: String {
        switch self {
        case .easy: return "Nhẹ nhàng, dễ làm quen"
        case .medium: return "Chắc chắn, công thủ cân bằng"
        case .hard: return "Tính sâu 4 nước, sắc bén"
        }
    }

    var searchDepth: Int {
        switch self {
        case .easy: return 2
        case .medium: return 3
        case .hard: return 4
        }
    }
}

/// Chế độ chơi Cờ Tướng.
enum CTGameMode: Equatable, Hashable, Codable, Sendable {
    case vsAI(difficulty: CTAIDifficulty)
    case twoPlayers

    var isVsAI: Bool {
        if case .vsAI = self { return true }
        return false
    }

    var aiDifficulty: CTAIDifficulty {
        if case let .vsAI(diff) = self { return diff }
        return .medium
    }

    var displayTitle: String {
        switch self {
        case let .vsAI(diff): return "Đấu Máy • \(diff.displayName)"
        case .twoPlayers: return "2 Người Chơi Chung"
        }
    }
}

/// Tọa độ giao điểm trên bàn Cờ Tướng 9 cột (0...8) × 10 hàng (0...9).
/// Hàng 0..4 là phần sân Đen (phía trên), hàng 5..9 là phần sân Đỏ (phía dưới).
struct CTCoord: Equatable, Hashable, Codable, Sendable {
    let col: Int
    let row: Int

    var isValid: Bool {
        col >= 0 && col < 9 && row >= 0 && row < 10
    }

    var flatIndex: Int {
        row * 9 + col
    }

    static func fromFlatIndex(_ index: Int) -> CTCoord {
        CTCoord(col: index % 9, row: index / 9)
    }
}

/// Một quân cờ trên bàn (mỗi quân có `id` duy nhất để SwiftUI tạo hoạt ảnh trượt cực mượt).
struct CTPiece: Identifiable, Equatable, Hashable, Codable, Sendable {
    let id: Int
    let side: CTSide
    let type: CTPieceType
}

/// Một nước đi hợp lệ trên bàn Cờ Tướng.
struct CTMove: Equatable, Hashable, Codable, Sendable {
    let from: CTCoord
    let to: CTCoord
    let piece: CTPiece
    let captured: CTPiece?

    /// Ký hiệu nước đi kiểu Việt Nam dễ đọc (VD: "Pháo 2 bình 5", "Mã 8 tấn 7").
    var vietnameseNotation: String {
        let fromFile = piece.side == .red ? (9 - from.col) : (from.col + 1)
        let toFile = piece.side == .red ? (9 - to.col) : (to.col + 1)
        let name = piece.type.vietnameseShortName

        if from.row == to.row {
            return "\(name) \(fromFile) bình \(toFile)"
        }
        let isAdvancing = piece.side == .red ? (to.row < from.row) : (to.row > from.row)
        let action = isAdvancing ? "tấn" : "thoái"
        let isLinear = (piece.type == .chariot || piece.type == .cannon || piece.type == .general || piece.type == .soldier)
        let targetNumber = isLinear ? abs(to.row - from.row) : toFile
        return "\(name) \(fromFile) \(action) \(targetNumber)"
    }
}

/// Kết quả kết thúc ván Cờ Tướng.
enum CTGameOutcome: Equatable, Hashable, Codable, Sendable {
    case checkmate(winner: CTSide)
    case stalemateLoss(winner: CTSide) // Hết nước đi hợp lệ trong Cờ Tướng là thua
    case timeout(winner: CTSide)
    case resign(winner: CTSide)
    case draw(reason: String)

    var winner: CTSide? {
        switch self {
        case let .checkmate(w), let .stalemateLoss(w), let .timeout(w), let .resign(w):
            return w
        case .draw:
            return nil
        }
    }
}

/// Trạng thái bàn Cờ Tướng gọn nhẹ 90 ô (`grid[row * 9 + col]`) — siêu nhanh cho AI Alpha-Beta & hoàn toàn bất biến.
struct CTBoardState: Equatable, Codable, Sendable {
    /// Mảng 90 giao điểm (`0...89`), `nil` nếu trống.
    var grid: [CTPiece?]
    var currentTurn: CTSide
    var moveCount: Int
    /// Số nửa nước liên tiếp không ăn quân (đạt 120 = 60 nước mỗi bên thì hòa).
    var halfMoveClock: Int
    var lastMove: CTMove?
    var capturedByRed: [CTPiece]
    var capturedByBlack: [CTPiece]
    var outcome: CTGameOutcome?

    var isGameOver: Bool { outcome != nil }

    func piece(at coord: CTCoord) -> CTPiece? {
        guard coord.isValid else { return nil }
        return grid[coord.flatIndex]
    }

    mutating func setPiece(_ piece: CTPiece?, at coord: CTCoord) {
        guard coord.isValid else { return }
        grid[coord.flatIndex] = piece
    }

    /// Chuỗi khóa trạng thái bàn cờ + lượt đi dùng để phát hiện hòa lặp lại 3 lần.
    var positionKey: String {
        var key = String()
        key.reserveCapacity(94)
        key.append(currentTurn == .red ? "R:" : "B:")
        for p in grid {
            if let p {
                let code = p.side.rawValue * 7 + p.type.rawValue
                key.append(Character(UnicodeScalar(65 + code) ?? UnicodeScalar(65)))
            } else {
                key.append(".")
            }
        }
        return key
    }

    /// Bàn Cờ Tướng khai cuộc chuẩn 32 quân.
    static func initial() -> CTBoardState {
        var grid = [CTPiece?](repeating: nil, count: 90)
        var nextId = 1

        func place(_ side: CTSide, _ type: CTPieceType, col: Int, row: Int) {
            grid[row * 9 + col] = CTPiece(id: nextId, side: side, type: type)
            nextId += 1
        }

        // Quân Đen (Hàng 0...3)
        let backRow: [CTPieceType] = [.chariot, .horse, .elephant, .advisor, .general, .advisor, .elephant, .horse, .chariot]
        for col in 0..<9 {
            place(.black, backRow[col], col: col, row: 0)
        }
        place(.black, .cannon, col: 1, row: 2)
        place(.black, .cannon, col: 7, row: 2)
        for col in stride(from: 0, through: 8, by: 2) {
            place(.black, .soldier, col: col, row: 3)
        }

        // Quân Đỏ (Hàng 6...9)
        for col in 0..<9 {
            place(.red, backRow[col], col: col, row: 9)
        }
        place(.red, .cannon, col: 1, row: 7)
        place(.red, .cannon, col: 7, row: 7)
        for col in stride(from: 0, through: 8, by: 2) {
            place(.red, .soldier, col: col, row: 6)
        }

        return CTBoardState(
            grid: grid,
            currentTurn: .red,
            moveCount: 0,
            halfMoveClock: 0,
            lastMove: nil,
            capturedByRed: [],
            capturedByBlack: [],
            outcome: nil
        )
    }
}
