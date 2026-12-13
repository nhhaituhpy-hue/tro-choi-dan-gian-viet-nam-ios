import XCTest
@testable import DanGianViet

final class CoCaNguaEngineTests: XCTestCase {

    func testOuterTrackGeometryHas56UniqueAdjacentSquares() {
        let coords = CNBoardGeometry.outerTrackCoords
        XCTAssertEqual(coords.count, 56, "Đường vòng Cờ Cá Ngựa chuẩn VN phải có đúng 56 ô")
        XCTAssertEqual(Set(coords).count, 56, "Tất cả 56 ô đường vòng phải phân biệt")

        for i in 0..<56 {
            let a = coords[i]
            let b = coords[(i + 1) % 56]
            let manhattan = abs(a.col - b.col) + abs(a.row - b.row)
            XCTAssertEqual(manhattan, 1, "Ô \(i) và ô \((i + 1) % 56) phải liền kề nhau")
        }

        // Kiểm tra cửa chuồng của cả 4 màu đều sát bậc 1 của cầu thang chuồng màu đó
        for color in CNPlayerColor.allCases {
            let gate = coords[color.homeGateTrackIndex]
            let step1 = CNBoardGeometry.homeStepCoord(for: color, step: 1)
            let dist = abs(gate.col - step1.col) + abs(gate.row - step1.row)
            XCTAssertEqual(dist, 1, "Cửa chuồng \(color.displayName) phải liền kề bậc 1")

            // Không ô bậc chuồng nào trùng với đường vòng ngoài hay ô trung tâm (7,7)
            for s in 1...6 {
                let sc = CNBoardGeometry.homeStepCoord(for: color, step: s)
                XCTAssertFalse(coords.contains(sc))
                XCTAssertNotEqual(sc, CNGridCoord(col: 7, row: 7))
            }
        }
    }

    func testDeployOnlyOnOneOrSixAndGrantsBonusTurn() {
        let state = CNBoardState.initial(mode: .vsAI(playerCount: 4, difficulty: .medium))

        for roll in [2, 3, 4, 5] {
            let moves = CNEngine.validMoves(for: state, diceValue: roll)
            XCTAssertTrue(moves.isEmpty, "Không được xuất chuồng khi tung \(roll)")
        }

        for roll in [1, 6] {
            let moves = CNEngine.validMoves(for: state, diceValue: roll)
            XCTAssertEqual(moves.count, 4, "Cả 4 quân trong chuồng đều xuất quân được khi tung \(roll)")
            let res = CNEngine.executeMove(moves[0], on: state)
            XCTAssertTrue(res.grantedBonusTurn, "Tung \(roll) phải được thưởng thêm lượt")
            XCTAssertEqual(res.finalState.currentColor, .red)
            XCTAssertEqual(res.finalState.piece(withId: moves[0].pieceId)?.position, .onTrack(progress: 0))
        }
    }

    func testCannotJumpOverBlockingOwnOrEnemyHorse() {
        var state = CNBoardState.initial(mode: .vsAI(playerCount: 2, difficulty: .medium))
        // Đặt ngựa Đỏ 0 ở progress 2 (ô 2) và ngựa Xanh Lá 0 ở ô 5 (cách 3 ô phía trước)
        state.pieces[0].position = .onTrack(progress: 2)
        // Xanh lá startTrackIndex = 28 -> ô 5 là progress (5 - 28 + 56) % 56 = 33
        if let greenIdx = state.pieces.firstIndex(where: { $0.color == .green && $0.horseIndex == 0 }) {
            state.pieces[greenIdx].position = .onTrack(progress: 33)
        }

        // Tung 4: cố nhảy từ ô 2 qua ô 5 để tới ô 6 -> PHẢI BỊ CHẶN!
        let moves4 = CNEngine.validMoves(for: state, diceValue: 4)
        XCTAssertTrue(moves4.isEmpty, "Không được nhảy qua đầu ngựa địch đang chắn ở ô 5")

        // Tung 3: đáp ĐÚNG ô 5 -> ĐÁ NGỰA ĐỊCH về chuồng!
        let moves3 = CNEngine.validMoves(for: state, diceValue: 3)
        XCTAssertEqual(moves3.count, 1)
        XCTAssertEqual(moves3[0].kickedPiece?.color, .green)

        let res = CNEngine.executeMove(moves3[0], on: state)
        let greenPiece = res.finalState.pieces.first { $0.color == .green && $0.horseIndex == 0 }
        XCTAssertEqual(greenPiece?.position, .inStable, "Ngựa địch bị đá phải quay về chuồng")
        XCTAssertEqual(res.finalState.kickCounts[.red], 1)
    }

    func testMustStopAtHomeGateAndClimbExactUnblockedStep() {
        var state = CNBoardState.initial(mode: .vsAI(playerCount: 2, difficulty: .medium))
        // Đặt ngựa Đỏ 0 ở progress 53 (còn 2 ô tới cửa chuồng 55)
        state.pieces[0].position = .onTrack(progress: 53)

        // Tung 3 -> 53+3=56 > 55 -> KHÔNG đi được (phải dừng đúng cửa chuồng 55)
        XCTAssertTrue(CNEngine.validMoves(for: state, diceValue: 3).isEmpty)

        // Tung 2 -> đáp đúng cửa chuồng 55
        let gateMoves = CNEngine.validMoves(for: state, diceValue: 2)
        XCTAssertEqual(gateMoves.count, 1)
        XCTAssertEqual(gateMoves[0].toPosition, .onTrack(progress: 55))

        let atGate = CNEngine.executeMove(gateMoves[0], on: state).finalState
        var redTurnAtGate = atGate
        redTurnAtGate.currentTurnIndex = 0

        // Tại cửa chuồng 55, đổ 6 khi cầu thang trống -> leo thẳng bậc 6!
        let enter6 = CNEngine.validMoves(for: redTurnAtGate, diceValue: 6).first { $0.pieceId == state.pieces[0].id }
        XCTAssertNotNil(enter6)
        XCTAssertEqual(enter6?.toPosition, .inHome(step: 6))

        // Nếu đã có ngựa Đỏ 1 đứng ở bậc 4 -> ngựa Đỏ 0 ở cửa chuồng tung 5 KHÔNG được nhảy qua bậc 4!
        var blockedHome = redTurnAtGate
        blockedHome.pieces[1].position = .inHome(step: 4)
        let red0Move5 = CNEngine.validMoves(for: blockedHome, diceValue: 5).first { $0.pieceId == state.pieces[0].id }
        XCTAssertNil(red0Move5, "Không được nhảy qua đầu ngựa mình ở bậc 4 để lên bậc 5")
        // Nhưng ngựa Đỏ 1 đang ở bậc 4 tung 5 sẽ leo lên bậc 5 được!
        let red1Move5 = CNEngine.validMoves(for: blockedHome, diceValue: 5).first { $0.pieceId == state.pieces[1].id }
        XCTAssertEqual(red1Move5?.toPosition, .inHome(step: 5))
    }

    func testWinConditionRequiresSteps3456() {
        var state = CNBoardState.initial(mode: .vsAI(playerCount: 2, difficulty: .medium))
        state.pieces[0].position = .inHome(step: 6)
        state.pieces[1].position = .inHome(step: 5)
        state.pieces[2].position = .inHome(step: 4)
        state.pieces[3].position = .inHome(step: 2) // Mới ở bậc 2 -> chưa thắng!

        XCTAssertFalse(CNEngine.hasWon(color: .red, in: state, rules: .classicVietnamese))

        // Ngựa 3 ở bậc 2 tung 3 -> leo lên bậc 3 -> chiếm đủ {3, 4, 5, 6} -> CHIẾN THẮNG!
        let moves = CNEngine.validMoves(for: state, diceValue: 3)
        XCTAssertEqual(moves.count, 1)
        let res = CNEngine.executeMove(moves[0], on: state, rules: .classicVietnamese)
        XCTAssertTrue(res.didWin)
        XCTAssertEqual(res.finalState.winner, .red)
        XCTAssertTrue(res.finalState.isGameOver)
    }

    func testAIAlwaysPicksWinningMoveWhenAvailable() {
        var state = CNBoardState.initial(mode: .vsAI(playerCount: 2, difficulty: .hard))
        state.pieces[0].position = .inHome(step: 6)
        state.pieces[1].position = .inHome(step: 5)
        state.pieces[2].position = .inHome(step: 4)
        state.pieces[3].position = .onTrack(progress: 55) // Đứng cửa chuồng, đổ 3 là thắng ngay!

        let chosen = CNAI.chooseMove(for: state, diceValue: 3, difficulty: .hard)
        XCTAssertEqual(chosen?.toPosition, .inHome(step: 3))
    }
}
