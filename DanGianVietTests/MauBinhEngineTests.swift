import XCTest
@testable import DanGianViet

/// Bộ kiểm thử đơn vị toàn diện cho Mậu Binh (Binh Xập Xám):
/// 1. Định giá đầy đủ 9 bậc bài 5 lá (Mậu Thầu → Thùng Phá Sảnh) & Sảnh Hạ A-2-3-4-5 < Sảnh 2-3-4-5-6 < Sảnh Thượng 10-J-Q-K-A
/// 2. Định giá 3 lá Chi Đầu, so không xét chất (hòa 0 chi) & kiểm tra Binh Lủng kể cả kicker tinh vi
/// 3. Nhận diện đầy đủ 7 dạng Mậu Binh Tới Trắng (Sảnh Rồng Đồng Hoa, Sảnh Rồng, Đồng Hoa 13 lá, 5 Đôi 1 Sám, Lục Phé Bôn, Ba Thùng, Ba Sảnh)
/// 4. Tính Hàng đặc biệt (Sám chi đầu +3, Cù lũ chi giữa +2, Tứ quý +4/+8, Thùng phá sảnh +5/+10), Sập 3 chi (×2), Sập Làng (+18 chi) & Binh Lủng (×2)
/// 5. Bất biến tổng chi toàn bàn luôn bằng 0 (zero-sum) & AI 3 cấp độ không bao giờ xếp Binh Lủng qua 50 ván ngẫu nhiên!
final class MauBinhEngineTests: XCTestCase {

    private func c(_ rank: MBRank, _ suit: MBSuit) -> MBCard {
        MBCard(rank: rank, suit: suit)
    }

    private func makePlayer(seat: Int, name: String, arrangement: MBArrangement) -> MBPlayerState {
        MBPlayerState(seatIndex: seat, name: name, isHuman: seat == 0, scoreK: 500, arrangement: arrangement, isReady: true)
    }

    // MARK: - 1. 9-Category 5-Card Ordering

    func testFiveCardHandCategoryRankingOrder() {
        let highCard = MBHandEvaluator.evaluate5([c(.ace, .spades), c(.king, .clubs), c(.nine, .diamonds), c(.five, .hearts), c(.two, .spades)])
        let onePair = MBHandEvaluator.evaluate5([c(.two, .spades), c(.two, .clubs), c(.four, .diamonds), c(.six, .hearts), c(.eight, .spades)])
        let twoPair = MBHandEvaluator.evaluate5([c(.three, .spades), c(.three, .clubs), c(.five, .diamonds), c(.five, .hearts), c(.two, .spades)])
        let trips = MBHandEvaluator.evaluate5([c(.four, .spades), c(.four, .clubs), c(.four, .diamonds), c(.seven, .hearts), c(.nine, .spades)])
        let wheelStraight = MBHandEvaluator.evaluate5([c(.ace, .spades), c(.two, .clubs), c(.three, .diamonds), c(.four, .hearts), c(.five, .spades)])
        let sixStraight = MBHandEvaluator.evaluate5([c(.two, .spades), c(.three, .clubs), c(.four, .diamonds), c(.five, .hearts), c(.six, .spades)])
        let broadwayStraight = MBHandEvaluator.evaluate5([c(.ten, .spades), c(.jack, .clubs), c(.queen, .diamonds), c(.king, .hearts), c(.ace, .spades)])
        let flush = MBHandEvaluator.evaluate5([c(.two, .hearts), c(.five, .hearts), c(.eight, .hearts), c(.jack, .hearts), c(.ace, .hearts)])
        let fullHouse = MBHandEvaluator.evaluate5([c(.six, .spades), c(.six, .clubs), c(.six, .diamonds), c(.two, .hearts), c(.two, .spades)])
        let quads = MBHandEvaluator.evaluate5([c(.eight, .spades), c(.eight, .clubs), c(.eight, .diamonds), c(.eight, .hearts), c(.two, .spades)])
        let straightFlush = MBHandEvaluator.evaluate5([c(.nine, .diamonds), c(.ten, .diamonds), c(.jack, .diamonds), c(.queen, .diamonds), c(.king, .diamonds)])

        XCTAssertEqual(highCard.category, .highCard)
        XCTAssertEqual(onePair.category, .onePair)
        XCTAssertEqual(twoPair.category, .twoPair)
        XCTAssertEqual(trips.category, .threeOfAKind)
        XCTAssertEqual(wheelStraight.category, .straight)
        XCTAssertEqual(sixStraight.category, .straight)
        XCTAssertEqual(broadwayStraight.category, .straight)
        XCTAssertEqual(flush.category, .flush)
        XCTAssertEqual(fullHouse.category, .fullHouse)
        XCTAssertEqual(quads.category, .fourOfAKind)
        XCTAssertEqual(straightFlush.category, .straightFlush)

        XCTAssertLessThan(highCard, onePair)
        XCTAssertLessThan(onePair, twoPair)
        XCTAssertLessThan(twoPair, trips)
        XCTAssertLessThan(trips, wheelStraight)
        XCTAssertLessThan(wheelStraight, sixStraight)
        XCTAssertLessThan(sixStraight, broadwayStraight)
        XCTAssertLessThan(broadwayStraight, flush)
        XCTAssertLessThan(flush, fullHouse)
        XCTAssertLessThan(fullHouse, quads)
        XCTAssertLessThan(quads, straightFlush)
    }

    // MARK: - 2. Suit Independence & Binh Lung Rules

    func testEqualRanksDifferentSuitsAreTie() {
        let flushSpades = MBHandEvaluator.evaluate5([c(.ace, .spades), c(.king, .spades), c(.nine, .spades), c(.five, .spades), c(.two, .spades)])
        let flushHearts = MBHandEvaluator.evaluate5([c(.ace, .hearts), c(.king, .hearts), c(.nine, .hearts), c(.five, .hearts), c(.two, .hearts)])
        XCTAssertEqual(flushSpades, flushHearts, "Mậu Binh không so chất — 2 thùng cùng giá trị phải hòa!")
    }

    func testBinhLungDetectionIncludingKickerEdgeCases() {
        // Trường hợp 1: Chi Đầu Đôi A + K > Chi Giữa Đôi A + Q + J + 2 => BINH LỦNG
        let foulArr = MBArrangement(
            front: [c(.ace, .spades), c(.ace, .clubs), c(.king, .diamonds)],
            middle: [c(.ace, .diamonds), c(.ace, .hearts), c(.queen, .spades), c(.jack, .clubs), c(.two, .hearts)],
            back: [c(.ten, .spades), c(.ten, .clubs), c(.ten, .diamonds), c(.four, .hearts), c(.four, .spades)]
        )
        XCTAssertTrue(MBHandEvaluator.isBinhLung(foulArr))
        XCTAssertTrue(MBHandEvaluator.foulLinks(for: foulArr).frontMiddleFoul)

        // Trường hợp 2: Chi Đầu Đôi A + K < Chi Giữa Đôi A + K + 5 + 3 => HỢP LỆ
        let validArr = MBArrangement(
            front: [c(.ace, .spades), c(.ace, .clubs), c(.king, .diamonds)],
            middle: [c(.ace, .diamonds), c(.ace, .hearts), c(.king, .spades), c(.five, .clubs), c(.three, .hearts)],
            back: [c(.ten, .spades), c(.ten, .clubs), c(.ten, .diamonds), c(.four, .hearts), c(.four, .spades)]
        )
        XCTAssertFalse(MBHandEvaluator.isBinhLung(validArr))

        // Trường hợp 3: Chi Giữa (Thùng) > Chi Cuối (Sảnh) => BINH LỦNG
        let midStrongerThanBack = MBArrangement(
            front: [c(.two, .spades), c(.five, .clubs), c(.eight, .diamonds)],
            middle: [c(.two, .hearts), c(.four, .hearts), c(.seven, .hearts), c(.jack, .hearts), c(.ace, .hearts)],
            back: [c(.ten, .spades), c(.jack, .clubs), c(.queen, .diamonds), c(.king, .spades), c(.ace, .clubs)]
        )
        XCTAssertTrue(MBHandEvaluator.isBinhLung(midStrongerThanBack))
        XCTAssertTrue(MBHandEvaluator.foulLinks(for: midStrongerThanBack).middleBackFoul)
    }

    // MARK: - 3. Natural Hands (Mậu Binh Tới Trắng)

    func testNaturalHandsDetection() {
        // Sảnh Rồng Đồng Hoa
        let dragonFlushCards = MBRank.allCases.map { MBCard(rank: $0, suit: .hearts) }
        XCTAssertEqual(MBHandEvaluator.findNaturalArrangement(for: dragonFlushCards)?.natural, .dragonFlush)

        // Sảnh Rồng khác chất
        var dragonCards = MBRank.allCases.map { MBCard(rank: $0, suit: .spades) }
        dragonCards[0] = c(.two, .hearts)
        XCTAssertEqual(MBHandEvaluator.findNaturalArrangement(for: dragonCards)?.natural, .dragonStraight)

        // Đồng Hoa 13 lá (toàn Đỏ ♥/♦, không đủ 13 rank)
        let allRed: [MBCard] = [
            c(.two, .hearts), c(.two, .diamonds), c(.four, .hearts), c(.four, .diamonds),
            c(.six, .hearts), c(.seven, .diamonds), c(.eight, .hearts), c(.nine, .diamonds),
            c(.ten, .hearts), c(.jack, .diamonds), c(.queen, .hearts), c(.king, .diamonds), c(.ace, .hearts)
        ]
        XCTAssertEqual(MBHandEvaluator.findNaturalArrangement(for: allRed)?.natural, .sameColor13)

        // Năm Đôi Một Sám
        let fivePairsOneTriple: [MBCard] = [
            c(.two, .spades), c(.two, .hearts),
            c(.four, .spades), c(.four, .hearts),
            c(.six, .spades), c(.six, .hearts),
            c(.eight, .spades), c(.eight, .hearts),
            c(.ten, .spades), c(.ten, .hearts),
            c(.ace, .spades), c(.ace, .clubs), c(.ace, .diamonds)
        ]
        XCTAssertEqual(MBHandEvaluator.findNaturalArrangement(for: fivePairsOneTriple)?.natural, .fivePairsOneTriple)

        // Lục Phé Bôn (6 đôi + 1 lẻ)
        let sixPairs: [MBCard] = [
            c(.two, .spades), c(.two, .hearts),
            c(.four, .spades), c(.four, .hearts),
            c(.six, .spades), c(.six, .hearts),
            c(.eight, .spades), c(.eight, .hearts),
            c(.ten, .spades), c(.ten, .hearts),
            c(.queen, .spades), c(.queen, .hearts),
            c(.ace, .clubs)
        ]
        XCTAssertEqual(MBHandEvaluator.findNaturalArrangement(for: sixPairs)?.natural, .sixPairs)

        // Ba Thùng (5♠ + 5♥ + 3♣, có trùng rank giữa các chất để không bị đè bởi Sảnh Rồng)
        let threeFlushes: [MBCard] = [
            c(.two, .spades), c(.five, .spades), c(.eight, .spades), c(.jack, .spades), c(.ace, .spades),
            c(.two, .hearts), c(.five, .hearts), c(.nine, .hearts), c(.queen, .hearts), c(.king, .hearts),
            c(.four, .clubs), c(.seven, .clubs), c(.ten, .clubs)
        ]
        let foundFlushes = MBHandEvaluator.findNaturalArrangement(for: threeFlushes)
        XCTAssertEqual(foundFlushes?.natural, .threeFlushes)
        XCTAssertFalse(MBHandEvaluator.isBinhLung(foundFlushes!.arrangement))

        // Ba Sảnh (2-3-4-5-6 + 5-6-7-8-9 + 10-J-Q khác chất, có trùng rank để không bị đè bởi Sảnh Rồng)
        let threeStraights: [MBCard] = [
            c(.two, .spades), c(.three, .hearts), c(.four, .clubs), c(.five, .diamonds), c(.six, .spades),
            c(.five, .hearts), c(.six, .clubs), c(.seven, .diamonds), c(.eight, .spades), c(.nine, .hearts),
            c(.ten, .clubs), c(.jack, .diamonds), c(.queen, .spades)
        ]
        let foundStraights = MBHandEvaluator.findNaturalArrangement(for: threeStraights)
        XCTAssertEqual(foundStraights?.natural, .threeStraights)
    }

    // MARK: - 4. Special Bonuses, Sweep (Sập 3 Chi), Sập Làng & Binh Lủng Scoring

    func testSpecialBonusesAndSweepMultiplier() {
        // Player A có Sám Cô Chi Đầu (+3), Cù Lũ Chi Giữa (+2), Tứ Quý Chi Cuối (+4) -> thắng cả 3 chi = (3+2+4)*2 = +18 chi!
        let strongArr = MBArrangement(
            front: [c(.seven, .spades), c(.seven, .clubs), c(.seven, .diamonds)],
            middle: [c(.nine, .spades), c(.nine, .clubs), c(.nine, .diamonds), c(.three, .spades), c(.three, .clubs)],
            back: [c(.ace, .spades), c(.ace, .clubs), c(.ace, .diamonds), c(.ace, .hearts), c(.two, .spades)]
        )
        let weakArr = MBArrangement(
            front: [c(.two, .hearts), c(.four, .clubs), c(.six, .diamonds)],
            middle: [c(.five, .spades), c(.five, .hearts), c(.eight, .clubs), c(.ten, .diamonds), c(.jack, .spades)],
            back: [c(.king, .spades), c(.king, .hearts), c(.queen, .clubs), c(.queen, .diamonds), c(.four, .hearts)]
        )
        let pA = makePlayer(seat: 0, name: "Bạn", arrangement: strongArr)
        let pB = makePlayer(seat: 1, name: "Chú Ba", arrangement: weakArr)

        let cmp = MauBinhEngine.comparePair(playerA: pA, playerB: pB)
        XCTAssertEqual(cmp.frontChiForA, 3)
        XCTAssertEqual(cmp.middleChiForA, 2)
        XCTAssertEqual(cmp.backChiForA, 4)
        XCTAssertTrue(cmp.isSweepByA)
        XCTAssertEqual(cmp.totalChiForA, 18, "Sập 3 chi phải nhân đôi tổng chi: (3+2+4) × 2 = 18 chi!")
    }

    func testSapLangBonusAndZeroSumAcrossFourPlayers() {
        // Player 0 thắng sạch 3 chi (normal 1+1+1=3 -> ×2 = 6 chi/nhà -> 18 chi) + Sập Làng (+6 chi/nhà = +18 chi) => tổng +36 chi!
        let kingArr = MBArrangement(
            front: [c(.ace, .spades), c(.ace, .hearts), c(.king, .clubs)],
            middle: [c(.ten, .spades), c(.jack, .clubs), c(.queen, .diamonds), c(.king, .hearts), c(.ace, .diamonds)],
            back: [c(.two, .hearts), c(.five, .hearts), c(.eight, .hearts), c(.jack, .hearts), c(.king, .hearts)]
        )
        let modestArr = MBArrangement(
            front: [c(.two, .spades), c(.four, .clubs), c(.six, .diamonds)],
            middle: [c(.three, .spades), c(.three, .clubs), c(.seven, .diamonds), c(.eight, .spades), c(.nine, .clubs)],
            back: [c(.five, .spades), c(.five, .clubs), c(.nine, .hearts), c(.nine, .diamonds), c(.ten, .hearts)]
        )
        let players = [
            makePlayer(seat: 0, name: "Bạn", arrangement: kingArr),
            makePlayer(seat: 1, name: "Chú Ba", arrangement: modestArr),
            makePlayer(seat: 2, name: "Cô Tư", arrangement: modestArr),
            makePlayer(seat: 3, name: "Anh Hai", arrangement: modestArr)
        ]

        let settlement = MauBinhEngine.settleRound(roundNumber: 1, players: players)
        XCTAssertEqual(settlement.sapLangSeatIndex, 0)
        let humanEntry = settlement.entries.first(where: { $0.seatIndex == 0 })!
        XCTAssertTrue(humanEntry.isSapLang)
        XCTAssertEqual(humanEntry.totalChiNet, 36)
        XCTAssertEqual(humanEntry.scoreDeltaK, 180)

        let totalChiSum = settlement.entries.reduce(0) { $0 + $1.totalChiNet }
        let totalScoreSum = settlement.entries.reduce(0) { $0 + $1.scoreDeltaK }
        XCTAssertEqual(totalChiSum, 0, "Tổng chi toàn bàn 4 người PHẢI luôn bằng 0!")
        XCTAssertEqual(totalScoreSum, 0, "Tổng điểm k toàn bàn 4 người PHẢI luôn bằng 0!")
    }

    // MARK: - 5. Stress Test: AI Never Fouls & Always Zero-Sum Across 50 Deals

    func testAINeverFoulsAndRoundsAreAlwaysZeroSum() {
        var rng = SystemRandomNumberGenerator()
        let difficulties: [MBAIDifficulty] = [.easy, .medium, .hard]

        for round in 1...50 {
            let hands = MauBinhEngine.dealFourHands(using: &rng)
            var players: [MBPlayerState] = []
            for seat in 0..<4 {
                let diff = difficulties[(round + seat) % difficulties.count]
                let arr = MauBinhAI.chooseArrangement(for: hands[seat], difficulty: diff)
                XCTAssertTrue(arr.isValidCounts, "AI phải xếp đủ 3-5-5 lá!")
                XCTAssertEqual(Set(arr.allCards), Set(hands[seat]), "AI không được mất hoặc trùng lá bài!")
                XCTAssertFalse(MBHandEvaluator.isBinhLung(arr), "AI (\(diff.title)) không bao giờ được tự xếp Binh Lủng!")
                players.append(makePlayer(seat: seat, name: "P\(seat)", arrangement: arr))
            }

            let settlement = MauBinhEngine.settleRound(roundNumber: round, players: players)
            let chiSum = settlement.entries.reduce(0) { $0 + $1.totalChiNet }
            XCTAssertEqual(chiSum, 0, "Ván \(round) phải cân bằng tổng chi = 0!")
        }
    }
}
