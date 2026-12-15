import XCTest
@testable import DanGianViet

final class DapNieuEngineTests: XCTestCase {

    private struct SeededRNG: RandomNumberGenerator {
        var state: UInt64
        mutating func next() -> UInt64 {
            state = state &* 6364136223846793005 &+ 1442695040888963407
            return state
        }
    }

    func testThreeLivesModeDeductsLifeOnMissAndEndsAtZeroLives() {
        var rng = SeededRNG(state: 2026)
        var state = DNEngine.newMatch(
            mode: .solo(rule: .lives, difficulty: .easy, playerName: "Bé An"),
            using: &rng
        )
        XCTAssertEqual(state.players[0].lives, 3)
        XCTAssertFalse(state.isFinished)

        // Đánh hụt 2 lần -> còn 1 mạng
        for expectedLives in [2, 1] {
            let out = DNEngine.performSwing(strikerX: 0.01, at: 0.0, state: &state)
            XCTAssertEqual(out?.resultKind, .miss)
            XCTAssertEqual(out?.lostLife, true)
            XCTAssertEqual(state.players[0].lives, expectedLives)
            XCTAssertFalse(state.isFinished)
        }

        // Đánh hụt lần thứ 3 -> còn 0 mạng -> kết thúc ván!
        let finalMiss = DNEngine.performSwing(strikerX: 0.01, at: 0.0, state: &state)
        XCTAssertEqual(finalMiss?.lostLife, true)
        XCTAssertEqual(state.players[0].lives, 0)
        XCTAssertTrue(state.isFinished)
    }

    func testTenConsecutiveHitsHealsOneLifeInLivesMode() {
        var rng = SeededRNG(state: 7777)
        var state = DNEngine.newMatch(
            mode: .solo(rule: .lives, difficulty: .easy, playerName: "Bé"),
            using: &rng
        )

        // Hụt 1 phát để còn 2 mạng
        _ = DNEngine.performSwing(strikerX: 0.01, at: 0.0, state: &state)
        XCTAssertEqual(state.players[0].lives, 2)

        // Đập trúng liên tiếp 10 niêu (tự lên đợt mới khi hết niêu)
        var healedOnTenth = false
        for hitIdx in 1...10 {
            if let pot = state.pots.first(where: { !$0.isBroken }) {
                let px = pot.currentX(at: 0.0, difficulty: .easy)
                let out = DNEngine.performSwing(strikerX: px, at: 0.0, state: &state)
                XCTAssertEqual(out?.newStreak, hitIdx)
                if hitIdx == 10 {
                    healedOnTenth = out?.healedLife ?? false
                }
                if out?.waveCleared == true {
                    DNEngine.advanceToNextWave(state: &state, using: &rng)
                }
            }
        }

        XCTAssertTrue(healedOnTenth, "Đập trúng liên tiếp 10 niêu phải tự hồi lại 1 mạng")
        XCTAssertEqual(state.players[0].lives, 3, "Mạng phải hồi từ 2 lên 3")
    }

    func testTimed60sModeAllowsUnlimitedMissesAndSupportsTwoPlayerHandoff() {
        var rng = SeededRNG(state: 5555)
        var state = DNEngine.newMatch(
            mode: .twoPlayers(rule: .timed60s, difficulty: .medium, player1Name: "Bé", player2Name: "Ba"),
            using: &rng
        )
        XCTAssertEqual(state.timeRemainingSeconds, 60.0)
        XCTAssertEqual(state.activePlayerIndex, 0)

        // Đập hụt 5 lần liên tiếp trong chế độ 1 Phút -> KHÔNG mất mạng, KHÔNG kết thúc!
        for _ in 0..<5 {
            let out = DNEngine.performSwing(strikerX: 0.01, at: 0.0, state: &state)
            XCTAssertEqual(out?.resultKind, .miss)
            XCTAssertEqual(out?.lostLife, false)
            XCTAssertEqual(state.players[0].lives, 3)
            XCTAssertFalse(state.isFinished)
        }

        // Hết 60 giây lượt Người 1 -> chuyển sang màn hình chờ Người 2
        DNEngine.completeTimedRound(state: &state)
        XCTAssertTrue(state.awaitingSecondPlayerStart)
        XCTAssertFalse(state.isFinished)

        // Bắt đầu 60 giây lượt Người 2
        DNEngine.startSecondPlayerTimedRound(state: &state, using: &rng)
        XCTAssertFalse(state.awaitingSecondPlayerStart)
        XCTAssertEqual(state.activePlayerIndex, 1)
        XCTAssertEqual(state.timeRemainingSeconds, 60.0)

        // Hết 60 giây lượt Người 2 -> kết thúc trận đấu!
        DNEngine.completeTimedRound(state: &state)
        XCTAssertTrue(state.isFinished)
    }

    func testMysteryStrawPotDoesNotDeductLife() {
        var rng = SeededRNG(state: 4242)
        var state = DNEngine.newMatch(
            mode: .solo(rule: .lives, difficulty: .medium, playerName: "Bé"),
            using: &rng
        )
        guard let strawPot = state.pots.first(where: { $0.kind == .straw }) else {
            XCTFail("Cấp Hội Xuân phải có 1 niêu rơm bí mật")
            return
        }

        let sx = strawPot.currentX(at: 0.0, difficulty: .medium)
        let out = DNEngine.performSwing(strikerX: sx, at: 0.0, state: &state)
        XCTAssertEqual(out?.resultKind, .strawDummy)
        XCTAssertEqual(out?.lostLife, false)
        XCTAssertEqual(state.players[0].lives, 3, "Đập trúng niêu rơm bí mật không bị mất mạng")
    }

    func testTimed60sModeAddsTenSecondsEveryTenConsecutiveHits() {
        var rng = SeededRNG(state: 8888)
        var state = DNEngine.newMatch(
            mode: .solo(rule: .timed60s, difficulty: .easy, playerName: "Bé"),
            using: &rng
        )
        XCTAssertEqual(state.timeRemainingSeconds, 60.0)

        for hitIdx in 1...20 {
            if let pot = state.pots.first(where: { !$0.isBroken }) {
                let px = pot.currentX(at: 0.0, difficulty: .easy)
                let out = DNEngine.performSwing(strikerX: px, at: 0.0, state: &state)
                if hitIdx == 10 || hitIdx == 20 {
                    XCTAssertEqual(out?.bonusSecondsAdded, 10.0, "Mốc chuỗi \(hitIdx) phải cộng dồn +10 giây")
                } else {
                    XCTAssertEqual(out?.bonusSecondsAdded, 0.0)
                }
                if out?.waveCleared == true {
                    DNEngine.advanceToNextWave(state: &state, using: &rng)
                }
            }
        }

        XCTAssertEqual(state.timeRemainingSeconds, 80.0, "20 niêu liên tiếp phải cộng dồn 2 lần (+20 giây -> 80s)")
    }
}
