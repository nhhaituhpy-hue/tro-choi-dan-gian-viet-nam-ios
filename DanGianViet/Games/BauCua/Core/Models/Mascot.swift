import SwiftUI

/// Sáu linh vật truyền thống của trò chơi dân gian Bầu Cua Tôm Cá Việt Nam.
enum Mascot: String, CaseIterable, Codable, Identifiable, Hashable, Sendable {
    case bau
    case cua
    case tom
    case ca
    case ga
    case nai

    var id: String { rawValue }

    /// Tên gọi dân gian ngắn gọn.
    var displayName: String {
        switch self {
        case .bau: return "Bầu"
        case .cua: return "Cua"
        case .tom: return "Tôm"
        case .ca: return "Cá"
        case .ga: return "Gà"
        case .nai: return "Nai"
        }
    }

    /// Tên đầy đủ dùng trong câu chúc mừng & bảng kết quả.
    var folkPhrase: String {
        switch self {
        case .bau: return "quả Bầu"
        case .cua: return "con Cua"
        case .tom: return "con Tôm"
        case .ca: return "con Cá"
        case .ga: return "con Gà"
        case .nai: return "con Nai"
        }
    }

    /// Tên ảnh minh họa tranh Đông Hồ trong Assets.xcassets.
    var assetName: String {
        "mascot_\(rawValue)"
    }

    /// Màu điểm nhấn hài hòa trên thẻ dân gian.
    var accentColor: Color {
        switch self {
        case .bau: return Color(red: 0.78, green: 0.56, blue: 0.14)
        case .cua: return Color(red: 0.76, green: 0.18, blue: 0.13)
        case .tom: return Color(red: 0.84, green: 0.34, blue: 0.14)
        case .ca: return Color(red: 0.16, green: 0.48, blue: 0.46)
        case .ga: return Color(red: 0.72, green: 0.22, blue: 0.16)
        case .nai: return Color(red: 0.62, green: 0.36, blue: 0.14)
        }
    }
}
