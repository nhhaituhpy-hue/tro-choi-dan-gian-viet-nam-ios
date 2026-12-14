import Combine
import SwiftUI

/// Điều phối toàn bộ bàn Tiến Lên Miền Nam 4 người:
/// - Chia bài, mở màn 3♠ (Ván 1) / Nhất ván trước đi trước (Ván 2+), kiểm tra Tới trắng.
/// - Theo dõi vòng đánh, Chặt Heo / Chặt Chồng, Ngồi không 4 Đôi Thông chặt Đôi Heo, Luật Chống Ép Phe & Hưởng Sái.
/// - Tổng kết Nhất – Nhì – Ba – Bét + Chặt + Úng Heo/Hàng + Cóng, âm thanh & AI 3 cấp độ.
@MainActor
final class TienLenViewModel: ObservableObject {
    enum SortMode {
        case byRank
        case byGroup
    }

    enum TablePhase: Equatable {
        case readyToStart
        case shuffling
        case dealing
        case playing
        case roundOver
    }

    struct FlyingDealCard: Identifiable, Equatable {
        let id = UUID()
        let targetSeat: Int
    }

    @Published private(set) var tablePhase: TablePhase = .readyToStart
    @Published private(set) var shuffleStep: Int = 0
    @Published private(set) var deckRemainingCount: Int = 52
    @Published private(set) var activeDealFlight: FlyingDealCard? = nil
    @Published private(set) var lastPlayAnimationToken = UUID()
    @Published private(set) var lastPlayFromSeat: Int = 0

    @Published private(set) var players: [PlayerState] = []
    @Published private(set) var trick = TrickState()
    @Published private(set) var currentTurnSeat: Int = 0
    @Published private(set) var roundNumber: Int = 0
    @Published private(set) var isFirstTurnOfRound1: Bool = true
    @Published private(set) var selectedCardIds: Set<Int> = []
    @Published private(set) var sortMode: SortMode = .byRank

    /// Cờ tạm dừng chờ người chơi chọn có dùng 4 Đôi Thông ngồi không chặt Đôi Heo trên bàn hay không!
    @Published private(set) var pendingHumanFourPairCombo: CardCombo? = nil

    /// Thông báo nổi ngắn gọn (chặt heo, hưởng sái, lỗi chọn bài không hợp lệ, chống ép phe).
    @Published private(set) var bannerMessage: String? = nil
    @Published private(set) var isDramaticBanner: Bool = false

    /// Bảng tổng kết cuối ván (hiển thị sắc phong Nhất–Nhì–Ba–Bét & chi tiết điểm vui).
    @Published private(set) var roundSettlement: RoundSettlement? = nil
    @Published private(set) var showSettlementOverlay: Bool = false

    /// Ghi nhận các pha chặt heo / chặt chồng đã chốt trong ván hiện tại.
    @Published private(set) var chopEvents: [ChopRecord] = []

    /// Hoạt ảnh lá bài vừa đánh trên từng ghế (để hiện nhãn nhỏ "Bỏ lượt" / "+20k").
    @Published private(set) var seatActionBadge: [Int: String] = [:]

    let difficulty: TLAIDifficulty
    private let settings: TLSettingsStore
    private var lastRoundWinnerSeat: Int = 0
    private var nextFinishRank: Int = 1
    private var aiTask: Task<Void, Never>?
    private var dealTask: Task<Void, Never>?
    private var trickResetTask: Task<Void, Never>?
    private var bannerTask: Task<Void, Never>?

    init(difficulty: TLAIDifficulty, settings: TLSettingsStore) {
        self.difficulty = difficulty
        self.settings = settings
        self.players = [
            PlayerState(seatIndex: 0, name: settings.resolvedPlayerName, isHuman: true, hand: [], scoreK: 500),
            PlayerState(seatIndex: 1, name: "Chú Ba", isHuman: false, hand: [], scoreK: 500),
            PlayerState(seatIndex: 2, name: "Cô Tư", isHuman: false, hand: [], scoreK: 500),
            PlayerState(seatIndex: 3, name: "Anh Hai", isHuman: false, hand: [], scoreK: 500)
        ]
        // Mới vào bàn hiển thị xấp bài & nút "Bắt Đầu Ván" cho chuyên nghiệp
        tablePhase = .readyToStart
        deckRemainingCount = 52
    }

    deinit {
        aiTask?.cancel()
        dealTask?.cancel()
        trickResetTask?.cancel()
        bannerTask?.cancel()
    }

    // MARK: - Computed UI Properties

    var humanPlayer: PlayerState {
        players[0]
    }

    var isHumanTurn: Bool {
        tablePhase == .playing && roundSettlement == nil && pendingHumanFourPairCombo == nil && currentTurnSeat == 0 && !players[0].isFinished
    }

    var canHumanPass: Bool {
        isHumanTurn && !trick.isEmpty
    }

    var selectedCards: [Card] {
        players[0].hand.filter { selectedCardIds.contains($0.id) }.sorted()
    }

    var selectedComboPreview: CardCombo? {
        CardCombo.detect(from: selectedCards)
    }

    var selectedPlayValidation: MoveValidation? {
        guard isHumanTurn, !selectedCards.isEmpty else { return nil }
        guard let combo = CardCombo.detect(from: selectedCards) else {
            if selectedCards.count == 3 {
                return .invalid(reason: "Cấm sảnh 3 lá! Sảnh phải từ 4 lá trở lên (VD: 3-4-5-6).")
            }
            return .invalid(reason: "Bộ bài đang chọn chưa hợp lệ.")
        }
        return TienLenRules.validatePlay(
            combo: combo,
            over: trick,
            player: players[0],
            isFirstTurnOfRound1: isFirstTurnOfRound1
        )
    }

    var canHumanPlaySelected: Bool {
        selectedPlayValidation?.isValid == true
    }

    /// Cho phép người chơi bấm "Kết thúc nhanh" khi đã đánh hết bài (Về Nhất / Nhì) để mô phỏng tức thì 3 máy còn lại!
    var canFastForwardRound: Bool {
        tablePhase == .playing && roundSettlement == nil && players[0].isFinished
    }

    var statusHeaderText: String {
        switch tablePhase {
        case .readyToStart:
            return "Sẵn sàng Ván \(roundNumber + 1) • Nhấn Bắt Đầu Ván để xáo & chia bài!"
        case .shuffling:
            return "Đang xáo bộ bài 52 lá..."
        case .dealing:
            return "Đang chia bài cho 4 nhà..."
        case .roundOver:
            if let settlement = roundSettlement {
                let winnerName = players[settlement.winnerSeatIndex].name
                if let reason = settlement.instantWinReason {
                    return "\(winnerName): \(reason.title)"
                }
                return "Hết Ván \(roundNumber) • \(winnerName) về Nhất!"
            }
            return "Kết thúc Ván \(roundNumber)"
        case .playing:
            if pendingHumanFourPairCombo != nil {
                return "Cơ hội vàng! Dùng 4 Đôi Thông ngồi không chặt Đôi Heo!"
            }
            if currentTurnSeat == 0 {
                if isFirstTurnOfRound1 {
                    return "TỚI LƯỢT BẠN • Mở Ván 1 bắt buộc có 3♠"
                }
                if trick.isEmpty {
                    return "TỚI LƯỢT BẠN • Mở vòng mới tự do!"
                }
                return "TỚI LƯỢT BẠN • Chặn \(trick.lastCombo?.kind.displayName ?? "bài") hoặc Bỏ lượt"
            }
            return "Đang đến lượt \(players[currentTurnSeat].name)..."
        }
    }

    // MARK: - Round Lifecycle (Bắt đầu -> Xáo bài -> Chia từng lá -> Đánh bài)

    func startNewRound() {
        aiTask?.cancel()
        dealTask?.cancel()
        trickResetTask?.cancel()
        bannerTask?.cancel()

        roundNumber += 1
        nextFinishRank = 1
        trick = TrickState()
        chopEvents = []
        selectedCardIds = []
        pendingHumanFourPairCombo = nil
        roundSettlement = nil
        showSettlementOverlay = false
        seatActionBadge = [:]
        activeDealFlight = nil

        players[0].name = settings.resolvedPlayerName
        for i in 0..<4 {
            players[i].hand = []
            players[i].hasPassedCurrentTrick = false
            players[i].finishRank = nil
            players[i].cardsPlayedCount = 0
            players[i].skippedHeoValueK = 0
        }

        let dealtHands = TienLenRules.dealHands()
        deckRemainingCount = 52
        shuffleStep = 0
        withAnimation(.easeInOut(duration: 0.2)) {
            tablePhase = .shuffling
        }

        // Chuỗi hoạt ảnh: Xáo bài (3 nhịp riffle ~1.05s) -> Chia từng lá bay về 4 nhà (~1.75s) -> Bắt đầu ván!
        dealTask = Task { [weak self] in
            guard let self else { return }

            // 1. Hiệu ứng xáo bài 3 nhịp
            for step in 1...6 {
                if Task.isCancelled { return }
                if step == 1 || step == 4 {
                    TLSoundManager.shared.play(.cardDeal, volume: 0.72)
                }
                withAnimation(.spring(response: 0.20, dampingFraction: 0.76)) {
                    self.shuffleStep = step
                }
                TLHapticManager.shared.cardSelect()
                try? await Task.sleep(nanoseconds: 165_000_000)
            }

            if Task.isCancelled { return }
            withAnimation(.easeInOut(duration: 0.16)) {
                self.shuffleStep = 0
                self.tablePhase = .dealing
            }

            // 2. Chia lần lượt 13 vòng cho 4 nhà (lá bài bay từ giữa bàn về đúng 4 ghế)
            for cardIdx in 0..<13 {
                for seat in 0..<4 {
                    if Task.isCancelled { return }
                    let dealtCard = dealtHands[seat][cardIdx]

                    // Hiệu ứng lá bài bay về ghế `seat`
                    self.activeDealFlight = FlyingDealCard(targetSeat: seat)
                    if seat == 0 || (cardIdx % 2 == 0 && seat == 2) {
                        TLSoundManager.shared.play(.cardSelect, volume: 0.42)
                    }

                    try? await Task.sleep(nanoseconds: 32_000_000)
                    if Task.isCancelled { return }

                    withAnimation(.spring(response: 0.24, dampingFraction: 0.82)) {
                        self.players[seat].hand.append(dealtCard)
                        self.deckRemainingCount = max(0, self.deckRemainingCount - 1)
                    }
                }
            }

            if Task.isCancelled { return }
            self.activeDealFlight = nil

            // Xếp gọn bài trên tay cả 4 nhà sau khi chia xong
            withAnimation(.spring(response: 0.38, dampingFraction: 0.80)) {
                for seat in 0..<4 {
                    self.players[seat].hand.sort()
                }
                self.applySortToHumanHand()
                self.tablePhase = .playing
            }

            try? await Task.sleep(nanoseconds: 260_000_000)
            if Task.isCancelled { return }

            // Xác định người đi trước: Ván 1 = giữ 3♠ (bắt buộc kẹp 3♠); Ván 2+ = người Nhất ván trước!
            let starter: Int
            if self.roundNumber == 1 {
                starter = TienLenRules.seatHoldingThreeOfSpades(in: dealtHands)
                self.isFirstTurnOfRound1 = true
            } else {
                starter = self.lastRoundWinnerSeat
                self.isFirstTurnOfRound1 = false
            }

            // Kiểm tra Tới Trắng ngay sau khi chia xong
            for offset in 0..<4 {
                let seat = (starter + offset) % 4
                if let reason = TienLenRules.detectInstantWin(hand: self.players[seat].hand) {
                    self.finishRoundWithInstantWin(winnerSeat: seat, reason: reason)
                    return
                }
            }

            self.currentTurnSeat = starter
            if self.roundNumber == 1 {
                self.showBanner("\(self.players[starter].name) cầm 3♠ đi trước Ván 1!", dramatic: false, duration: 2.4)
            } else {
                self.showBanner("\(self.players[starter].name) về Nhất ván trước, mở vòng tự do!", dramatic: false, duration: 2.3)
            }

            if self.players[starter].isHuman {
                TLHapticManager.shared.tap()
                TLSoundManager.shared.play(.uiTap, volume: 0.72)
            } else {
                self.scheduleAITurn(for: starter)
            }
        }
    }

    func restartEntireMatch() {
        aiTask?.cancel()
        dealTask?.cancel()
        trickResetTask?.cancel()
        bannerTask?.cancel()

        roundNumber = 0
        lastRoundWinnerSeat = 0
        trick = TrickState()
        chopEvents = []
        selectedCardIds = []
        pendingHumanFourPairCombo = nil
        roundSettlement = nil
        showSettlementOverlay = false
        seatActionBadge = [:]
        activeDealFlight = nil
        deckRemainingCount = 52
        for i in 0..<4 {
            players[i].hand = []
            players[i].scoreK = 500
            players[i].hasPassedCurrentTrick = false
            players[i].finishRank = nil
            players[i].cardsPlayedCount = 0
            players[i].skippedHeoValueK = 0
        }
        withAnimation(.easeInOut(duration: 0.25)) {
            tablePhase = .readyToStart
        }
    }

    func refreshPlayerName() {
        players[0].name = settings.resolvedPlayerName
    }

    // MARK: - Human Interactions

    func toggleCardSelection(_ card: Card) {
        guard tablePhase == .playing, roundSettlement == nil else { return }
        if selectedCardIds.contains(card.id) {
            selectedCardIds.remove(card.id)
        } else {
            selectedCardIds.insert(card.id)
        }
        TLSoundManager.shared.play(.cardSelect, volume: 0.65)
        TLHapticManager.shared.cardSelect()
    }

    func clearSelection() {
        guard !selectedCardIds.isEmpty else { return }
        selectedCardIds.removeAll()
        TLSoundManager.shared.play(.uiTap, volume: 0.5)
    }

    func toggleSortMode() {
        sortMode = (sortMode == .byRank) ? .byGroup : .byRank
        applySortToHumanHand()
        TLSoundManager.shared.play(.uiTap, volume: 0.6)
        TLHapticManager.shared.tap()
    }

    func requestHint() {
        guard isHumanTurn else { return }
        let minOpp = minOpponentRemainingCards(excluding: 0)
        if let suggestion = TienLenAI.suggestMoveForHuman(
            player: players[0],
            trick: trick,
            isFirstTurnOfRound1: isFirstTurnOfRound1,
            minOpponentCards: minOpp
        ) {
            selectedCardIds = Set(suggestion.cards.map(\.id))
            TLSoundManager.shared.play(.cardSelect, volume: 0.72)
            TLHapticManager.shared.cardSelect()
        } else {
            selectedCardIds.removeAll()
            TLHapticManager.shared.invalidMove()
            showBanner("Không có bộ bài nào chặn được — hãy bấm Bỏ lượt!", dramatic: false, duration: 2.0)
        }
    }

    func humanPlaySelected() {
        guard isHumanTurn else { return }
        let cards = selectedCards
        guard !cards.isEmpty else { return }

        guard let combo = CardCombo.detect(from: cards) else {
            TLHapticManager.shared.invalidMove()
            let msg = (cards.count == 3)
                ? "Không được đánh sảnh 3 lá! Sảnh tối thiểu phải từ 4 lá (VD: 3-4-5-6)."
                : "Các lá đang chọn không tạo thành bộ hợp lệ!"
            showBanner(msg, dramatic: false, duration: 2.4)
            return
        }

        let validation = TienLenRules.validatePlay(
            combo: combo,
            over: trick,
            player: players[0],
            isFirstTurnOfRound1: isFirstTurnOfRound1
        )

        switch validation {
        case .invalid(let reason):
            TLHapticManager.shared.invalidMove()
            showBanner(reason, dramatic: false, duration: 2.6)
        case .valid(let isChop, let chopAmountK, let isOutOfTurn):
            selectedCardIds.removeAll()
            executePlay(seat: 0, combo: combo, isChop: isChop, chopAmountK: chopAmountK, isOutOfTurn: isOutOfTurn)
        }
    }

    func humanPass() {
        guard canHumanPass else { return }
        selectedCardIds.removeAll()
        executePass(seat: 0)
    }

    /// Người chơi xác nhận dùng 4 Đôi Thông ngồi không chặt Đôi Heo!
    func humanAcceptFourPairInterrupt() {
        guard let combo = pendingHumanFourPairCombo else { return }
        pendingHumanFourPairCombo = nil
        selectedCardIds.removeAll()
        let val = TienLenRules.validatePlay(
            combo: combo,
            over: trick,
            player: players[0],
            isFirstTurnOfRound1: false
        )
        if case .valid(let isChop, let chopAmountK, let isOutOfTurn) = val {
            executePlay(seat: 0, combo: combo, isChop: isChop, chopAmountK: chopAmountK, isOutOfTurn: isOutOfTurn)
        } else {
            continueTurnAfterInterruptCheck(from: trick.lastPlayerIndex ?? 0)
        }
    }

    /// Người chơi từ chối chặt Đôi Heo (ghi nhận chống ép phe nếu bỏ qua!).
    func humanDeclineFourPairInterrupt() {
        guard pendingHumanFourPairCombo != nil else { return }
        pendingHumanFourPairCombo = nil
        if let target = trick.lastCombo, target.isPairOfHeo {
            players[0].skippedHeoValueK = max(players[0].skippedHeoValueK, target.heoTotalValueK)
        }
        TLSoundManager.shared.play(.cardPass, volume: 0.7)
        continueTurnAfterInterruptCheck(from: trick.lastPlayerIndex ?? 0)
    }

    // MARK: - Core Turn Execution

    private func executePlay(
        seat: Int,
        combo: CardCombo,
        isChop: Bool,
        chopAmountK: Int,
        isOutOfTurn: Bool
    ) {
        let previousPlayer = trick.lastPlayerIndex
        let previousCombo = trick.lastCombo

        // Xóa bài khỏi tay & cập nhật bộ đếm
        let playedIds = Set(combo.cards.map(\.id))
        players[seat].hand.removeAll { playedIds.contains($0.id) }
        players[seat].cardsPlayedCount += combo.cards.count
        if isOutOfTurn {
            // 4 Đôi Thông nhảy vào chặt ngồi không -> tái nhập vòng hiện tại!
            players[seat].hasPassedCurrentTrick = false
        }
        isFirstTurnOfRound1 = false

        // Cập nhật trạng thái chặt / chặt chồng trên vòng hiện tại
        if isChop, let victim = previousPlayer {
            let isChong = (trick.activeChopChopperIndex == victim && trick.activeChopChainAmountK > 0)
            trick.activeChopVictimIndex = victim
            trick.activeChopChopperIndex = seat
            trick.activeChopChainAmountK = chopAmountK

            let chopperName = players[seat].name
            let victimName = players[victim].name
            let headline: String
            if isChong {
                headline = "CHẶT CHỒNG! \(chopperName) đè \(victimName) +\(chopAmountK)k!"
                TLSoundManager.shared.playVoice(.chatChong, delay: 0.14)
            } else if previousCombo?.isPairOfHeo == true {
                headline = "4 ĐÔI THÔNG CHẶT ĐÔI HEO! \(chopperName) +\(chopAmountK)k!"
                TLSoundManager.shared.playVoice(.chatDoiHeo, delay: 0.14)
            } else {
                let heoLabel = (previousCombo?.highestCard.isRedTwo == true) ? "HEO ĐỎ" : "HEO ĐEN"
                headline = "CHẶT \(heoLabel)! \(chopperName) ăn \(victimName) +\(chopAmountK)k!"
                TLSoundManager.shared.playVoice(.chatHeo, delay: 0.14)
            }
            TLSoundManager.shared.play(.cardChop, volume: 0.96)
            TLHapticManager.shared.chopHeo()
            seatActionBadge[seat] = "CHẶT +\(chopAmountK)k!"
            seatActionBadge[victim] = "Bị chặt -\(chopAmountK)k"
            showBanner(headline, dramatic: true, duration: 2.8)
        } else {
            TLSoundManager.shared.play(.cardPlay, volume: 0.86)
            TLHapticManager.shared.cardPlay()
            seatActionBadge[seat] = combo.kind.displayName
        }

        // Ghi nhận bài vừa đánh lên chiếu cói kèm nguồn bay từ đúng ghế người đánh!
        lastPlayFromSeat = seat
        lastPlayAnimationToken = UUID()
        trick.lastCombo = combo
        trick.lastPlayerIndex = seat
        trick.playedHistory.append((playerIndex: seat, combo: combo))
        if trick.playedHistory.count > 4 {
            trick.playedHistory.removeFirst(trick.playedHistory.count - 4)
        }

        // Kiểm tra hết bài (về Nhất / Nhì / Ba)
        if players[seat].hand.isEmpty {
            players[seat].finishRank = nextFinishRank
            let rankTitle = (nextFinishRank == 1) ? "VỀ NHẤT!" : (nextFinishRank == 2 ? "VỀ NHÌ!" : "VỀ BA!")
            seatActionBadge[seat] = rankTitle
            nextFinishRank += 1

            let unfinished = players.filter { !$0.isFinished }
            if unfinished.count <= 1 {
                if let last = unfinished.first {
                    players[last.seatIndex].finishRank = 4
                }
                commitPendingChopChainIfAny()
                concludeNormalRound()
                return
            } else if players[seat].finishRank == 1 {
                showBanner("\(players[seat].name) đã về NHẤT! Tiếp tục tranh Nhì – Ba – Bét!", dramatic: true, duration: 2.3)
            }
        }

        // Sau khi đánh Đôi Heo hoặc 4 Đôi Thông: kiểm tra xem có ai đang NGỒI KHÔNG cầm 4 Đôi Thông chặt được không!
        if combo.isPairOfHeo || combo.kind == .fourPairSequence {
            if triggerOutOfTurnFourPairInterruptIfAvailable(afterSeat: seat, targetCombo: combo) {
                return
            }
        }

        continueTurnAfterInterruptCheck(from: seat)
    }

    private func executePass(seat: Int) {
        // Luật CHỐNG ÉP PHE: Nếu đang có Heo/Đôi Heo trên bàn mà người chơi có hàng chặt được nhưng lại Bỏ lượt
        // -> Ghi nhớ giá trị con heo đã bỏ chặt (10k / 20k...) để chặn chặt heo <= mức đó trong vòng này!
        if let target = trick.lastCombo,
           (target.isSingleHeo || target.isPairOfHeo),
           TienLenRules.hasAnyValidHeoChop(for: target, in: players[seat].hand, playerHasPassed: players[seat].hasPassedCurrentTrick) {
            players[seat].skippedHeoValueK = max(players[seat].skippedHeoValueK, target.heoTotalValueK)
        }

        players[seat].hasPassedCurrentTrick = true
        seatActionBadge[seat] = "Bỏ lượt"
        TLSoundManager.shared.play(.cardPass, volume: 0.72)

        advanceAfterPassOrPlay(from: seat)
    }

    private func continueTurnAfterInterruptCheck(from seat: Int) {
        advanceAfterPassOrPlay(from: seat)
    }

    private func advanceAfterPassOrPlay(from seat: Int) {
        guard roundSettlement == nil else { return }

        // Tìm người chưa về & chưa bỏ lượt kế tiếp (khác với người đánh cuối nếu họ đang thắng vòng)
        let activeCandidates = (1...4).map { (seat + $0) % 4 }.filter { idx in
            !players[idx].isFinished && !players[idx].hasPassedCurrentTrick
        }

        // Trường hợp vòng đánh đã kết thúc:
        // (a) Không còn ai chưa bỏ lượt (VD người đánh cuối vừa hết bài -> Hưởng sái!), hoặc
        // (b) Chỉ còn duy nhất chính người vừa đánh lá cao nhất trên chiếu (`trick.lastPlayerIndex`)!
        let trickOwner = trick.lastPlayerIndex
        let trickWonByOwner = activeCandidates.count == 1 && activeCandidates[0] == trickOwner
        let trickNoChallengers = activeCandidates.isEmpty

        if trickWonByOwner || trickNoChallengers {
            commitPendingChopChainIfAny()

            // Xác định người mở vòng mới (hoặc Hưởng sái nếu chủ vòng đã hết bài!)
            let newLeader: Int
            let isHuongSai: Bool
            if let owner = trickOwner, !players[owner].isFinished {
                newLeader = owner
                isHuongSai = false
            } else {
                let anchor = trickOwner ?? seat
                newLeader = (1...4).map { (anchor + $0) % 4 }.first(where: { !players[$0].isFinished }) ?? 0
                isHuongSai = true
            }

            // Dừng nhịp êm ái 0.7s để người chơi kịp nhìn rõ lá thắng vòng trước khi dọn chiếu mở vòng mới
            trickResetTask?.cancel()
            trickResetTask = Task { [weak self] in
                try? await Task.sleep(nanoseconds: 700_000_000)
                guard let self, !Task.isCancelled, self.roundSettlement == nil else { return }

                if isHuongSai {
                    self.showBanner("\(self.players[newLeader].name) hưởng sái, mở vòng mới!", dramatic: false, duration: 2.2)
                }

                withAnimation(.easeInOut(duration: 0.28)) {
                    self.trick = TrickState()
                    for i in 0..<4 {
                        self.players[i].hasPassedCurrentTrick = false
                        self.players[i].skippedHeoValueK = 0
                        if !self.players[i].isFinished {
                            self.seatActionBadge[i] = nil
                        }
                    }
                    self.currentTurnSeat = newLeader
                }

                if self.players[newLeader].isHuman {
                    TLHapticManager.shared.tap()
                    TLSoundManager.shared.play(.uiTap, volume: 0.72)
                } else {
                    self.scheduleAITurn(for: newLeader)
                }
            }
            return
        }

        // Chuyển lượt cho người tiếp theo chưa bỏ vòng
        let nextSeat = activeCandidates.first(where: { $0 != seat }) ?? activeCandidates[0]
        currentTurnSeat = nextSeat
        if players[nextSeat].isHuman {
            TLHapticManager.shared.tap()
            TLSoundManager.shared.play(.uiTap, volume: 0.68)
        } else {
            scheduleAITurn(for: nextSeat)
        }
    }

    /// Kiểm tra & kích hoạt quyền **4 Đôi Thông ngồi không chặt Đôi Heo** (hoặc chặt 4 Đôi Thông nhỏ hơn).
    private func triggerOutOfTurnFourPairInterruptIfAvailable(afterSeat seat: Int, targetCombo: CardCombo) -> Bool {
        for offset in 1...3 {
            let candidateSeat = (seat + offset) % 4
            let p = players[candidateSeat]
            guard !p.isFinished, p.hasPassedCurrentTrick else { continue }

            let fourPairs = TienLenRules.findFourPairSequences(in: p.hand)
            guard let best = fourPairs.first(where: { combo in
                TienLenRules.validatePlay(
                    combo: combo,
                    over: trick,
                    player: p,
                    isFirstTurnOfRound1: false
                ).isValid
            }) else { continue }

            if p.isHuman {
                pendingHumanFourPairCombo = best
                showBanner("Bạn có 4 Đôi Thông! Ngồi không vẫn chặt được \(targetCombo.kind.displayName)!", dramatic: true, duration: 4.5)
                return true
            } else {
                // Máy nhảy vào chặt Đôi Heo ngay lập tức!
                aiTask?.cancel()
                aiTask = Task { [weak self] in
                    try? await Task.sleep(nanoseconds: 680_000_000)
                    guard let self, !Task.isCancelled, self.roundSettlement == nil else { return }
                    let val = TienLenRules.validatePlay(
                        combo: best,
                        over: self.trick,
                        player: self.players[candidateSeat],
                        isFirstTurnOfRound1: false
                    )
                    if case .valid(let isChop, let chopAmountK, let isOutOfTurn) = val {
                        self.executePlay(
                            seat: candidateSeat,
                            combo: best,
                            isChop: isChop,
                            chopAmountK: chopAmountK,
                            isOutOfTurn: isOutOfTurn
                        )
                    } else {
                        self.continueTurnAfterInterruptCheck(from: seat)
                    }
                }
                return true
            }
        }
        return false
    }

    /// Chốt khoản tiền chặt heo / chặt chồng cuối cùng khi vòng chặt kết thúc.
    private func commitPendingChopChainIfAny() {
        guard trick.activeChopChainAmountK > 0,
              let chopper = trick.activeChopChopperIndex,
              let victim = trick.activeChopVictimIndex else { return }

        let amount = trick.activeChopChainAmountK
        let desc = "\(players[chopper].name) chặt \(players[victim].name) (+\(amount)k)"
        chopEvents.append(ChopRecord(chopperIndex: chopper, victimIndex: victim, amountK: amount, summary: desc))

        trick.activeChopChainAmountK = 0
        trick.activeChopChopperIndex = nil
        trick.activeChopVictimIndex = nil
    }

    // MARK: - AI Scheduling

    private func scheduleAITurn(for seat: Int) {
        aiTask?.cancel()
        aiTask = Task { [weak self] in
            // Nhịp ra bài chậm rãi, tự nhiên (~1.05s - 1.45s) để người chơi quan sát rõ từng nhà đánh!
            let delayMs = UInt64.random(in: 1050...1450)
            try? await Task.sleep(nanoseconds: delayMs * 1_000_000)
            guard let self, !Task.isCancelled,
                  self.tablePhase == .playing,
                  self.roundSettlement == nil,
                  self.pendingHumanFourPairCombo == nil,
                  self.currentTurnSeat == seat else { return }

            let minOpp = self.minOpponentRemainingCards(excluding: seat)
            if let move = TienLenAI.chooseMove(
                for: self.players[seat],
                trick: self.trick,
                isFirstTurnOfRound1: self.isFirstTurnOfRound1,
                minOpponentCards: minOpp,
                difficulty: self.difficulty
            ) {
                let val = TienLenRules.validatePlay(
                    combo: move,
                    over: self.trick,
                    player: self.players[seat],
                    isFirstTurnOfRound1: self.isFirstTurnOfRound1
                )
                if case .valid(let isChop, let chopAmountK, let isOutOfTurn) = val {
                    self.executePlay(
                        seat: seat,
                        combo: move,
                        isChop: isChop,
                        chopAmountK: chopAmountK,
                        isOutOfTurn: isOutOfTurn
                    )
                    return
                }
            }

            // Nếu đang mở vòng mà AI lỗi không chọn được (phòng hộ) -> đánh lá nhỏ nhất!
            if self.trick.isEmpty, let firstCard = self.players[seat].hand.first {
                let fallback = CardCombo(kind: .single, cards: [firstCard])
                self.executePlay(seat: seat, combo: fallback, isChop: false, chopAmountK: 0, isOutOfTurn: false)
            } else {
                self.executePass(seat: seat)
            }
        }
    }

    // MARK: - Fast-Forward Remaining Bots (Khi người chơi đã về Nhất / hết bài)

    /// Mô phỏng tức thì phần còn lại giữa các máy bằng đúng luật & AI chuẩn để chốt Nhì – Ba – Bét và mở bảng tổng kết ngay!
    func fastForwardRemainingBots() {
        guard canFastForwardRound else { return }

        aiTask?.cancel()
        trickResetTask?.cancel()
        bannerTask?.cancel()
        pendingHumanFourPairCombo = nil

        TLSoundManager.shared.play(.uiTap, volume: 0.72)
        TLHapticManager.shared.tap()

        var stepGuard = 0
        var lastActingSeat = trick.lastPlayerIndex ?? currentTurnSeat

        while stepGuard < 600 && roundSettlement == nil {
            stepGuard += 1

            let unfinished = players.filter { !$0.isFinished }
            if unfinished.count <= 1 {
                if let last = unfinished.first {
                    players[last.seatIndex].finishRank = 4
                }
                commitPendingChopChainIfAny()
                concludeNormalRound()
                return
            }

            // Kiểm tra xem vòng hiện tại đã xong chưa (chủ vòng thắng vòng hoặc hưởng sái)
            let activeCandidates = (1...4).map { (lastActingSeat + $0) % 4 }.filter { idx in
                !players[idx].isFinished && !players[idx].hasPassedCurrentTrick
            }
            let trickOwner = trick.lastPlayerIndex
            let trickWonByOwner = activeCandidates.count == 1 && activeCandidates[0] == trickOwner
            let trickNoChallengers = activeCandidates.isEmpty

            if !trick.isEmpty && (trickWonByOwner || trickNoChallengers) {
                commitPendingChopChainIfAny()
                let newLeader: Int
                if let owner = trickOwner, !players[owner].isFinished {
                    newLeader = owner
                } else {
                    let anchor = trickOwner ?? lastActingSeat
                    newLeader = (1...4).map { (anchor + $0) % 4 }.first(where: { !players[$0].isFinished }) ?? unfinished[0].seatIndex
                }
                trick = TrickState()
                for i in 0..<4 {
                    players[i].hasPassedCurrentTrick = false
                    players[i].skippedHeoValueK = 0
                }
                currentTurnSeat = newLeader
                lastActingSeat = newLeader
            }

            // Đảm bảo ghế hiện tại là một máy chưa hết bài & chưa bỏ lượt
            if players[currentTurnSeat].isFinished || players[currentTurnSeat].hasPassedCurrentTrick {
                let refreshedActive = (1...4).map { (lastActingSeat + $0) % 4 }.filter { idx in
                    !players[idx].isFinished && !players[idx].hasPassedCurrentTrick
                }
                if let next = refreshedActive.first {
                    currentTurnSeat = next
                } else {
                    commitPendingChopChainIfAny()
                    trick = TrickState()
                    for i in 0..<4 {
                        players[i].hasPassedCurrentTrick = false
                        players[i].skippedHeoValueK = 0
                    }
                    currentTurnSeat = unfinished[0].seatIndex
                }
            }

            let seat = currentTurnSeat
            let minOpp = minOpponentRemainingCards(excluding: seat)
            var chosenCombo: CardCombo? = TienLenAI.chooseMove(
                for: players[seat],
                trick: trick,
                isFirstTurnOfRound1: isFirstTurnOfRound1,
                minOpponentCards: minOpp,
                difficulty: difficulty
            )

            // Phòng hộ nếu mở vòng trống mà AI không chọn được
            if chosenCombo == nil && trick.isEmpty, let firstCard = players[seat].hand.first {
                chosenCombo = CardCombo(kind: .single, cards: [firstCard])
            }

            if let combo = chosenCombo,
               case .valid(let isChop, let chopAmountK, let isOutOfTurn) = TienLenRules.validatePlay(
                   combo: combo,
                   over: trick,
                   player: players[seat],
                   isFirstTurnOfRound1: isFirstTurnOfRound1
               ) {
                applyFastForwardPlay(
                    seat: seat,
                    combo: combo,
                    isChop: isChop,
                    chopAmountK: chopAmountK,
                    isOutOfTurn: isOutOfTurn
                )
                lastActingSeat = seat

                // Kiểm tra đã đủ 3 nhà hết bài chưa
                let remainingNow = players.filter { !$0.isFinished }
                if remainingNow.count <= 1 {
                    if let last = remainingNow.first {
                        players[last.seatIndex].finishRank = 4
                    }
                    commitPendingChopChainIfAny()
                    concludeNormalRound()
                    return
                }

                // Kiểm tra 4 Đôi Thông ngồi không chặt Đôi Heo / 4 Đôi Thông giữa các máy!
                if combo.isPairOfHeo || combo.kind == .fourPairSequence {
                    for offset in 1...3 {
                        let cand = (seat + offset) % 4
                        let p = players[cand]
                        guard !p.isFinished, !p.isHuman, p.hasPassedCurrentTrick else { continue }
                        let fourPairs = TienLenRules.findFourPairSequences(in: p.hand)
                        if let chopCombo = fourPairs.first(where: {
                            TienLenRules.validatePlay(combo: $0, over: trick, player: p, isFirstTurnOfRound1: false).isValid
                        }),
                           case .valid(let cChop, let cAmt, let cOut) = TienLenRules.validatePlay(
                               combo: chopCombo,
                               over: trick,
                               player: p,
                               isFirstTurnOfRound1: false
                           ) {
                            applyFastForwardPlay(seat: cand, combo: chopCombo, isChop: cChop, chopAmountK: cAmt, isOutOfTurn: cOut)
                            lastActingSeat = cand
                            break
                        }
                    }
                }
            } else {
                // Máy bỏ lượt (ghi nhận chống ép phe nếu bỏ chặt heo)
                if let target = trick.lastCombo,
                   (target.isSingleHeo || target.isPairOfHeo),
                   TienLenRules.hasAnyValidHeoChop(for: target, in: players[seat].hand, playerHasPassed: players[seat].hasPassedCurrentTrick) {
                    players[seat].skippedHeoValueK = max(players[seat].skippedHeoValueK, target.heoTotalValueK)
                }
                players[seat].hasPassedCurrentTrick = true
                lastActingSeat = seat
            }

            // Chuyển sang người tiếp theo chưa bỏ vòng (nếu còn)
            let nextCandidates = (1...4).map { (lastActingSeat + $0) % 4 }.filter { idx in
                !players[idx].isFinished && !players[idx].hasPassedCurrentTrick
            }
            if let next = nextCandidates.first(where: { $0 != lastActingSeat }) ?? nextCandidates.first {
                currentTurnSeat = next
            }
        }

        // Phòng hộ cực hạn nếu chạm giới hạn bước: chốt thứ hạng theo số lá còn lại
        if roundSettlement == nil {
            let remainingSorted = players.filter { !$0.isFinished }.sorted { $0.hand.count < $1.hand.count }
            for p in remainingSorted {
                players[p.seatIndex].finishRank = min(4, nextFinishRank)
                nextFinishRank += 1
            }
            commitPendingChopChainIfAny()
            concludeNormalRound()
        }
    }

    private func applyFastForwardPlay(seat: Int, combo: CardCombo, isChop: Bool, chopAmountK: Int, isOutOfTurn: Bool) {
        let previousPlayer = trick.lastPlayerIndex
        let playedIds = Set(combo.cards.map(\.id))
        players[seat].hand.removeAll { playedIds.contains($0.id) }
        players[seat].cardsPlayedCount += combo.cards.count
        if isOutOfTurn {
            players[seat].hasPassedCurrentTrick = false
        }
        isFirstTurnOfRound1 = false

        if isChop, let victim = previousPlayer {
            trick.activeChopVictimIndex = victim
            trick.activeChopChopperIndex = seat
            trick.activeChopChainAmountK = chopAmountK
        }

        trick.lastCombo = combo
        trick.lastPlayerIndex = seat
        trick.playedHistory.append((playerIndex: seat, combo: combo))
        if trick.playedHistory.count > 4 {
            trick.playedHistory.removeFirst(trick.playedHistory.count - 4)
        }

        if players[seat].hand.isEmpty {
            players[seat].finishRank = nextFinishRank
            let rankTitle = (nextFinishRank == 1) ? "VỀ NHẤT!" : (nextFinishRank == 2 ? "VỀ NHÌ!" : "VỀ BA!")
            seatActionBadge[seat] = rankTitle
            nextFinishRank += 1
        }
    }

    // MARK: - Round Settlement

    private func finishRoundWithInstantWin(winnerSeat: Int, reason: InstantWinReason) {
        aiTask?.cancel()
        lastRoundWinnerSeat = winnerSeat
        let settlement = TienLenRules.settleRound(
            roundNumber: roundNumber,
            players: players,
            chopEvents: chopEvents,
            instantWinSeat: winnerSeat,
            instantWinReason: reason
        )
        applySettlement(settlement)
        TLSoundManager.shared.play(.cardWin, volume: 0.95)
        TLSoundManager.shared.playVoice(.toiTrang, delay: 0.16)
        TLHapticManager.shared.roundFinished(won: winnerSeat == 0)
    }

    private func concludeNormalRound() {
        aiTask?.cancel()
        let settlement = TienLenRules.settleRound(
            roundNumber: roundNumber,
            players: players,
            chopEvents: chopEvents
        )
        lastRoundWinnerSeat = settlement.winnerSeatIndex
        applySettlement(settlement)

        let humanEntry = settlement.entries.first(where: { $0.seatIndex == 0 })
        let humanWon = (humanEntry?.finishRank == 1)
        let humanGotUng = (humanEntry?.ungDeltaK ?? 0) < 0

        if humanWon {
            TLSoundManager.shared.play(.cardWin, volume: 0.92)
            TLSoundManager.shared.playVoice(.nhat, delay: 0.18)
        } else {
            TLSoundManager.shared.play(.cardLose, volume: 0.85)
            if humanGotUng {
                TLSoundManager.shared.playVoice(.ungHeo, delay: 0.20)
            }
        }
        TLHapticManager.shared.roundFinished(won: humanWon)
    }

    private func applySettlement(_ settlement: RoundSettlement) {
        for entry in settlement.entries {
            players[entry.seatIndex].scoreK += entry.totalDeltaK
        }
        roundSettlement = settlement
        tablePhase = .roundOver
        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
            showSettlementOverlay = true
        }
    }

    // MARK: - Helpers

    private func minOpponentRemainingCards(excluding seat: Int) -> Int {
        players
            .filter { $0.seatIndex != seat && !$0.isFinished }
            .map { $0.hand.count }
            .min() ?? 13
    }

    private func applySortToHumanHand() {
        switch sortMode {
        case .byRank:
            players[0].hand.sort()
        case .byGroup:
            // Xếp ưu tiên: Sảnh >= 4 lá, sau đó Tứ quý / Sám cô / Đôi, cuối cùng Rác & Heo
            let sorted = players[0].hand.sorted()
            let grouped = Dictionary(grouping: sorted, by: \.rank)
            var ordered: [Card] = []
            // Nhóm có nhiều lá (tứ quý -> sám -> đôi) rồi rác
            for countTarget in [4, 3, 2, 1] {
                for rank in Rank.allCases {
                    if let g = grouped[rank], g.count == countTarget {
                        ordered.append(contentsOf: g.sorted())
                    }
                }
            }
            players[0].hand = ordered
        }
    }

    private func showBanner(_ text: String, dramatic: Bool, duration: TimeInterval) {
        bannerTask?.cancel()
        withAnimation(.spring(response: 0.32, dampingFraction: 0.78)) {
            bannerMessage = text
            isDramaticBanner = dramatic
        }
        bannerTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: UInt64(duration * 1_000_000_000))
            guard let self, !Task.isCancelled else { return }
            withAnimation(.easeOut(duration: 0.25)) {
                self.bannerMessage = nil
            }
        }
    }
}
