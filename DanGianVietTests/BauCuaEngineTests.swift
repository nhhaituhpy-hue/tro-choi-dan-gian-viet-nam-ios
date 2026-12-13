import XCTest
@testable import DanGianViet

/// Bộ kiểm thử đơn vị cho động cơ xáo ngẫu nhiên, phân loại kết quả (bình thường / 2 mặt / 3 mặt giống nhau)
/// và chuyển đổi trạng thái chu trình Đậy nắp → Xáo bát → Mở nắp của trò chơi Bầu Cua.
final class BauCuaEngineTests: XCTestCase {

    private struct SeededRNG: RandomNumberGenerator {
        var state: UInt64

        mutating func next() -> UInt64 {
            state = state &* 6364136223846793005 &+ 1442695040888963407
            return state
        }
    }

    func testMascotCaseCountAndAssets() {
        XCTAssertEqual(Mascot.allCases.count, 6)
        for mascot in Mascot.allCases {
            XCTAssertFalse(mascot.displayName.isEmpty)
            XCTAssertFalse(mascot.folkPhrase.isEmpty)
            XCTAssertEqual(mascot.assetName, "mascot_\(mascot.rawValue)")
        }
    }

    func testClassifyNormalThreeDistinctFaces() {
        let roll = RollResult(roundNumber: 1, faces: [.bau, .cua, .tom])
        XCTAssertEqual(roll.tier, .normal)
        XCTAssertFalse(roll.tier.isCelebratory)
        XCTAssertEqual(roll.count(of: .bau), 1)
        XCTAssertEqual(roll.count(of: .cua), 1)
        XCTAssertEqual(roll.count(of: .tom), 1)
        XCTAssertEqual(roll.count(of: .nai), 0)
        XCTAssertEqual(roll.summaryLine, "Bầu • Cua • Tôm")
    }

    func testClassifyDoubleMatch() {
        let roll = RollResult(roundNumber: 2, faces: [.ga, .ca, .ga])
        XCTAssertEqual(roll.tier, .doubleMatch(.ga))
        XCTAssertTrue(roll.tier.isCelebratory)
        XCTAssertEqual(roll.count(of: .ga), 2)
        XCTAssertEqual(roll.count(of: .ca), 1)
        XCTAssertEqual(roll.summaryLine, "2 Gà • 1 Cá")
        XCTAssertTrue(roll.celebrationHeadline.contains("2 GÀ"))
    }

    func testClassifyTripleMatch() {
        let roll = RollResult(roundNumber: 3, faces: [.nai, .nai, .nai])
        XCTAssertEqual(roll.tier, .tripleMatch(.nai))
        XCTAssertTrue(roll.tier.isCelebratory)
        XCTAssertEqual(roll.count(of: .nai), 3)
        XCTAssertEqual(roll.summaryLine, "3 Nai")
        XCTAssertTrue(roll.celebrationHeadline.contains("TAM BẢO"))
    }

    func testBowlPhaseTransitionsAndPermissions() {
        XCTAssertTrue(BowlPhase.openInitial.canCloseLid)
        XCTAssertFalse(BowlPhase.openInitial.canShake)
        XCTAssertFalse(BowlPhase.openInitial.canOpenLid)
        XCTAssertFalse(BowlPhase.openInitial.isLidCoveringPlate)

        XCTAssertFalse(BowlPhase.closed.canCloseLid)
        XCTAssertTrue(BowlPhase.closed.canShake)
        XCTAssertTrue(BowlPhase.closed.canOpenLid)
        XCTAssertTrue(BowlPhase.closed.isLidCoveringPlate)

        XCTAssertFalse(BowlPhase.shaking.canCloseLid)
        XCTAssertFalse(BowlPhase.shaking.canShake)
        XCTAssertFalse(BowlPhase.shaking.canOpenLid)
        XCTAssertTrue(BowlPhase.shaking.isLidCoveringPlate)

        XCTAssertFalse(BowlPhase.shaken.canCloseLid)
        XCTAssertTrue(BowlPhase.shaken.canShake)
        XCTAssertTrue(BowlPhase.shaken.canOpenLid)
        XCTAssertTrue(BowlPhase.shaken.isLidCoveringPlate)

        XCTAssertTrue(BowlPhase.revealed.canCloseLid)
        XCTAssertFalse(BowlPhase.revealed.canShake)
        XCTAssertFalse(BowlPhase.revealed.canOpenLid)
        XCTAssertFalse(BowlPhase.revealed.isLidCoveringPlate)
    }

    func testRollFairnessAndPlacementsAreNonOverlapping() {
        var rng = SeededRNG(state: 20261213)
        var counts: [Mascot: Int] = [:]
        var doubleCount = 0
        var tripleCount = 0
        let iterations = 1200

        for round in 1...iterations {
            let result = BauCuaEngine.roll(roundNumber: round, using: &rng)
            XCTAssertEqual(result.faces.count, 3)
            XCTAssertEqual(result.placements.count, 3)
            XCTAssertEqual(result.roundNumber, round)

            for face in result.faces {
                counts[face, default: 0] += 1
            }

            switch result.tier {
            case .doubleMatch: doubleCount += 1
            case .tripleMatch: tripleCount += 1
            case .normal: break
            }

            // Kiểm tra 3 viên xúc xắc luôn nằm gọn gần nhau đẹp mắt & tách bạch tuyệt đối không đè nhau
            for i in 0..<3 {
                let p = result.placements[i]
                let radius = hypot(p.normalizedOffsetX, p.normalizedOffsetY)
                XCTAssertGreaterThanOrEqual(radius, 0.39)
                XCTAssertLessThanOrEqual(radius, 0.45)
                for j in (i + 1)..<3 {
                    let q = result.placements[j]
                    let dist = hypot(p.normalizedOffsetX - q.normalizedOffsetX, p.normalizedOffsetY - q.normalizedOffsetY)
                    XCTAssertGreaterThan(dist, 0.62, "Xúc xắc bị quá sát nhau ở lượt \(round)")
                }
            }
        }

        // Mỗi trong 6 mặt phải xuất hiện cân bằng (kỳ vọng ~600 lần trong 3600 lần gieo)
        for mascot in Mascot.allCases {
            let c = counts[mascot] ?? 0
            XCTAssertGreaterThan(c, 450, "\(mascot.displayName) xuất hiện quá ít: \(c)")
            XCTAssertLessThan(c, 750, "\(mascot.displayName) xuất hiện quá nhiều: \(c)")
        }

        XCTAssertGreaterThan(doubleCount, 300, "Kỳ vọng ~41.7% ra 2 mặt giống nhau")
        XCTAssertGreaterThan(tripleCount, 10, "Kỳ vọng ~2.8% ra 3 mặt giống nhau")
    }

    @MainActor
    func testPeekAndOpenLidNeverChangesRolledFaces() async {
        let settings = BCSettingsStore()
        let vm = BauCuaViewModel(settings: settings)
        vm.closeLid()
        vm.shakeBowl()
        // Chờ hoạt ảnh xáo kết thúc (~1.3s)
        try? await Task.sleep(nanoseconds: 1_350_000_000)
        XCTAssertEqual(vm.phase, .shaken)

        // Ghi nhận đúng 3 mặt người chơi thấy khi kéo nắp "nặn bát"
        let peekedRoll = vm.currentRoll

        // Mở nắp bằng nút MỞ NẮP
        vm.openLid()
        XCTAssertEqual(vm.phase, .revealed)
        XCTAssertEqual(vm.currentRoll.faces, peekedRoll.faces, "Mở nắp tuyệt đối KHÔNG được đổi kết quả đã thấy khi kéo bát!")
        XCTAssertEqual(vm.currentRoll.id, peekedRoll.id)
        XCTAssertEqual(vm.history.first?.faces, peekedRoll.faces)
    }
}
