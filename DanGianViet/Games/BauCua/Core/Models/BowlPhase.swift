import Foundation

/// Trạng thái chu trình xóc bát Bầu Cua cổ điển:
/// Đậy nắp → Xáo ngẫu nhiên → Mở nắp → Xem kết quả & Hò reo.
enum BowlPhase: Equatable, Sendable {
    /// Trạng thái khởi đầu: bát đang mở sẵn trên chiếu cói, sẵn sàng nhấn Đậy Nắp.
    case openInitial
    /// Đã đậy nắp kín lên đĩa, chờ xáo bát (vẫn có thể mở ra nếu muốn).
    case closed
    /// Đang xáo bát sôi nổi với âm thanh xúc xắc va chạm trong bát sứ.
    case shaking
    /// Đã xáo xong ngẫu nhiên, bát còn úp kín chờ người chơi mở nắp (hoặc xáo tiếp).
    case shaken
    /// Đã mở nắp và công bố 3 mặt linh vật trên đĩa.
    case revealed

    var isLidCoveringPlate: Bool {
        switch self {
        case .closed, .shaking, .shaken:
            return true
        case .openInitial, .revealed:
            return false
        }
    }

    var canCloseLid: Bool {
        switch self {
        case .openInitial, .revealed:
            return true
        case .closed, .shaking, .shaken:
            return false
        }
    }

    var canShake: Bool {
        switch self {
        case .closed, .shaken:
            return true
        case .openInitial, .shaking, .revealed:
            return false
        }
    }

    var canOpenLid: Bool {
        switch self {
        case .closed, .shaken:
            return true
        case .openInitial, .shaking, .revealed:
            return false
        }
    }
}
