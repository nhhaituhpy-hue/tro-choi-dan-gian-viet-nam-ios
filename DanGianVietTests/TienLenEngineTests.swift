import XCTest
@testable import DanGianViet

/// Bộ kiểm thử đơn vị toàn diện cho mọi luật Tiến Lên Miền Nam tùy chỉnh:
/// 1. 3♠ đi trước & bắt buộc có 3♠ ở Ván 1
/// 2. Chặt heo đen 10k, heo đỏ 20k
/// 3. 3 đôi thông chặt 1 heo; Tứ quý chặt 1 heo & tứ quý nhỏ hơn, KHÔNG chặt đôi heo và KHÔNG chặt ngược 3 đôi thông;
///    4 đôi thông ngồi không chặt đôi heo, chặt 1 heo phải theo lượt;
///    Luật CHỐNG ÉP PHE (bỏ chặt heo ít tiền chỉ được chặt heo sau lớn tiền hơn!)
/// 4. Úng heo đen 10k, úng heo đỏ 20k, úng hàng 20k, phạt cóng + Tới trắng
/// 5. Cấm sảnh 3 lá (tối thiểu 4 lá như 3-4-5-6), Sám cô vẫn đánh bình thường
final class TienLenEngineTests: XCTestCase {

    private func c(_ rank: Rank, _ suit: Suit) -> Card {
        Card(rank: rank, suit: suit)
    }

    private func makePlayer(hand: [Card] = [], passed: Bool = false, skippedHeoK: Int = 0) -> PlayerState {
        var p = PlayerState(seatIndex: 0, name: "Bạn", isHuman: true, hand: hand, scoreK: 500)
        p.hasPassedCurrentTrick = passed
        p.skippedHeoValueK = skippedHeoK
        return p
    }

    // MARK: - Rule 5: Cấm sảnh 3 lá, tối thiểu 4 lá (3-4-5-6); Sám cô vẫn hợp lệ

    func testThreeCardStraightIsForbiddenButFourCardStraightAndTripleAllowed() {
        let threeStraight = [c(.three, .spades), c(.four, .clubs), c(.five, .diamonds)]
        XCTAssertNil(CardCombo.detect(from: threeStraight), "Sảnh 3 lá PHẢI bị cấm!")

        let fourStraight = [c(.three, .spades), c(.four, .clubs), c(.five, .diamonds), c(.six, .hearts)]
        let detectedFour = CardCombo.detect(from: fourStraight)
        XCTAssertEqual(detectedFour?.kind, .straight(length: 4))

        let straightWithTwo = [c(.queen, .spades), c(.king, .clubs), c(.ace, .diamonds), c(.two, .hearts)]
        XCTAssertNil(CardCombo.detect(from: straightWithTwo), "Sảnh không được chứa Heo (2)!")

        let triple = [c(.seven, .spades), c(.seven, .clubs), c(.seven, .hearts)]
        XCTAssertEqual(CardCombo.detect(from: triple)?.kind, .triple, "Sám cô (bộ ba) vẫn hợp lệ!")
    }

    // MARK: - Rule 1: Ván 1 bắt buộc có 3♠

    func testRound1FirstTurnRequiresThreeOfSpades() {
        let p = makePlayer()
        let emptyTrick = TrickState()

        let without3S = CardCombo.detect(from: [c(.four, .spades), c(.four, .clubs)])!
        let v1 = TienLenRules.validatePlay(combo: without3S, over: emptyTrick, player: p, isFirstTurnOfRound1: true)
        XCTAssertFalse(v1.isValid)

        let with3S = CardCombo.detect(from: [c(.three, .spades), c(.four, .clubs), c(.five, .diamonds), c(.six, .hearts)])!
        let v2 = TienLenRules.validatePlay(combo: with3S, over: emptyTrick, player: p, isFirstTurnOfRound1: true)
        XCTAssertTrue(v2.isValid)
    }

    // MARK: - Rule 2 & 3: Chặt heo đen 10k / đỏ 20k, Tứ quý vs 3 đôi thông, 4 đôi thông ngồi không chặt đôi heo

    func testThreePairSequenceAndFourOfAKindChopRules() {
        let threePairs = CardCombo.detect(from: [
            c(.five, .spades), c(.five, .clubs),
            c(.six, .spades), c(.six, .clubs),
            c(.seven, .spades), c(.seven, .hearts)
        ])!
        let quadsNine = CardCombo.detect(from: [
            c(.nine, .spades), c(.nine, .clubs), c(.nine, .diamonds), c(.nine, .hearts)
        ])!
        let quadsJack = CardCombo.detect(from: [
            c(.jack, .spades), c(.jack, .clubs), c(.jack, .diamonds), c(.jack, .hearts)
        ])!

        // 3 đôi thông chặt Heo đen = 10k
        var trickBlack2 = TrickState()
        trickBlack2.lastCombo = CardCombo.detect(from: [c(.two, .spades)])
        let rBlack = TienLenRules.validatePlay(combo: threePairs, over: trickBlack2, player: makePlayer(), isFirstTurnOfRound1: false)
        XCTAssertEqual(rBlack, .valid(isChop: true, chopAmountK: 10, isOutOfTurnFourPair: false))

        // Tứ quý chặt Heo đỏ = 20k
        var trickRed2 = TrickState()
        trickRed2.lastCombo = CardCombo.detect(from: [c(.two, .hearts)])
        let rRed = TienLenRules.validatePlay(combo: quadsNine, over: trickRed2, player: makePlayer(), isFirstTurnOfRound1: false)
        XCTAssertEqual(rRed, .valid(isChop: true, chopAmountK: 20, isOutOfTurnFourPair: false))

        // Tứ quý KHÔNG chặt ngược 3 đôi thông!
        var trick3Pairs = TrickState()
        trick3Pairs.lastCombo = threePairs
        let rQuadVs3P = TienLenRules.validatePlay(combo: quadsNine, over: trick3Pairs, player: makePlayer(), isFirstTurnOfRound1: false)
        XCTAssertFalse(rQuadVs3P.isValid, "Tứ quý KHÔNG được chặt ngược 3 đôi thông!")

        // Tứ quý lớn chặt Tứ quý nhỏ!
        var trickQuad9 = TrickState()
        trickQuad9.lastCombo = quadsNine
        let rQuadVsQuad = TienLenRules.validatePlay(combo: quadsJack, over: trickQuad9, player: makePlayer(), isFirstTurnOfRound1: false)
        XCTAssertTrue(rQuadVsQuad.isValid)

        // Tứ quý KHÔNG chặt Đôi heo!
        var trickPair2 = TrickState()
        trickPair2.lastCombo = CardCombo.detect(from: [c(.two, .spades), c(.two, .hearts)])
        let rQuadVsPair2 = TienLenRules.validatePlay(combo: quadsJack, over: trickPair2, player: makePlayer(), isFirstTurnOfRound1: false)
        XCTAssertFalse(rQuadVsPair2.isValid, "Tứ quý không chặt được Đôi heo!")
    }

    func testFourPairSequenceOutOfTurnForPairOfHeoButInTurnForSingleHeo() {
        let fourPairs = CardCombo.detect(from: [
            c(.four, .spades), c(.four, .clubs),
            c(.five, .spades), c(.five, .clubs),
            c(.six, .spades), c(.six, .clubs),
            c(.seven, .spades), c(.seven, .hearts)
        ])!

        // Đôi heo (1 đen 10k + 1 đỏ 20k = 30k): NGỒI KHÔNG (passed=true) VẪN CHẶT ĐƯỢC!
        var trickPair2 = TrickState()
        trickPair2.lastCombo = CardCombo.detect(from: [c(.two, .spades), c(.two, .hearts)])
        let passedPlayer = makePlayer(passed: true)
        let rPairOutOfTurn = TienLenRules.validatePlay(combo: fourPairs, over: trickPair2, player: passedPlayer, isFirstTurnOfRound1: false)
        XCTAssertEqual(rPairOutOfTurn, .valid(isChop: true, chopAmountK: 30, isOutOfTurnFourPair: true))

        // 1 Heo lẻ: NGỒI KHÔNG (passed=true) KHÔNG ĐƯỢC CHẶT — phải theo lượt!
        var trickSingle2 = TrickState()
        trickSingle2.lastCombo = CardCombo.detect(from: [c(.two, .hearts)])
        let rSingleOutOfTurn = TienLenRules.validatePlay(combo: fourPairs, over: trickSingle2, player: passedPlayer, isFirstTurnOfRound1: false)
        XCTAssertFalse(rSingleOutOfTurn.isValid, "4 đôi thông chặt 1 heo PHẢI theo lượt!")

        let activePlayer = makePlayer(passed: false)
        let rSingleInTurn = TienLenRules.validatePlay(combo: fourPairs, over: trickSingle2, player: activePlayer, isFirstTurnOfRound1: false)
        XCTAssertEqual(rSingleInTurn, .valid(isChop: true, chopAmountK: 20, isOutOfTurnFourPair: false))
    }

    // MARK: - Rule 3: Chống ép phe (Bỏ chặt heo ít tiền -> chỉ được chặt heo sau nhiều tiền hơn)

    func testAntiEpPheBlocksEqualOrLowerValueHeoButAllowsHigherValueHeo() {
        let quads = CardCombo.detect(from: [
            c(.eight, .spades), c(.eight, .clubs), c(.eight, .diamonds), c(.eight, .hearts)
        ])!

        // Đã bỏ chặt heo đen 10k trong vòng này
        let playerSkippedBlack2 = makePlayer(passed: false, skippedHeoK: 10)

        // Gặp heo đen 2♣ (10k) -> BỊ CẤM CHẶT!
        var trick2Clubs = TrickState()
        trick2Clubs.lastCombo = CardCombo.detect(from: [c(.two, .clubs)])
        let rSameVal = TienLenRules.validatePlay(combo: quads, over: trick2Clubs, player: playerSkippedBlack2, isFirstTurnOfRound1: false)
        XCTAssertFalse(rSameVal.isValid, "Bỏ chặt heo đen 10k thì KHÔNG được chặt heo đen 10k khác!")

        // Gặp heo đỏ 2♦ (20k > 10k) -> ĐƯỢC PHÉP CHẶT!
        var trick2Diamonds = TrickState()
        trick2Diamonds.lastCombo = CardCombo.detect(from: [c(.two, .diamonds)])
        let rHigherVal = TienLenRules.validatePlay(combo: quads, over: trick2Diamonds, player: playerSkippedBlack2, isFirstTurnOfRound1: false)
        XCTAssertEqual(rHigherVal, .valid(isChop: true, chopAmountK: 20, isOutOfTurnFourPair: false))

        // Nếu đã bỏ chặt heo đỏ 20k -> không được chặt 2♥ (20k) nữa!
        let playerSkippedRed2 = makePlayer(passed: false, skippedHeoK: 20)
        var trick2Hearts = TrickState()
        trick2Hearts.lastCombo = CardCombo.detect(from: [c(.two, .hearts)])
        let rRedAfterRed = TienLenRules.validatePlay(combo: quads, over: trick2Hearts, player: playerSkippedRed2, isFirstTurnOfRound1: false)
        XCTAssertFalse(rRedAfterRed.isValid)
    }

    // MARK: - Rule 4: Úng Heo đen 10k, Úng Heo đỏ 20k, Úng Hàng 20k & Tới Trắng

    func testUngPenaltyAndInstantWinDetection() {
        let loserHand = [
            c(.two, .spades), // Heo đen 10k
            c(.two, .hearts), // Heo đỏ 20k
            c(.ten, .spades), c(.ten, .clubs), c(.ten, .diamonds), c(.ten, .hearts) // Tứ quý 20k
        ]
        let ung = TienLenRules.calculateUngPenalty(hand: loserHand)
        XCTAssertEqual(ung.totalPenaltyK, 50) // 10 + 20 + 20

        // Tới trắng: Tứ quý Heo
        let fourTwosHand: [Card] = [
            c(.two, .spades), c(.two, .clubs), c(.two, .diamonds), c(.two, .hearts),
            c(.three, .spades), c(.four, .spades), c(.five, .spades), c(.seven, .clubs),
            c(.eight, .diamonds), c(.nine, .hearts), c(.ten, .clubs), c(.jack, .spades), c(.king, .hearts)
        ]
        XCTAssertEqual(TienLenRules.detectInstantWin(hand: fourTwosHand), .fourTwos)

        // Tới trắng: Sảnh rồng 3 -> A
        let dragonHand: [Card] = [
            c(.three, .spades), c(.four, .clubs), c(.five, .diamonds), c(.six, .hearts),
            c(.seven, .spades), c(.eight, .clubs), c(.nine, .diamonds), c(.ten, .hearts),
            c(.jack, .spades), c(.queen, .clubs), c(.king, .diamonds), c(.ace, .hearts),
            c(.three, .hearts)
        ]
        XCTAssertEqual(TienLenRules.detectInstantWin(hand: dragonHand), .dragonStraight)
    }

    func testAINeverGeneratesThreeCardStraight() {
        let hand = [
            c(.three, .spades), c(.four, .clubs), c(.five, .diamonds),
            c(.eight, .spades), c(.ten, .hearts), c(.king, .clubs)
        ]
        let combos = TienLenAI.generateCandidateCombos(in: hand)
        for combo in combos {
            if case .straight(let len) = combo.kind {
                XCTAssertGreaterThanOrEqual(len, 4, "AI tuyệt đối không bao giờ sinh sảnh 3 lá!")
            }
        }
    }
}
