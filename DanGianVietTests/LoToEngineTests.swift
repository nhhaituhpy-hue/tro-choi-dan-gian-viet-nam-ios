import XCTest
@testable import DanGianViet

final class LoToEngineTests: XCTestCase {

    /// Bộ sinh ngẫu nhiên xác định giúp unit test luôn lặp lại 100%.
    private struct SeededRNG: RandomNumberGenerator {
        var state: UInt64
        mutating func next() -> UInt64 {
            state = state &* 6364136223846793005 &+ 1442695040888963407
            return state
        }
    }

    func testGeneratedTicketSatisfiesVietnameseLoToInvariants() {
        var rng = SeededRNG(state: 20261215)

        for color in LTTicketColor.allCases {
            for serial in 1...10 {
                let ticket = LTTicketGenerator.generateTicket(color: color, serialNumber: serial, using: &rng)
                XCTAssertTrue(LTTicketGenerator.isValidTicket(ticket), "Tờ giấy dò phải đạt chuẩn 9×9 Lô Tô Việt Nam")
                XCTAssertEqual(ticket.grid.count, 9)
                XCTAssertEqual(ticket.allNumbers.count, 45, "Mỗi tờ giấy dò phải có đúng 45 số phân biệt")

                for r in 0..<9 {
                    let rowNums = ticket.numbers(inRow: r)
                    XCTAssertEqual(rowNums.count, 5, "Mỗi hàng ngang phải có đúng 5 số")
                }

                for c in 0..<9 {
                    let range = LTTicketGenerator.decadeRange(forColumn: c)
                    let colNums = (0..<9).compactMap { ticket.grid[$0][c] }
                    XCTAssertEqual(colNums.count, 5, "Mỗi cột phải có đúng 5 số")
                    XCTAssertEqual(colNums, colNums.sorted(), "Số trong từng cột phải tăng dần từ trên xuống")
                    XCTAssertTrue(colNums.allSatisfy { range.contains($0) }, "Cột \(c) chỉ chứa số thuộc \(range)")
                }
            }
        }
    }

    func testNewMatchDealsDistinctTicketsAndColorsForTwoToEightPlayers() {
        var rng = SeededRNG(state: 987654321)

        for count in 2...8 {
            let state = LTEngine.newMatch(
                mode: .passAndPlay(playerCount: count, playerNames: []),
                using: &rng
            )
            XCTAssertEqual(state.players.count, count)
            XCTAssertEqual(state.remainingBag.count, 90)
            XCTAssertEqual(Set(state.remainingBag), Set(1...90))
            XCTAssertTrue(state.drawnNumbers.isEmpty)
            XCTAssertFalse(state.isFinished)

            let distinctColors = Set(state.players.map(\.ticket.color))
            XCTAssertEqual(distinctColors.count, count, "Mỗi người chơi phải có sắc màu giấy riêng")

            let distinctSerials = Set(state.players.map(\.ticket.serialNumber))
            XCTAssertEqual(distinctSerials.count, count, "Mỗi tờ giấy phải có số sê-ri riêng")

            for player in state.players {
                XCTAssertTrue(LTTicketGenerator.isValidTicket(player.ticket))
                XCTAssertFalse(player.isAI)
            }
        }
    }

    func testDrawEventuallyProducesKinhWinnerWithoutDuplicateDraws() {
        var rng = SeededRNG(state: 424242)
        var state = LTEngine.newMatch(
            mode: .passAndPlay(playerCount: 4, playerNames: ["An", "Bình", "Chi", "Dũng"]),
            using: &rng
        )

        var safetySteps = 0
        while !state.isFinished && safetySteps < 95 {
            let outcome = LTEngine.drawNextNumber(state: &state, autoMarkHuman: true)
            XCTAssertNotNil(outcome)
            safetySteps += 1
        }

        XCTAssertTrue(state.isFinished, "Ván Lô Tô chắc chắn phải kết thúc khi có người Kinh")
        XCTAssertFalse(state.winners.isEmpty, "Phải có ít nhất 1 người thắng Kinh")
        XCTAssertEqual(Set(state.drawnNumbers).count, state.drawnNumbers.count, "Không được bốc trùng con số nào")

        for winner in state.winners {
            let player = state.player(withId: winner.playerId)
            XCTAssertNotNil(player)
            XCTAssertEqual(winner.winningNumbers.count, 5)
            XCTAssertTrue(winner.winningNumbers.allSatisfy { state.drawnSet.contains($0) })
            XCTAssertEqual(player?.wins, 1)
        }
    }

    func testManualDaubAndClaimKinhValidation() {
        var rng = SeededRNG(state: 13579)
        var state = LTEngine.newMatch(
            mode: .vsAI(playerCount: 2, playerNames: ["Bạn", "Cô Ba"]),
            using: &rng
        )

        let targetRowNums = state.players[0].ticket.numbers(inRow: 0)
        XCTAssertEqual(targetRowNums.count, 5)

        // Không thể đánh dấu số chưa được bốc
        XCTAssertFalse(LTEngine.markNumber(targetRowNums[0], forPlayerId: 0, in: &state))
        XCTAssertNil(LTEngine.claimKinh(forPlayerId: 0, in: &state))

        // Sắp xếp túi để 5 số đầu tiên bốc ra đúng là 5 số của hàng 0 (lấy từ cuối mảng remainingBag)
        state.remainingBag.removeAll { targetRowNums.contains($0) }
        state.remainingBag.append(contentsOf: targetRowNums.reversed())

        // Bốc 4 số đầu tiên -> người chơi tự dò tay đạt trạng thái Chờ Kinh (4/5)
        for i in 0..<4 {
            let out = LTEngine.drawNextNumber(state: &state, autoMarkHuman: false)
            XCTAssertEqual(out?.drawnNumber, targetRowNums[i])
            XCTAssertTrue(LTEngine.markNumber(targetRowNums[i], forPlayerId: 0, in: &state))
        }

        XCTAssertEqual(state.players[0].waitingKinhRows.count, 1, "Đủ 4/5 phải ở trạng thái Chờ Kinh")
        XCTAssertNil(LTEngine.claimKinh(forPlayerId: 0, in: &state), "Mới 4/5 không được phép hô Kinh")

        // Bốc số thứ 5 -> người chơi sẵn sàng hô Kinh!
        let fifth = LTEngine.drawNextNumber(state: &state, autoMarkHuman: false)
        XCTAssertEqual(fifth?.drawnNumber, targetRowNums[4])
        XCTAssertEqual(fifth?.humanReadyToClaimKinh, true)

        let winner = LTEngine.claimKinh(forPlayerId: 0, in: &state)
        XCTAssertNotNil(winner)
        XCTAssertEqual(winner?.playerId, 0)
        XCTAssertEqual(winner?.winningRowIndex, 0)
        XCTAssertTrue(state.isFinished)
    }

    func testAllNinetyRhymesAndVietnameseReadingsArePresent() {
        for number in 1...90 {
            let call = LTRhymes.call(for: number)
            XCTAssertFalse(call.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, "Thiếu câu rao cho số \(number)")
            XCTAssertFalse(call.contains("Con số"), "Câu rao không chứa cụm 'Con số'")
            let reading = LTRhymes.vietnameseReading(for: number)
            XCTAssertFalse(reading.isEmpty)
            XCTAssertEqual(LTRhymes.spokenPhrase(for: number, includeRhyme: false), reading, "Đọc thẳng con số, bỏ 'Con số...'")
        }
        XCTAssertEqual(LTRhymes.vietnameseReading(for: 1), "một")
        XCTAssertEqual(LTRhymes.vietnameseReading(for: 15), "mười lăm")
        XCTAssertEqual(LTRhymes.vietnameseReading(for: 17), "mười bảy")
        XCTAssertEqual(LTRhymes.vietnameseReading(for: 21), "hai mốt")
        XCTAssertEqual(LTRhymes.vietnameseReading(for: 48), "bốn tám")
        XCTAssertEqual(LTRhymes.vietnameseReading(for: 55), "năm lăm")
        XCTAssertEqual(LTRhymes.vietnameseReading(for: 90), "chín mươi")
    }
}
