import Foundation
import SwiftUI

/// 4 màu quân truyền thống của Cờ Cá Ngựa Việt Nam theo chiều kim đồng hồ từ góc dưới trái.
enum CNPlayerColor: Int, CaseIterable, Identifiable, Codable, Hashable, Sendable {
    case red = 0     // Góc dưới trái (Người chơi chính khi đấu máy)
    case yellow = 1  // Góc trên trái
    case green = 2   // Góc trên phải
    case blue = 3    // Góc dưới phải

    var id: Int { rawValue }

    var displayName: String {
        switch self {
        case .red: return "Đỏ"
        case .yellow: return "Vàng"
        case .green: return "Xanh Lá"
        case .blue: return "Xanh Dương"
        }
    }

    var shortName: String {
        switch self {
        case .red: return "Đỏ"
        case .yellow: return "Vàng"
        case .green: return "Lá"
        case .blue: return "Lam"
        }
    }

    var defaultAIName: String {
        switch self {
        case .red: return "Bạn (Đỏ)"
        case .yellow: return "Bác Hai (Vàng)"
        case .green: return "Cô Ba (Lá)"
        case .blue: return "Chú Tư (Lam)"
        }
    }

    /// Ô xuất chuồng (progress = 0) trên đường vòng 56 ô.
    var startTrackIndex: Int {
        rawValue * 14
    }

    /// Ô cửa chuồng (progress = 55) trên đường vòng 56 ô.
    var homeGateTrackIndex: Int {
        (startTrackIndex + 55) % 56
    }

    /// Tên ảnh quân Cá Ngựa gỗ chạm khắc sơn mài tương ứng trong Assets.
    var horseAssetName: String {
        switch self {
        case .red: return "cn_horse_red"
        case .yellow: return "cn_horse_yellow"
        case .green: return "cn_horse_green"
        case .blue: return "cn_horse_blue"
        }
    }

    /// Bảng màu sắc tố dân gian Đông Hồ / Sơn Mài trầm ấm (Son Ta, Hoàng Thổ, Lục Bích, Lam Chàm).
    var primaryColor: Color {
        switch self {
        case .red: return Color(red: 0.62, green: 0.16, blue: 0.13)    // Đỏ Son Ta
        case .yellow: return Color(red: 0.72, green: 0.51, blue: 0.12) // Vàng Hoàng Thổ
        case .green: return Color(red: 0.18, green: 0.40, blue: 0.25)  // Xanh Lục Bích
        case .blue: return Color(red: 0.15, green: 0.30, blue: 0.47)   // Xanh Lam Chàm
        }
    }

    var lightTint: Color {
        switch self {
        case .red: return Color(red: 0.91, green: 0.80, blue: 0.75)
        case .yellow: return Color(red: 0.95, green: 0.89, blue: 0.73)
        case .green: return Color(red: 0.81, green: 0.88, blue: 0.80)
        case .blue: return Color(red: 0.79, green: 0.84, blue: 0.90)
        }
    }

    var deepColor: Color {
        switch self {
        case .red: return Color(red: 0.36, green: 0.08, blue: 0.06)
        case .yellow: return Color(red: 0.43, green: 0.29, blue: 0.05)
        case .green: return Color(red: 0.09, green: 0.23, blue: 0.13)
        case .blue: return Color(red: 0.08, green: 0.16, blue: 0.28)
        }
    }

    /// Danh sách màu tham gia theo số lượng người chơi (2 người ngồi chéo góc cho cân bằng!).
    static func activeColors(forPlayerCount count: Int) -> [CNPlayerColor] {
        switch count {
        case 2: return [.red, .green]
        case 3: return [.red, .yellow, .green]
        default: return [.red, .yellow, .green, .blue]
        }
    }
}

/// Vị trí của một quân cá ngựa trên bàn cờ.
enum CNPiecePosition: Equatable, Hashable, Codable, Sendable {
    /// Đang nằm trong chuồng xuất phát (chưa xuất quân).
    case inStable
    /// Đang chạy trên đường vòng 56 ô (`progress` từ 0 = ô xuất quân đến 55 = cửa chuồng).
    case onTrack(progress: Int)
    /// Đang đứng trên bậc thang về chuồng (`step` từ 1 đến 6; bậc 6 là đỉnh sát trung tâm).
    case inHome(step: Int)

    var isInStable: Bool {
        if case .inStable = self { return true }
        return false
    }

    var trackProgress: Int? {
        if case let .onTrack(progress) = self { return progress }
        return nil
    }

    var homeStep: Int? {
        if case let .inHome(step) = self { return step }
        return nil
    }
}

/// Một quân cá ngựa (mỗi màu có 4 quân đánh số 0...3).
struct CNHorsePiece: Identifiable, Equatable, Hashable, Codable, Sendable {
    let color: CNPlayerColor
    let horseIndex: Int // 0...3
    var position: CNPiecePosition

    var id: String { "\(color.rawValue)-\(horseIndex)" }

    /// Chỉ số ô tuyệt đối `0...55` trên đường vòng nếu quân đang ở ngoài đường chạy.
    var globalTrackIndex: Int? {
        guard let progress = position.trackProgress else { return nil }
        return (color.startTrackIndex + progress) % 56
    }
}

/// Thông tin một người chơi trong ván Cờ Cá Ngựa.
struct CNPlayerInfo: Identifiable, Equatable, Codable, Sendable {
    let color: CNPlayerColor
    var name: String
    var isAI: Bool

    var id: CNPlayerColor { color }
}

/// Mức độ khó của Máy AI trong Cờ Cá Ngựa.
enum CNAIDifficulty: String, CaseIterable, Identifiable, Codable, Sendable {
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
        case .easy: return "Vui vẻ, thư giãn"
        case .medium: return "Ưu tiên đá ngựa & lên chuồng"
        case .hard: return "Tính toán chặn đường & né đòn"
        }
    }
}

/// Chế độ chơi Cờ Cá Ngựa.
enum CNGameMode: Equatable, Hashable, Codable, Sendable {
    case vsAI(playerCount: Int, difficulty: CNAIDifficulty)
    case passAndPlay(playerCount: Int)

    var playerCount: Int {
        switch self {
        case let .vsAI(count, _): return min(4, max(2, count))
        case let .passAndPlay(count): return min(4, max(2, count))
        }
    }

    var isVsAI: Bool {
        if case .vsAI = self { return true }
        return false
    }

    var aiDifficulty: CNAIDifficulty {
        if case let .vsAI(_, diff) = self { return diff }
        return .medium
    }

    var displayTitle: String {
        switch self {
        case let .vsAI(count, diff):
            return "Đấu Máy (\(count) Người • \(diff.displayName))"
        case let .passAndPlay(count):
            return "Chơi Chung \(count) Người"
        }
    }
}

/// Tùy chọn luật chơi Cờ Cá Ngựa (mặc định là chuẩn cổ điển Việt Nam).
struct CNRules: Codable, Equatable, Hashable, Sendable {
    /// Luật chuẩn VN: Đổ 1 hoặc 6 được xuất chuồng & tung thêm lượt.
    var deployOnOneOrSix: Bool = true
    /// Luật chuẩn VN: Chỉ thắng khi cả 4 ngựa chiếm đủ 4 bậc cao nhất (3, 4, 5, 6).
    /// Nếu tắt: chỉ cần cả 4 ngựa đã vào bất kỳ bậc nào trong chuồng (1...6) là thắng.
    var requireTopFourStepsToWin: Bool = true

    static let classicVietnamese = CNRules(
        deployOnOneOrSix: true,
        requireTopFourStepsToWin: true
    )
}

/// Loại nước đi hợp lệ của một quân ngựa sau khi tung xúc xắc.
enum CNMoveKind: Equatable, Hashable, Sendable {
    /// Xuất chuồng ra ô khởi đầu (`progress = 0`).
    case deploy
    /// Chạy tiến trên đường vòng (`progress -> newProgress`).
    case advanceTrack(fromProgress: Int, toProgress: Int)
    /// Từ cửa chuồng (`progress = 55`) leo thẳng vào bậc `toStep` (`1...6`).
    case enterHome(toStep: Int)
    /// Đang ở trong chuồng leo từ `fromStep` lên `toStep` (`toStep == dice > fromStep`).
    case climbHome(fromStep: Int, toStep: Int)
}

/// Một nước đi cụ thể hợp lệ của một quân cá ngựa.
struct CNMove: Identifiable, Equatable, Hashable, Sendable {
    let pieceId: String
    let color: CNPlayerColor
    let horseIndex: Int
    let diceValue: Int
    let kind: CNMoveKind
    let fromPosition: CNPiecePosition
    let toPosition: CNPiecePosition
    /// Quân địch bị đá về chuồng (nếu đáp đúng ô của đối phương).
    let kickedPiece: CNHorsePiece?
    /// Chuỗi vị trí trung gian để diễn hoạt nhảy từng bước mượt mà.
    let stepPath: [CNPiecePosition]

    var id: String { "\(pieceId)-\(diceValue)-\(toPosition)" }
}

/// Kết quả thực thi một nước đi.
struct CNMoveExecutionResult: Equatable, Sendable {
    let move: CNMove
    let finalState: CNBoardState
    let didWin: Bool
    let grantedBonusTurn: Bool
}

/// Trạng thái toàn bộ bàn cờ Cờ Cá Ngựa (thuần dữ liệu, bất biến, dễ test).
struct CNBoardState: Equatable, Codable, Sendable {
    var players: [CNPlayerInfo]
    var pieces: [CNHorsePiece]
    var currentTurnIndex: Int
    var turnCount: Int
    var winner: CNPlayerColor?
    /// Thống kê số lần đá ngựa của từng màu trong ván.
    var kickCounts: [CNPlayerColor: Int]

    var isGameOver: Bool { winner != nil }

    var currentPlayer: CNPlayerInfo {
        guard !players.isEmpty else {
            return CNPlayerInfo(color: .red, name: "Đỏ", isAI: false)
        }
        return players[currentTurnIndex % players.count]
    }

    var currentColor: CNPlayerColor {
        currentPlayer.color
    }

    func pieces(for color: CNPlayerColor) -> [CNHorsePiece] {
        pieces.filter { $0.color == color }.sorted { $0.horseIndex < $1.horseIndex }
    }

    func piece(withId id: String) -> CNHorsePiece? {
        pieces.first { $0.id == id }
    }

    /// Số quân đã vào tới bậc đích hợp lệ của màu `color`.
    func finishedCount(for color: CNPlayerColor, rules: CNRules) -> Int {
        let colorPieces = pieces(for: color)
        if rules.requireTopFourStepsToWin {
            return colorPieces.filter {
                if case let .inHome(step) = $0.position { return step >= 3 }
                return false
            }.count
        } else {
            return colorPieces.filter { $0.position.homeStep != nil }.count
        }
    }

    /// Khởi tạo bàn cờ mới theo chế độ chơi.
    static func initial(mode: CNGameMode) -> CNBoardState {
        let colors = CNPlayerColor.activeColors(forPlayerCount: mode.playerCount)
        let players: [CNPlayerInfo] = colors.enumerated().map { idx, color in
            switch mode {
            case .vsAI:
                let isAI = (idx != 0)
                let name = isAI ? color.defaultAIName : "Bạn"
                return CNPlayerInfo(color: color, name: name, isAI: isAI)
            case .passAndPlay:
                return CNPlayerInfo(color: color, name: "Người \(idx + 1) (\(color.displayName))", isAI: false)
            }
        }

        var pieces: [CNHorsePiece] = []
        pieces.reserveCapacity(colors.count * 4)
        for color in colors {
            for horseIdx in 0..<4 {
                pieces.append(CNHorsePiece(color: color, horseIndex: horseIdx, position: .inStable))
            }
        }

        var kicks: [CNPlayerColor: Int] = [:]
        for c in colors { kicks[c] = 0 }

        return CNBoardState(
            players: players,
            pieces: pieces,
            currentTurnIndex: 0,
            turnCount: 0,
            winner: nil,
            kickCounts: kicks
        )
    }
}

/// Tọa độ ô nguyên trên lưới bàn cờ 15×15 (`col: 0...14`, `row: 0...14`).
struct CNGridCoord: Equatable, Hashable, Sendable {
    let col: Int
    let row: Int
}

/// Bản đồ tọa độ chuẩn 15×15 (56 ô vòng ngoài + 4 cầu thang chuồng 6 bậc + 4 chuồng góc).
enum CNBoardGeometry {
    static let gridSize = 15

    /// Đúng 56 ô đường vòng ngoài theo chiều kim đồng hồ, bắt đầu từ ô xuất quân của Đỏ `(6, 14)`.
    /// Mỗi cặp ô liên tiếp cách nhau đúng 1 bước vuông góc (Manhattan = 1).
    static let outerTrackCoords: [CNGridCoord] = [
        // 0...6: Cánh dưới đi lên (cột 6, hàng 14 → 8)
        CNGridCoord(col: 6, row: 14), // 0: Xuất quân Đỏ
        CNGridCoord(col: 6, row: 13),
        CNGridCoord(col: 6, row: 12),
        CNGridCoord(col: 6, row: 11),
        CNGridCoord(col: 6, row: 10),
        CNGridCoord(col: 6, row: 9),
        CNGridCoord(col: 6, row: 8),
        // 7...12: Cánh trái đi sang trái (cột 5 → 0, hàng 8)
        CNGridCoord(col: 5, row: 8),
        CNGridCoord(col: 4, row: 8),
        CNGridCoord(col: 3, row: 8),
        CNGridCoord(col: 2, row: 8),
        CNGridCoord(col: 1, row: 8),
        CNGridCoord(col: 0, row: 8),
        // 13: Cửa chuồng Vàng
        CNGridCoord(col: 0, row: 7),
        // 14...20: Cánh trái đi sang phải (cột 0 → 6, hàng 6)
        CNGridCoord(col: 0, row: 6),  // 14: Xuất quân Vàng
        CNGridCoord(col: 1, row: 6),
        CNGridCoord(col: 2, row: 6),
        CNGridCoord(col: 3, row: 6),
        CNGridCoord(col: 4, row: 6),
        CNGridCoord(col: 5, row: 6),
        CNGridCoord(col: 6, row: 6),
        // 21...26: Cánh trên đi lên (cột 6, hàng 5 → 0)
        CNGridCoord(col: 6, row: 5),
        CNGridCoord(col: 6, row: 4),
        CNGridCoord(col: 6, row: 3),
        CNGridCoord(col: 6, row: 2),
        CNGridCoord(col: 6, row: 1),
        CNGridCoord(col: 6, row: 0),
        // 27: Cửa chuồng Xanh Lá
        CNGridCoord(col: 7, row: 0),
        // 28...34: Cánh trên đi xuống (cột 8, hàng 0 → 6)
        CNGridCoord(col: 8, row: 0),  // 28: Xuất quân Xanh Lá
        CNGridCoord(col: 8, row: 1),
        CNGridCoord(col: 8, row: 2),
        CNGridCoord(col: 8, row: 3),
        CNGridCoord(col: 8, row: 4),
        CNGridCoord(col: 8, row: 5),
        CNGridCoord(col: 8, row: 6),
        // 35...40: Cánh phải đi sang phải (cột 9 → 14, hàng 6)
        CNGridCoord(col: 9, row: 6),
        CNGridCoord(col: 10, row: 6),
        CNGridCoord(col: 11, row: 6),
        CNGridCoord(col: 12, row: 6),
        CNGridCoord(col: 13, row: 6),
        CNGridCoord(col: 14, row: 6),
        // 41: Cửa chuồng Xanh Dương
        CNGridCoord(col: 14, row: 7),
        // 42...48: Cánh phải đi sang trái (cột 14 → 8, hàng 8)
        CNGridCoord(col: 14, row: 8), // 42: Xuất quân Xanh Dương
        CNGridCoord(col: 13, row: 8),
        CNGridCoord(col: 12, row: 8),
        CNGridCoord(col: 11, row: 8),
        CNGridCoord(col: 10, row: 8),
        CNGridCoord(col: 9, row: 8),
        CNGridCoord(col: 8, row: 8),
        // 49...54: Cánh dưới đi xuống (cột 8, hàng 9 → 14)
        CNGridCoord(col: 8, row: 9),
        CNGridCoord(col: 8, row: 10),
        CNGridCoord(col: 8, row: 11),
        CNGridCoord(col: 8, row: 12),
        CNGridCoord(col: 8, row: 13),
        CNGridCoord(col: 8, row: 14),
        // 55: Cửa chuồng Đỏ
        CNGridCoord(col: 7, row: 14)
    ]

    /// Tọa độ 6 bậc chuồng (bậc 1 → bậc 6) của từng màu.
    static func homeStepCoord(for color: CNPlayerColor, step: Int) -> CNGridCoord {
        let clamped = min(6, max(1, step))
        switch color {
        case .red:    return CNGridCoord(col: 7, row: 14 - clamped) // (7,13)...(7,8)
        case .yellow: return CNGridCoord(col: clamped, row: 7)      // (1,7)...(6,7)
        case .green:  return CNGridCoord(col: 7, row: clamped)      // (7,1)...(7,6)
        case .blue:   return CNGridCoord(col: 14 - clamped, row: 7) // (13,7)...(8,7)
        }
    }

    /// Tọa độ 4 vị trí đứng trong chuồng xuất phát của từng màu (tính theo tọa độ thực trên lưới 15×15).
    static func stableSlotPoint(for color: CNPlayerColor, horseIndex: Int) -> (x: CGFloat, y: CGFloat) {
        let offsets: [(CGFloat, CGFloat)] = [
            (1.9, 2.3), (4.1, 2.3),
            (1.9, 4.35), (4.1, 4.35)
        ]
        let o = offsets[horseIndex % 4]
        switch color {
        case .red:    return (o.0, 9.0 + o.1)
        case .yellow: return (o.0, o.1)
        case .green:  return (9.0 + o.0, o.1)
        case .blue:   return (9.0 + o.0, 9.0 + o.1)
        }
    }

    /// Chuyển đổi một vị trí `CNPiecePosition` sang tọa độ tâm (đơn vị ô lưới `0...15`).
    static func boardUnitPoint(for piece: CNHorsePiece) -> (x: CGFloat, y: CGFloat) {
        boardUnitPoint(color: piece.color, horseIndex: piece.horseIndex, position: piece.position)
    }

    static func boardUnitPoint(
        color: CNPlayerColor,
        horseIndex: Int,
        position: CNPiecePosition
    ) -> (x: CGFloat, y: CGFloat) {
        switch position {
        case .inStable:
            return stableSlotPoint(for: color, horseIndex: horseIndex)
        case let .onTrack(progress):
            let idx = (color.startTrackIndex + progress) % 56
            let c = outerTrackCoords[idx]
            return (CGFloat(c.col) + 0.5, CGFloat(c.row) + 0.5)
        case let .inHome(step):
            let c = homeStepCoord(for: color, step: step)
            return (CGFloat(c.col) + 0.5, CGFloat(c.row) + 0.5)
        }
    }
}
