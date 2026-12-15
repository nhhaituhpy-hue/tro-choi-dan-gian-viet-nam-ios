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

    func testEasyWaveHasNoStrawPotsAndIncludesGoldTreasurePot() {
        var rng = SeededRNG(state: 2026)
        let wave = DNEngine.generateWave(difficulty: .easy, waveNumber: 1, using: &rng)
        XCTAssertEqual(wave.count, DNDifficulty.easy.potsPerWave)
        XCTAssertEqual(wave.filter { $0.kind == .straw }.count, 0, "Cấp Bé Tập Chơi không có niêu rơm")
        XCTAssertGreaterThanOrEqual(wave.filter { $0.kind == .gold }.count, 1, "Mỗi đợt phải có ít nhất 1 Niêu Vàng")
        XCTAssertTrue(wave.allSatisfy { $0.gift != nil && !$0.isBroken })
    }

    func testBullseyeHitAwardsPointsComboAndGift() {
        var rng = SeededRNG(state: 777)
        var state = DNEngine.newMatch(mode: .solo(difficulty: .easy, playerName: "Bé An"), using: &rng)
        let firstPot = state.pots[0]
        let exactX = firstPot.currentX(at: 0.0, difficulty: .easy)

        let out1 = DNEngine.performSwing(strikerX: exactX, at: 0.0, state: &state)
        XCTAssertNotNil(out1)
        XCTAssertEqual(out1?.hitPotId, firstPot.id)
        XCTAssertEqual(out1?.pointsEarned, firstPot.kind.basePoints + 5, "Đập chuẩn tâm được thưởng +5 điểm")
        XCTAssertEqual(out1?.newStreak, 1)
        XCTAssertNotNil(out1?.unlockedGift)
        XCTAssertEqual(state.players[0].smashedCount, 1)
        XCTAssertEqual(state.turnsRemaining, state.totalTurns - 1)

        // Đập trúng niêu thứ 2 liên tiếp -> thưởng Combo x2 (+5) + Bullseye (+5)
        let secondPot = state.pots[1]
        let exactX2 = secondPot.currentX(at: 0.0, difficulty: .easy)
        let out2 = DNEngine.performSwing(strikerX: exactX2, at: 0.0, state: &state)
        XCTAssertEqual(out2?.newStreak, 2)
        XCTAssertEqual(out2?.pointsEarned, secondPot.kind.basePoints + 5 + 5)
        XCTAssertEqual(state.players[0].bestStreak, 2)
    }

    func testStrawPotAndMissDoNotDeductPoints() {
        var rng = SeededRNG(state: 4242)
        var state = DNEngine.newMatch(mode: .solo(difficulty: .medium, playerName: "Bé"), using: &rng)
        guard let strawPot = state.pots.first(where: { $0.kind == .straw }) else {
            XCTFail("Cấp Hội Xuân phải có 1 niêu rơm")
            return
        }

        let sx = strawPot.currentX(at: 0.0, difficulty: .medium)
        let strawOut = DNEngine.performSwing(strikerX: sx, at: 0.0, state: &state)
        XCTAssertEqual(strawOut?.resultKind, .strawDummy)
        XCTAssertEqual(strawOut?.pointsEarned, 0)
        XCTAssertEqual(state.players[0].score, 0, "Đập niêu rơm không trừ điểm bé")

        // Đập lệch xa hoàn toàn -> miss
        let missOut = DNEngine.performSwing(strikerX: 0.01, at: 0.0, state: &state)
        XCTAssertEqual(missOut?.resultKind, .miss)
        XCTAssertEqual(missOut?.pointsEarned, 0)
        XCTAssertEqual(state.players[0].score, 0)
    }

    func testWaveClearsWhenAllRewardPotsBrokenAndTwoPlayersAlternateTurns() {
        var rng = SeededRNG(state: 9999)
        var state = DNEngine.newMatch(
            mode: .twoPlayers(difficulty: .easy, player1Name: "Bé", player2Name: "Ba"),
            using: &rng
        )
        XCTAssertEqual(state.activePlayerIndex, 0)
        XCTAssertEqual(state.totalTurns, 12)

        var sawWaveClear = false
        for i in 0..<state.pots.count {
            let expectedPlayer = i % 2
            XCTAssertEqual(state.activePlayerIndex, expectedPlayer, "Hai người chơi phải luân phiên từng lượt")
            let potX = state.pots[i].currentX(at: 0.0, difficulty: .easy)
            let out = DNEngine.performSwing(strikerX: potX, at: 0.0, state: &state)
            if i == state.pots.count - 1 {
                sawWaveClear = out?.waveCleared ?? false
            }
        }
        XCTAssertTrue(sawWaveClear, "Khi vỡ hết niêu quà của đợt hiện tại phải báo waveCleared = true")

        DNEngine.advanceToNextWave(state: &state, using: &rng)
        XCTAssertEqual(state.waveNumber, 2)
        XCTAssertTrue(state.pots.allSatisfy { !$0.isBroken })
    }
}
