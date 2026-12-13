import XCTest
@testable import DanGianViet

final class CoTuongEngineTests: XCTestCase {

    func testInitialBoardHas32PiecesAndRedStarts() {
        let state = CTBoardState.initial()
        XCTAssertEqual(state.grid.compactMap { $0 }.count, 32)
        XCTAssertEqual(state.currentTurn, .red)
        XCTAssertFalse(state.isGameOver)
        XCTAssertEqual(CTEngine.generalCoord(for: .red, in: state), CTCoord(col: 4, row: 9))
        XCTAssertEqual(CTEngine.generalCoord(for: .black, in: state), CTCoord(col: 4, row: 0))

        // Khai cuộc Đỏ chuẩn phải có đúng 44 nước đi hợp lệ
        let openingMoves = CTEngine.allLegalMoves(for: .red, in: state)
        XCTAssertEqual(openingMoves.count, 44, "Khai cuộc Cờ Tướng Đỏ phải có đúng 44 nước đi hợp lệ")
    }

    func testFlyingGeneralRuleForbidsFacingGenerals() {
        var state = CTBoardState(
            grid: [CTPiece?](repeating: nil, count: 90),
            currentTurn: .red,
            moveCount: 0,
            halfMoveClock: 0,
            lastMove: nil,
            capturedByRed: [],
            capturedByBlack: [],
            outcome: nil
        )
        // Đặt Tướng Đen (4,0), Tướng Đỏ (4,9) và duy nhất 1 Xe Đỏ chắn ở (4,5)
        state.setPiece(CTPiece(id: 1, side: .black, type: .general), at: CTCoord(col: 4, row: 0))
        state.setPiece(CTPiece(id: 2, side: .red, type: .general), at: CTCoord(col: 4, row: 9))
        state.setPiece(CTPiece(id: 3, side: .red, type: .chariot), at: CTCoord(col: 4, row: 5))

        // Xe Đỏ KHÔNG được đi ngang rời khỏi cột 4 vì sẽ làm 2 Tướng Lộ Mặt nhau!
        let chariotMoves = CTEngine.legalMoves(from: CTCoord(col: 4, row: 5), in: state)
        XCTAssertTrue(chariotMoves.allSatisfy { $0.to.col == 4 }, "Xe chắn giữa 2 Tướng không được rời khỏi cột 4")
    }

    func testHorseLegBlockingAndElephantEyeBlocking() {
        var state = CTBoardState(
            grid: [CTPiece?](repeating: nil, count: 90),
            currentTurn: .red,
            moveCount: 0,
            halfMoveClock: 0,
            lastMove: nil,
            capturedByRed: [],
            capturedByBlack: [],
            outcome: nil
        )
        state.setPiece(CTPiece(id: 1, side: .black, type: .general), at: CTCoord(col: 3, row: 0))
        state.setPiece(CTPiece(id: 2, side: .red, type: .general), at: CTCoord(col: 4, row: 9))
        state.setPiece(CTPiece(id: 3, side: .red, type: .horse), at: CTCoord(col: 4, row: 5))
        // Cản chân Mã hướng lên trên tại (4,4)
        state.setPiece(CTPiece(id: 4, side: .red, type: .soldier), at: CTCoord(col: 4, row: 4))

        let horseMoves = CTEngine.legalMoves(from: CTCoord(col: 4, row: 5), in: state)
        XCTAssertFalse(horseMoves.contains { $0.to == CTCoord(col: 3, row: 3) }, "Bị cản chân trên nên Mã không nhảy lên trái được")
        XCTAssertFalse(horseMoves.contains { $0.to == CTCoord(col: 5, row: 3) }, "Bị cản chân trên nên Mã không nhảy lên phải được")
        XCTAssertTrue(horseMoves.contains { $0.to == CTCoord(col: 2, row: 4) }, "Chân trái trống nên Mã vẫn nhảy sang trái được")

        // Kiểm tra Tượng bị cản mắt và không được qua sông (row >= 5 cho Đỏ)
        state.setPiece(CTPiece(id: 5, side: .red, type: .elephant), at: CTCoord(col: 2, row: 5))
        state.setPiece(CTPiece(id: 6, side: .black, type: .soldier), at: CTCoord(col: 3, row: 6)) // Cản mắt dưới-phải
        let elephantMoves = CTEngine.legalMoves(from: CTCoord(col: 2, row: 5), in: state)
        XCTAssertTrue(elephantMoves.allSatisfy { $0.to.row >= 5 }, "Tượng Đỏ không bao giờ được qua sông (row < 5)")
        XCTAssertFalse(elephantMoves.contains { $0.to == CTCoord(col: 4, row: 7) }, "Bị cản mắt tại (3,6) nên không đi tới (4,7) được")
        XCTAssertTrue(elephantMoves.contains { $0.to == CTCoord(col: 0, row: 7) }, "Mắt trái-dưới trống nên đi tới (0,7) được")
    }

    func testCannonJumpsExactlyOneScreenToCapture() {
        var state = CTBoardState(
            grid: [CTPiece?](repeating: nil, count: 90),
            currentTurn: .red,
            moveCount: 0,
            halfMoveClock: 0,
            lastMove: nil,
            capturedByRed: [],
            capturedByBlack: [],
            outcome: nil
        )
        state.setPiece(CTPiece(id: 1, side: .black, type: .general), at: CTCoord(col: 3, row: 0))
        state.setPiece(CTPiece(id: 2, side: .red, type: .general), at: CTCoord(col: 4, row: 9))
        state.setPiece(CTPiece(id: 3, side: .red, type: .cannon), at: CTCoord(col: 1, row: 7))
        state.setPiece(CTPiece(id: 4, side: .red, type: .soldier), at: CTCoord(col: 1, row: 5))   // Ngòi Pháo
        state.setPiece(CTPiece(id: 5, side: .black, type: .chariot), at: CTCoord(col: 1, row: 2)) // Mục tiêu ăn!
        state.setPiece(CTPiece(id: 6, side: .black, type: .horse), at: CTCoord(col: 1, row: 0))   // Phía sau mục tiêu (2 ngòi -> không ăn được!)

        let cannonMoves = CTEngine.legalMoves(from: CTCoord(col: 1, row: 7), in: state)
        XCTAssertTrue(cannonMoves.contains { $0.to == CTCoord(col: 1, row: 2) && $0.captured?.id == 5 })
        XCTAssertFalse(cannonMoves.contains { $0.to == CTCoord(col: 1, row: 0) }, "Pháo không được nhảy qua 2 quân")
        XCTAssertFalse(cannonMoves.contains { $0.to == CTCoord(col: 1, row: 3) }, "Pháo không được nhảy ngòi xuống ô trống")
    }

    func testSoldierMovesSidewaysOnlyAfterCrossingRiver() {
        var state = CTBoardState(
            grid: [CTPiece?](repeating: nil, count: 90),
            currentTurn: .red,
            moveCount: 0,
            halfMoveClock: 0,
            lastMove: nil,
            capturedByRed: [],
            capturedByBlack: [],
            outcome: nil
        )
        state.setPiece(CTPiece(id: 1, side: .black, type: .general), at: CTCoord(col: 3, row: 0))
        state.setPiece(CTPiece(id: 2, side: .red, type: .general), at: CTCoord(col: 4, row: 9))
        state.setPiece(CTPiece(id: 3, side: .red, type: .soldier), at: CTCoord(col: 2, row: 5)) // Chưa qua sông
        state.setPiece(CTPiece(id: 4, side: .red, type: .soldier), at: CTCoord(col: 6, row: 4)) // Đã qua sông

        let beforeRiver = CTEngine.legalMoves(from: CTCoord(col: 2, row: 5), in: state)
        XCTAssertEqual(beforeRiver.count, 1)
        XCTAssertEqual(beforeRiver[0].to, CTCoord(col: 2, row: 4))

        let afterRiver = CTEngine.legalMoves(from: CTCoord(col: 6, row: 4), in: state)
        XCTAssertEqual(afterRiver.count, 3)
        XCTAssertTrue(afterRiver.contains { $0.to == CTCoord(col: 6, row: 3) })
        XCTAssertTrue(afterRiver.contains { $0.to == CTCoord(col: 5, row: 4) })
        XCTAssertTrue(afterRiver.contains { $0.to == CTCoord(col: 7, row: 4) })
    }

    func testCheckmateDetectionAndAIFindsMateInOne() {
        var state = CTBoardState(
            grid: [CTPiece?](repeating: nil, count: 90),
            currentTurn: .red,
            moveCount: 0,
            halfMoveClock: 0,
            lastMove: nil,
            capturedByRed: [],
            capturedByBlack: [],
            outcome: nil
        )
        // Thế chiếu bí 1 nước kinh điển (Bạch Kiểm Tướng + Xe đâm đáy):
        // Tướng Đen ở (4,0), Tướng Đỏ đối diện ở (4,9) khóa cột 4 và khóa (3,0)? Không, đặt thêm Xe Đỏ ở (3,5) khóa cột 3 & Xe Đỏ ở (5,1) đâm xuống (5,0) chiếu bí!
        state.setPiece(CTPiece(id: 1, side: .black, type: .general), at: CTCoord(col: 4, row: 0))
        state.setPiece(CTPiece(id: 2, side: .red, type: .general), at: CTCoord(col: 5, row: 9))
        state.setPiece(CTPiece(id: 3, side: .red, type: .chariot), at: CTCoord(col: 3, row: 1)) // Khóa hàng 1 & cột 3
        state.setPiece(CTPiece(id: 4, side: .red, type: .chariot), at: CTCoord(col: 8, row: 2)) // Đâm lên (8,0) chiếu bí ngay!

        guard let aiMove = CTAI.bestMove(for: state, difficulty: .medium) else {
            XCTFail("AI phải tìm ra nước chiếu bí")
            return
        }
        let after = CTEngine.executeMove(aiMove, on: state)
        XCTAssertEqual(after.outcome, .checkmate(winner: .red), "AI phải chọn nước Chiếu Bí 1 nước!")
    }
}
