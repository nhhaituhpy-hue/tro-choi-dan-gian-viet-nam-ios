import Foundation

/// Cấp độ kết quả sau khi mở nắp bát Bầu Cua.
enum OutcomeTier: Equatable, Sendable {
    /// 3 mặt khác nhau hoàn toàn — kết quả bình thường.
    case normal
    /// Xuất hiện đúng 2 mặt giống nhau — trẻ con hò reo rộn ràng!
    case doubleMatch(Mascot)
    /// Xuất hiện cả 3 mặt giống nhau (Tam Bảo) — trẻ con hò reo vỡ òa!
    case tripleMatch(Mascot)

    var isCelebratory: Bool {
        switch self {
        case .normal: return false
        case .doubleMatch, .tripleMatch: return true
        }
    }

    var shortBadgeTitle: String {
        switch self {
        case .normal: return "Bình thường"
        case .doubleMatch: return "2 Mặt Giống Nhau!"
        case .tripleMatch: return "Tam Bảo • 3 Mặt Giống Nhau!"
        }
    }
}

/// Dữ liệu vị trí & góc xoay tự nhiên của từng viên xúc xắc gỗ trên đĩa sứ.
struct DiePlacement: Equatable, Sendable {
    /// Độ lệch chuẩn hóa theo bán kính đĩa (-1...1).
    let normalizedOffsetX: Double
    let normalizedOffsetY: Double
    /// Góc xoay tự nhiên tính bằng độ (-24...24).
    let rotationDegrees: Double
}

/// Kết quả hoàn chỉnh của một lượt mở nắp Bầu Cua (gồm đúng 3 linh vật).
struct RollResult: Identifiable, Equatable, Sendable {
    let id: UUID
    let roundNumber: Int
    let faces: [Mascot]
    let tier: OutcomeTier
    let placements: [DiePlacement]
    let timestamp: Date

    init(
        id: UUID = UUID(),
        roundNumber: Int,
        faces: [Mascot],
        placements: [DiePlacement]? = nil,
        timestamp: Date = Date()
    ) {
        precondition(faces.count == 3, "Bầu Cua luôn có đúng 3 viên xúc xắc.")
        self.id = id
        self.roundNumber = roundNumber
        self.faces = faces
        self.tier = Self.classify(faces)
        self.placements = placements ?? Self.defaultPlacements
        self.timestamp = timestamp
    }

    /// Phân loại kết quả thành 3 mặt giống nhau (Tam Bảo), 2 mặt giống nhau, hoặc bình thường.
    static func classify(_ faces: [Mascot]) -> OutcomeTier {
        var counts: [Mascot: Int] = [:]
        for face in faces {
            counts[face, default: 0] += 1
        }
        if let (mascot, _) = counts.first(where: { $0.value == 3 }) {
            return .tripleMatch(mascot)
        }
        if let (mascot, _) = counts.first(where: { $0.value == 2 }) {
            return .doubleMatch(mascot)
        }
        return .normal
    }

    /// Số lần xuất hiện của một linh vật cụ thể trong lượt này (0...3).
    func count(of mascot: Mascot) -> Int {
        faces.reduce(0) { $0 + ($1 == mascot ? 1 : 0) }
    }

    /// Chuỗi mô tả ngắn gọn các mặt trên đĩa (ví dụ: "Bầu • Cua • Tôm" hoặc "2 Gà • 1 Cá").
    var summaryLine: String {
        switch tier {
        case .tripleMatch(let m):
            return "3 \(m.displayName)"
        case .doubleMatch(let m):
            let other = faces.first(where: { $0 != m }) ?? m
            return "2 \(m.displayName) • 1 \(other.displayName)"
        case .normal:
            return faces.map(\.displayName).joined(separator: " • ")
        }
    }

    /// Dòng tiêu đề cảm xúc hiển thị khi mở bát.
    var celebrationHeadline: String {
        switch tier {
        case .tripleMatch(let m):
            return "TAM BẢO! 3 \(m.displayName.uppercased())!"
        case .doubleMatch(let m):
            return "SONG HỶ! 2 \(m.displayName.uppercased())!"
        case .normal:
            return summaryLine
        }
    }

    /// Dòng phụ mô tả dễ thương mang không khí sân đình.
    var celebrationSubtitle: String {
        switch tier {
        case .tripleMatch(let m):
            return "Cả 3 mặt đều ra \(m.folkPhrase) — Cả sân đình reo hò vang dậy!"
        case .doubleMatch(let m):
            let other = faces.first(where: { $0 != m }) ?? m
            return "Xuất hiện đôi \(m.displayName) cùng \(other.folkPhrase) — Thật rộn ràng!"
        case .normal:
            return "Ba mặt khác nhau • Nhấn Đậy Nắp để xóc lượt mới nhé!"
        }
    }

    static let defaultPlacements: [DiePlacement] = [
        DiePlacement(normalizedOffsetX: -0.36, normalizedOffsetY: -0.21, rotationDegrees: -7),
        DiePlacement(normalizedOffsetX: 0.36, normalizedOffsetY: -0.20, rotationDegrees: 8),
        DiePlacement(normalizedOffsetX: 0.0, normalizedOffsetY: 0.41, rotationDegrees: -4)
    ]
}
