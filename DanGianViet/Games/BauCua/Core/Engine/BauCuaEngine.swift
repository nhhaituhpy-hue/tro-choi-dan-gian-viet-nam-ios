import Foundation

/// Bộ máy xử lý logic thuần túy cho trò chơi Bầu Cua dân gian:
/// - Sinh ngẫu nhiên công bằng 3 mặt linh vật (6 mặt đều xác suất 1/6).
/// - Phân loại 2 mặt giống nhau, 3 mặt giống nhau hay kết quả bình thường.
/// - Sinh tọa độ rải tự nhiên trên đĩa sứ không bao giờ đè nhau.
struct BauCuaEngine: Sendable {
    /// Trạng thái 3 mặt mặc định đẹp mắt lúc mới vào sân đình (trước khi xóc lượt đầu).
    static let initialShowcaseFaces: [Mascot] = [.bau, .cua, .ca]

    /// Xáo ngẫu nhiên 3 viên xúc xắc độc lập với bộ sinh số ngẫu nhiên tùy chọn (hỗ trợ kiểm thử đơn vị).
    static func roll<G: RandomNumberGenerator>(
        roundNumber: Int,
        using generator: inout G
    ) -> RollResult {
        let all = Mascot.allCases
        var faces: [Mascot] = []
        faces.reserveCapacity(3)
        for _ in 0..<3 {
            let idx = Int.random(in: 0..<all.count, using: &generator)
            faces.append(all[idx])
        }
        let placements = generateNonOverlappingPlacements(using: &generator)
        return RollResult(
            roundNumber: roundNumber,
            faces: faces,
            placements: placements
        )
    }

    /// Xáo ngẫu nhiên sử dụng `SystemRandomNumberGenerator` bảo mật của iOS.
    static func roll(roundNumber: Int) -> RollResult {
        var rng = SystemRandomNumberGenerator()
        return roll(roundNumber: roundNumber, using: &rng)
    }

    /// Tạo 3 vị trí rải tự nhiên gần nhau vừa mắt trong lòng đĩa sứ,
    /// đảm bảo toán học 100% 3 viên xúc xắc KHÔNG BAO GIỜ chèn/đè lên nhau và nằm gọn giữa lòng đĩa.
    static func generateNonOverlappingPlacements<G: RandomNumberGenerator>(
        using generator: inout G
    ) -> [DiePlacement] {
        let baseAngle = Double.random(in: 0..<(2.0 * .pi), using: &generator)
        var placements: [DiePlacement] = []
        placements.reserveCapacity(3)

        for i in 0..<3 {
            let sectorAngle = baseAngle + Double(i) * (2.0 * .pi / 3.0)
            let angleJitter = Double.random(in: -0.11...0.11, using: &generator)
            let radius = Double.random(in: 0.40...0.435, using: &generator)
            let x = cos(sectorAngle + angleJitter) * radius
            let y = sin(sectorAngle + angleJitter) * radius
            let rot = Double.random(in: -12.0...12.0, using: &generator)
            placements.append(
                DiePlacement(
                    normalizedOffsetX: x,
                    normalizedOffsetY: y,
                    rotationDegrees: rot
                )
            )
        }
        return placements
    }
}
