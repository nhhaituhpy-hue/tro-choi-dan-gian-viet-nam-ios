import Foundation

/// Bộ sinh tờ giấy dò Lô Tô Việt Nam chuẩn xác (9 hàng × 9 cột, 3 cụm 3 hàng).
/// - Mỗi hàng có ĐÚNG 5 số và 4 ô trống.
/// - Mỗi cột ứng với đúng 1 hàng chục: cột 0 (1–9), cột 1 (10–19), ..., cột 7 (70–79), cột 8 (80–90).
/// - Mỗi cột có đúng 5 số xếp tăng dần từ trên xuống dưới, tổng 45 số phân biệt trên mỗi tờ.
enum LTTicketGenerator {
    /// Khoảng giá trị hợp lệ của từng cột (0..<9).
    static func decadeRange(forColumn col: Int) -> ClosedRange<Int> {
        switch col {
        case 0: return 1...9
        case 1: return 10...19
        case 2: return 20...29
        case 3: return 30...39
        case 4: return 40...49
        case 5: return 50...59
        case 6: return 60...69
        case 7: return 70...79
        default: return 80...90
        }
    }

    /// Sinh ngẫu nhiên 1 tờ giấy dò Lô Tô chuẩn Việt Nam.
    static func generateTicket(color: LTTicketColor, serialNumber: Int? = nil) -> LTTicket {
        var rng = SystemRandomNumberGenerator()
        return generateTicket(color: color, serialNumber: serialNumber, using: &rng)
    }

    /// Sinh tờ giấy dò sử dụng `RandomNumberGenerator` tùy chọn (hỗ trợ kiểm thử lặp lại).
    static func generateTicket<R: RandomNumberGenerator>(
        color: LTTicketColor,
        serialNumber: Int? = nil,
        using rng: inout R
    ) -> LTTicket {
        let rows = LTTicket.rowCount
        let cols = LTTicket.colCount

        // Bước 1: Tạo ma trận nhị phân 9×9 thỏa mãn:
        // mọi hàng có đúng 5 ô `true` VÀ mọi cột có đúng 5 ô `true`.
        var mask: [[Bool]] = (0..<rows).map { r in
            (0..<cols).map { c in
                ((r + c) % cols) < LTTicket.numbersPerRow
            }
        }

        // Bước 2: Xáo trộn bảo toàn tổng hàng = 5 và tổng cột = 5 bằng hoán vị hàng,
        // hoán vị cột và lật hình chữ nhật 2×2 (1,0 / 0,1 <-> 0,1 / 1,0).
        for _ in 0..<40 {
            let r1 = Int.random(in: 0..<rows, using: &rng)
            let r2 = Int.random(in: 0..<rows, using: &rng)
            if r1 != r2 {
                mask.swapAt(r1, r2)
            }
            let c1 = Int.random(in: 0..<cols, using: &rng)
            let c2 = Int.random(in: 0..<cols, using: &rng)
            if c1 != c2 {
                for r in 0..<rows {
                    mask[r].swapAt(c1, c2)
                }
            }
        }

        for _ in 0..<180 {
            let r1 = Int.random(in: 0..<rows, using: &rng)
            let r2 = Int.random(in: 0..<rows, using: &rng)
            let c1 = Int.random(in: 0..<cols, using: &rng)
            let c2 = Int.random(in: 0..<cols, using: &rng)
            guard r1 != r2 && c1 != c2 else { continue }

            let a = mask[r1][c1]
            let b = mask[r1][c2]
            let c = mask[r2][c1]
            let d = mask[r2][c2]

            // Lật 2×2 chỉ khi tạo cặp chéo trái dấu -> giữ nguyên tổng mọi hàng và cột!
            if a == d && b == c && a != b {
                mask[r1][c1] = !a
                mask[r1][c2] = !b
                mask[r2][c1] = !c
                mask[r2][c2] = !d
            }
        }

        // Bước 3: Điền các số ngẫu nhiên theo đúng hàng chục của từng cột, sắp xếp tăng dần từ trên xuống.
        var grid: [[Int?]] = Array(repeating: Array(repeating: nil, count: cols), count: rows)

        for col in 0..<cols {
            let activeRows = (0..<rows).filter { mask[$0][col] }
            let pool = Array(decadeRange(forColumn: col)).shuffled(using: &rng)
            let picked = Array(pool.prefix(activeRows.count)).sorted()

            for (idx, r) in activeRows.enumerated() {
                grid[r][col] = picked[idx]
            }
        }

        let serial = serialNumber ?? Int.random(in: 1...99, using: &rng)
        return LTTicket(id: UUID(), serialNumber: serial, color: color, grid: grid)
    }

    /// Kiểm tra toàn vẹn chuẩn Lô Tô Việt Nam của một tờ giấy dò.
    static func isValidTicket(_ ticket: LTTicket) -> Bool {
        guard ticket.grid.count == LTTicket.rowCount else { return false }
        var seen = Set<Int>()

        for r in 0..<LTTicket.rowCount {
            let row = ticket.grid[r]
            guard row.count == LTTicket.colCount else { return false }
            let nums = row.compactMap { $0 }
            guard nums.count == LTTicket.numbersPerRow else { return false }
        }

        for c in 0..<LTTicket.colCount {
            let range = decadeRange(forColumn: c)
            var prev = 0
            var colCount = 0
            for r in 0..<LTTicket.rowCount {
                if let val = ticket.grid[r][c] {
                    guard range.contains(val) else { return false }
                    guard val > prev else { return false }
                    guard !seen.contains(val) else { return false }
                    seen.insert(val)
                    prev = val
                    colCount += 1
                }
            }
            guard colCount >= 1 else { return false }
        }

        return seen.count == LTTicket.rowCount * LTTicket.numbersPerRow
    }
}
