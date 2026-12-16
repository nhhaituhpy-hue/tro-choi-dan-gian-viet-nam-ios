import Combine
import SwiftUI

/// Điều phối toàn bộ bàn chơi Mậu Binh (Binh Xập Xám) 4 người:
/// - Xáo bài, chia 13 lá về 4 nhà (Bạn + Chú Ba, Cô Tư, Anh Hai).
/// - Cho phép Bạn xếp 3 chi linh hoạt: chạm đổi 2 lá bất kỳ, đổi nhanh Chi 2 ↔ Chi 3, sắp gọn từng chi, gợi ý luân phiên nhiều thế xếp, báo Mậu Binh Tới Trắng.
/// - So bài tuần tự từng chi (Chi Đầu → Chi Giữa → Chi Cuối → Chốt Sập 3 chi / Sập Làng / Binh Lủng) với hoạt ảnh lật lá, nhãn điểm & lồng tiếng sống động.
@MainActor
final class MauBinhViewModel: ObservableObject {
    enum TablePhase: Equatable {
        case readyToStart
        case shuffling
        case dealing
        case arranging
        case comparing(CompareStep)
        case roundOver
    }

    enum CompareStep: Int, Equatable {
        case naturalReveal = 0
        case frontChi = 1
        case middleChi = 2
        case backChi = 3
        case finalBonuses = 4

        var bannerTitle: String {
            switch self {
            case .naturalReveal: return "MẬU BINH TỚI TRẮNG!"
            case .frontChi: return "SO CHI ĐẦU (3 LÁ)"
            case .middleChi: return "SO CHI GIỮA (5 LÁ)"
            case .backChi: return "SO CHI CUỐI (5 LÁ)"
            case .finalBonuses: return "CHỐT CHI & THƯỞNG ĐẶC BIỆT"
            }
        }
    }

    struct CardLocation: Equatable {
        let slot: MBChiSlot
        let index: Int
    }

    struct FlyingDealCard: Identifiable, Equatable {
        let id = UUID()
        let targetSeat: Int
    }

    @Published private(set) var tablePhase: TablePhase = .readyToStart
    @Published private(set) var shuffleStep: Int = 0
    @Published private(set) var deckRemainingCount: Int = 52
    @Published private(set) var activeDealFlight: FlyingDealCard? = nil

    @Published private(set) var players: [MBPlayerState] = []
    @Published private(set) var roundNumber: Int = 0
    @Published private(set) var selectedLocation: CardLocation? = nil
    @Published private(set) var remainingSeconds: Int? = nil

    /// Danh sách gợi ý xếp bài (luân phiên khi Bạn bấm nút "Gợi ý").
    @Published private(set) var suggestions: [MauBinhAI.ScoredArrangement] = []
    @Published private(set) var suggestionIndex: Int = -1

    /// Lưu trữ thế Tới Trắng phát hiện được từ 13 lá của Bạn (nếu có, kể cả khi chưa xếp đúng thứ tự Ba Thùng / Ba Sảnh).
    @Published private(set) var availableNaturalForHuman: (natural: MBNaturalHand, arrangement: MBArrangement)? = nil

    /// Kết quả ván đã tính sẵn khi bắt đầu so bài, hiển thị tuần tự theo từng bước.
    @Published private(set) var roundSettlement: MBRoundSettlement? = nil
    @Published private(set) var showSettlementOverlay: Bool = false
    @Published private(set) var showBinhLungConfirm: Bool = false

    /// Điểm chi tạm thời hiện trên từng ghế trong lúc so từng chi.
    @Published private(set) var seatStepDelta: [Int: Int] = [:]
    @Published private(set) var seatStepBadge: [Int: String] = [:]

    /// Thông báo nổi trên đầu bàn.
    @Published private(set) var bannerMessage: String? = nil
    @Published private(set) var isDramaticBanner: Bool = false

    let difficulty: MBAIDifficulty
    private let settings: MBSettingsStore
    private var hasAppliedRoundScores = false
    private var flowTask: Task<Void, Never>?
    private var timerTask: Task<Void, Never>?
    private var botReadyTask: Task<Void, Never>?
    private var bannerTask: Task<Void, Never>?

    init(difficulty: MBAIDifficulty, settings: MBSettingsStore) {
        self.difficulty = difficulty
        self.settings = settings
        self.players = Self.initialPlayers(humanName: settings.resolvedPlayerName)
        self.tablePhase = .readyToStart
        self.deckRemainingCount = 52
    }

    deinit {
        flowTask?.cancel()
        timerTask?.cancel()
        botReadyTask?.cancel()
        bannerTask?.cancel()
    }

    private static func initialPlayers(humanName: String) -> [MBPlayerState] {
        let empty = MBArrangement(front: [], middle: [], back: [])
        return [
            MBPlayerState(seatIndex: 0, name: humanName, isHuman: true, scoreK: 500, arrangement: empty),
            MBPlayerState(seatIndex: 1, name: "Chú Ba", isHuman: false, scoreK: 500, arrangement: empty),
            MBPlayerState(seatIndex: 2, name: "Cô Tư", isHuman: false, scoreK: 500, arrangement: empty),
            MBPlayerState(seatIndex: 3, name: "Anh Hai", isHuman: false, scoreK: 500, arrangement: empty)
        ]
    }

    // MARK: - Computed Properties for UI

    var humanPlayer: MBPlayerState {
        players[0]
    }

    var humanArrangement: MBArrangement {
        players[0].arrangement
    }

    var humanFrontRank: MBHandRank {
        MBHandEvaluator.evaluate3(humanArrangement.front)
    }

    var humanMiddleRank: MBHandRank {
        MBHandEvaluator.evaluate5(humanArrangement.middle)
    }

    var humanBackRank: MBHandRank {
        MBHandEvaluator.evaluate5(humanArrangement.back)
    }

    var humanNaturalActive: MBNaturalHand? {
        MBHandEvaluator.detectNaturalHand(in: humanArrangement)
    }

    var humanFoulLinks: (frontMiddleFoul: Bool, middleBackFoul: Bool) {
        MBHandEvaluator.foulLinks(for: humanArrangement)
    }

    var isHumanBinhLung: Bool {
        MBHandEvaluator.isBinhLung(humanArrangement)
    }

    var statusHeaderText: String {
        switch tablePhase {
        case .readyToStart:
            return "Sẵn sàng chia bài Mậu Binh (1 chi = 5k)"
        case .shuffling:
            return "Đang xáo bài..."
        case .dealing:
            return "Đang chia 13 lá cho 4 nhà..."
        case .arranging:
            if let nat = humanNaturalActive {
                return "✨ Tới Trắng: \(nat.vietnameseName) (+\(nat.chiPerOpponent) chi/nhà)!"
            }
            if isHumanBinhLung {
                return "⚠️ Cảnh báo: Chi đang bị Binh Lủng!"
            }
            if let sec = remainingSeconds {
                return "Chạm 2 lá để đổi chỗ • Còn \(sec)s"
            }
            return "Chạm 2 lá bất kỳ để đổi vị trí giữa 3 chi"
        case .comparing(let step):
            return step.bannerTitle
        case .roundOver:
            if let settlement = roundSettlement,
               let winner = players.first(where: { $0.seatIndex == settlement.topWinnerSeatIndex }) {
                return "Kết thúc Ván \(settlement.roundNumber) • \(winner.name) dẫn đầu!"
            }
            return "Kết thúc ván"
        }
    }

    /// Kiểm tra chi của đối thủ (hoặc tất cả) đã được lật mở ở bước so bài hiện tại chưa.
    func isSlotRevealed(_ slot: MBChiSlot, for seatIndex: Int) -> Bool {
        if seatIndex == 0 { return true }
        switch tablePhase {
        case .readyToStart, .shuffling, .dealing, .arranging:
            return false
        case .roundOver:
            return true
        case .comparing(let step):
            if step == .naturalReveal || step == .finalBonuses {
                return true
            }
            if let settlement = roundSettlement,
               let entry = settlement.entries.first(where: { $0.seatIndex == seatIndex }),
               entry.naturalHand != nil {
                return true
            }
            switch slot {
            case .front: return step.rawValue >= CompareStep.frontChi.rawValue
            case .middle: return step.rawValue >= CompareStep.middleChi.rawValue
            case .back: return step.rawValue >= CompareStep.backChi.rawValue
            }
        }
    }

    /// Kiểm tra chi nào đang được highlight trong pha so bài.
    func isSlotHighlightedInCompare(_ slot: MBChiSlot) -> Bool {
        guard case .comparing(let step) = tablePhase else { return false }
        switch step {
        case .frontChi: return slot == .front
        case .middleChi: return slot == .middle
        case .backChi: return slot == .back
        case .naturalReveal, .finalBonuses: return true
        }
    }

    // MARK: - Match Lifecycle

    func refreshPlayerName() {
        players[0].name = settings.resolvedPlayerName
    }

    func restartEntireMatch() {
        cancelAllTasks()
        MBSoundManager.shared.stopVoices()
        players = Self.initialPlayers(humanName: settings.resolvedPlayerName)
        roundNumber = 0
        selectedLocation = nil
        remainingSeconds = nil
        suggestions = []
        suggestionIndex = -1
        availableNaturalForHuman = nil
        roundSettlement = nil
        showSettlementOverlay = false
        showBinhLungConfirm = false
        hasAppliedRoundScores = false
        seatStepDelta = [:]
        seatStepBadge = [:]
        bannerMessage = nil
        deckRemainingCount = 52
        tablePhase = .readyToStart
    }

    func startNewRound() {
        cancelAllTasks()
        MBSoundManager.shared.stopVoices()

        roundNumber += 1
        selectedLocation = nil
        remainingSeconds = nil
        suggestions = []
        suggestionIndex = -1
        availableNaturalForHuman = nil
        roundSettlement = nil
        showSettlementOverlay = false
        showBinhLungConfirm = false
        hasAppliedRoundScores = false
        seatStepDelta = [:]
        seatStepBadge = [:]
        bannerMessage = nil

        for idx in players.indices {
            players[idx].arrangement = MBArrangement(front: [], middle: [], back: [])
            players[idx].isReady = false
        }

        tablePhase = .shuffling
        shuffleStep = 0
        deckRemainingCount = 52

        flowTask = Task { [weak self] in
            guard let self else { return }

            // 1. Hoạt ảnh xáo bài 4 nhịp
            for step in 1...4 {
                guard !Task.isCancelled else { return }
                self.shuffleStep = step
                MBSoundManager.shared.play(.cardDeal, volume: 0.48)
                try? await Task.sleep(nanoseconds: 170_000_000)
            }

            // 2. Chia bài 4 nhà
            var rng = SystemRandomNumberGenerator()
            let hands = MauBinhEngine.dealFourHands(using: &rng)

            // Tính toán sẵn gợi ý cho Bạn & cách xếp cho 3 AI trên nền gọn nhẹ
            let humanHand = hands[0]
            let naturalHuman = MBHandEvaluator.findNaturalArrangement(for: humanHand)
            let humanSuggestions = MauBinhAI.suggestArrangements(for: humanHand, maxResults: 4)
            let botArrangements: [MBArrangement] = (1...3).map { seat in
                MauBinhAI.chooseArrangement(for: hands[seat], difficulty: self.difficulty)
            }

            // Sắp bài ban đầu cho Bạn gọn gàng (dùng fallback non-foul theo nhóm giá trị để Bạn dễ quan sát và tự tinh chỉnh)
            let initialHumanArr: MBArrangement = {
                if let nat = naturalHuman {
                    return nat.arrangement
                }
                return MauBinhAI.fallbackArrangement(for: humanHand)
            }()

            self.tablePhase = .dealing
            // Chia 12 nhịp tượng trưng mượt mà (mỗi nhịp 4 lá bay về 4 ghế -> nhanh gọn không sốt ruột)
            for wave in 0..<12 {
                guard !Task.isCancelled else { return }
                let seat = wave % 4
                self.activeDealFlight = FlyingDealCard(targetSeat: seat)
                self.deckRemainingCount = max(0, 52 - (wave + 1) * 4)
                MBSoundManager.shared.play(.cardDeal, volume: 0.55)
                try? await Task.sleep(nanoseconds: 75_000_000)
            }
            self.activeDealFlight = nil
            self.deckRemainingCount = 0

            guard !Task.isCancelled else { return }

            self.players[0].arrangement = initialHumanArr
            for seat in 1...3 {
                self.players[seat].arrangement = botArrangements[seat - 1]
            }
            self.availableNaturalForHuman = naturalHuman
            self.suggestions = humanSuggestions
            self.suggestionIndex = -1
            self.tablePhase = .arranging

            if let nat = naturalHuman {
                self.showBanner("✨ BÀI ĐẸP! Bạn có Mậu Binh Tới Trắng: \(nat.natural.vietnameseName)!", dramatic: true, duration: 3.6)
                MBHapticManager.shared.dramaticCelebration()
            } else {
                self.showBanner("Xếp 3 chi sao cho Chi Cuối ≥ Chi Giữa ≥ Chi Đầu", dramatic: false, duration: 2.6)
            }

            self.startBotReadySimulation()
            self.startArrangeTimerIfNeeded()
        }
    }

    // MARK: - Human Arranging Interactions

    func tapCard(slot: MBChiSlot, index: Int) {
        guard tablePhase == .arranging else { return }
        let cards = players[0].arrangement.cards(for: slot)
        guard index >= 0 && index < cards.count else { return }

        let tapped = CardLocation(slot: slot, index: index)

        if let first = selectedLocation {
            if first == tapped {
                selectedLocation = nil
                MBSoundManager.shared.play(.cardSelect, volume: 0.55)
                MBHapticManager.shared.tap()
                return
            }
            // Hoán đổi 2 lá bài giữa 2 vị trí
            swapCards(from: first, to: tapped)
            selectedLocation = nil
            MBSoundManager.shared.play(.cardSwap, volume: 0.85)
            MBHapticManager.shared.cardSwap()
        } else {
            selectedLocation = tapped
            MBSoundManager.shared.play(.cardSelect, volume: 0.72)
            MBHapticManager.shared.cardSelect()
        }
    }

    func clearSelection() {
        selectedLocation = nil
    }

    private func swapCards(from a: CardLocation, to b: CardLocation) {
        var arr = players[0].arrangement
        var listA = arr.cards(for: a.slot)
        var listB = arr.cards(for: b.slot)
        guard a.index < listA.count, b.index < listB.count else { return }

        if a.slot == b.slot {
            listA.swapAt(a.index, b.index)
            arr.setCards(listA, for: a.slot)
        } else {
            let temp = listA[a.index]
            listA[a.index] = listB[b.index]
            listB[b.index] = temp
            arr.setCards(listA, for: a.slot)
            arr.setCards(listB, for: b.slot)
        }
        players[0].arrangement = arr
    }

    /// Đổi nhanh toàn bộ 5 lá giữa Chi Giữa và Chi Cuối.
    func swapMiddleAndBack() {
        guard tablePhase == .arranging else { return }
        selectedLocation = nil
        var arr = players[0].arrangement
        let temp = arr.middle
        arr.middle = arr.back
        arr.back = temp
        players[0].arrangement = arr
        MBSoundManager.shared.play(.cardSwap, volume: 0.9)
        MBHapticManager.shared.cardSwap()
    }

    /// Sắp gọn thứ tự lá bài bên trong từng chi mà không đổi chi.
    func sortCardsInsideChis() {
        guard tablePhase == .arranging else { return }
        selectedLocation = nil
        players[0].arrangement = players[0].arrangement.withSortedChis()
        MBSoundManager.shared.play(.cardSelect, volume: 0.75)
        MBHapticManager.shared.tap()
    }

    /// Áp dụng luân phiên các phương án gợi ý xếp bài thông minh.
    func applyNextSuggestion() {
        guard tablePhase == .arranging, !suggestions.isEmpty else { return }
        selectedLocation = nil
        suggestionIndex = (suggestionIndex + 1) % suggestions.count
        let picked = suggestions[suggestionIndex]
        players[0].arrangement = picked.arrangement
        MBSoundManager.shared.play(.cardSwap, volume: 0.85)
        MBHapticManager.shared.cardSwap()
        showBanner("Gợi ý \(suggestionIndex + 1)/\(suggestions.count): \(picked.styleLabel)", dramatic: false, duration: 2.2)
    }

    /// Bấm báo Mậu Binh Tới Trắng ngay (tự động đưa bài về đúng mẫu Ba Thùng / Ba Sảnh / Sảnh Rồng... và chốt so bài).
    func declareNaturalWin() {
        guard tablePhase == .arranging, let nat = availableNaturalForHuman else { return }
        selectedLocation = nil
        players[0].arrangement = nat.arrangement
        proceedToShowdown()
    }

    /// Người chơi bấm "Xong Bài" -> kiểm tra Binh Lủng trước khi chốt.
    func requestConfirmArrangement() {
        guard tablePhase == .arranging else { return }
        selectedLocation = nil
        if isHumanBinhLung {
            MBHapticManager.shared.warning()
            MBSoundManager.shared.play(.uiTap, volume: 0.7)
            showBinhLungConfirm = true
        } else {
            proceedToShowdown()
        }
    }

    func confirmBinhLungAndShowdown() {
        showBinhLungConfirm = false
        proceedToShowdown()
    }

    func cancelBinhLungConfirm() {
        showBinhLungConfirm = false
    }

    // MARK: - Showdown Sequence (So Bài Từng Chi)

    private func proceedToShowdown() {
        guard tablePhase == .arranging else { return }
        timerTask?.cancel()
        botReadyTask?.cancel()
        remainingSeconds = nil
        selectedLocation = nil

        // Sắp đẹp các chi của Bạn trước khi mở bài
        players[0].arrangement = players[0].arrangement.withSortedChis()
        for i in players.indices {
            players[i].isReady = true
        }

        let settlement = MauBinhEngine.settleRound(roundNumber: roundNumber, players: players)
        self.roundSettlement = settlement

        MBSoundManager.shared.play(.cardPlay, volume: 0.85)
        MBHapticManager.shared.cardSwap()

        flowTask?.cancel()
        flowTask = Task { [weak self] in
            guard let self else { return }

            // 1. Nếu có ai Tới Trắng -> Mở bài Tới Trắng hoành tráng!
            if settlement.hasAnyNaturalWin {
                self.tablePhase = .comparing(.naturalReveal)
                let winners = settlement.entries.filter { $0.naturalHand != nil }
                let names = winners.map { "\($0.name) (\($0.naturalHand!.vietnameseName))" }.joined(separator: ", ")
                self.showBanner("✨ MẬU BINH TỚI TRẮNG: \(names)!", dramatic: true, duration: 3.0)
                self.seatStepBadge = Dictionary(uniqueKeysWithValues: settlement.entries.map { entry in
                    if let nat = entry.naturalHand {
                        return (entry.seatIndex, "✨ \(nat.vietnameseName)")
                    }
                    return (entry.seatIndex, self.signedChi(entry.totalChiNet))
                })
                self.seatStepDelta = Dictionary(uniqueKeysWithValues: settlement.entries.map { ($0.seatIndex, $0.totalChiNet) })

                MBSoundManager.shared.play(.sapLang, volume: 0.92)
                MBSoundManager.shared.playVoice(.toiTrang, delay: 0.12)
                MBHapticManager.shared.dramaticCelebration()

                try? await Task.sleep(nanoseconds: 2_300_000_000)
                guard !Task.isCancelled else { return }

                // Nếu TẤT CẢ chỉ là Tới Trắng đối đầu (tức không cần so từng chi nữa nếu mọi chi thường đều 0)
                let anyRegularChi = settlement.entries.contains {
                    $0.frontChiNet != 0 || $0.middleChiNet != 0 || $0.backChiNet != 0
                }
                if !anyRegularChi {
                    self.finishRoundAndPresentOverlay()
                    return
                }
            }

            // 2. So Chi Đầu (3 lá)
            self.tablePhase = .comparing(.frontChi)
            self.applyStepFeedback(step: .frontChi, settlement: settlement)
            try? await Task.sleep(nanoseconds: 1_750_000_000)
            guard !Task.isCancelled else { return }

            // 3. So Chi Giữa (5 lá)
            self.tablePhase = .comparing(.middleChi)
            self.applyStepFeedback(step: .middleChi, settlement: settlement)
            try? await Task.sleep(nanoseconds: 1_850_000_000)
            guard !Task.isCancelled else { return }

            // 4. So Chi Cuối (5 lá)
            self.tablePhase = .comparing(.backChi)
            self.applyStepFeedback(step: .backChi, settlement: settlement)
            try? await Task.sleep(nanoseconds: 1_900_000_000)
            guard !Task.isCancelled else { return }

            // 5. Chốt Sập 3 Chi / Sập Làng / Binh Lủng
            self.tablePhase = .comparing(.finalBonuses)
            self.applyFinalBonusFeedback(settlement: settlement)
            try? await Task.sleep(nanoseconds: 1_650_000_000)
            guard !Task.isCancelled else { return }

            self.finishRoundAndPresentOverlay()
        }
    }

    private func applyStepFeedback(step: CompareStep, settlement: MBRoundSettlement) {
        MBSoundManager.shared.play(.compareChi, volume: 0.85)
        MBHapticManager.shared.compareReveal()

        var deltas: [Int: Int] = [:]
        var badges: [Int: String] = [:]

        var hasSamChiDau = false
        var hasTuQuy = false
        var hasTPS = false

        for entry in settlement.entries {
            if entry.naturalHand != nil {
                deltas[entry.seatIndex] = entry.totalChiNet
                badges[entry.seatIndex] = "✨ \(entry.naturalHand!.vietnameseName)"
                continue
            }
            if entry.isBinhLung {
                deltas[entry.seatIndex] = 0
                badges[entry.seatIndex] = "Binh Lủng"
                continue
            }

            switch step {
            case .frontChi:
                deltas[entry.seatIndex] = entry.frontChiNet
                badges[entry.seatIndex] = entry.frontRank.displayName
                if entry.frontRank.category == .threeOfAKind { hasSamChiDau = true }
            case .middleChi:
                deltas[entry.seatIndex] = entry.middleChiNet
                badges[entry.seatIndex] = entry.middleRank.displayName
                if entry.middleRank.category == .straightFlush { hasTPS = true }
                else if entry.middleRank.category == .fourOfAKind { hasTuQuy = true }
            case .backChi:
                deltas[entry.seatIndex] = entry.backChiNet
                badges[entry.seatIndex] = entry.backRank.displayName
                if entry.backRank.category == .straightFlush { hasTPS = true }
                else if entry.backRank.category == .fourOfAKind { hasTuQuy = true }
            default:
                break
            }
        }

        self.seatStepDelta = deltas
        self.seatStepBadge = badges

        if hasTPS {
            showBanner("🔥 THÙNG PHÁ SẢNH! Hàng cực khủng!", dramatic: true, duration: 1.7)
            MBSoundManager.shared.play(.cardChop, volume: 0.9)
            MBSoundManager.shared.playVoice(.thungPhaSanh, delay: 0.08)
        } else if hasTuQuy {
            showBanner("⚡ TỨ QUÝ xuất trận!", dramatic: true, duration: 1.7)
            MBSoundManager.shared.play(.cardChop, volume: 0.85)
            MBSoundManager.shared.playVoice(.tuQuy, delay: 0.08)
        } else if hasSamChiDau {
            showBanner("🔥 SÁM CÔ CHI ĐẦU (+3 chi)!", dramatic: true, duration: 1.7)
            MBSoundManager.shared.play(.cardChop, volume: 0.82)
            MBSoundManager.shared.playVoice(.samChiDau, delay: 0.08)
        }
    }

    private func applyFinalBonusFeedback(settlement: MBRoundSettlement) {
        var deltas: [Int: Int] = [:]
        var badges: [Int: String] = [:]

        for entry in settlement.entries {
            deltas[entry.seatIndex] = entry.totalChiNet
            if entry.isSapLang {
                badges[entry.seatIndex] = "👑 SẬP LÀNG!"
            } else if let nat = entry.naturalHand {
                badges[entry.seatIndex] = "✨ \(nat.vietnameseName)"
            } else if entry.isBinhLung {
                badges[entry.seatIndex] = "⚠️ BINH LỦNG"
            } else if entry.sweptCount > 0 {
                badges[entry.seatIndex] = "Sập \(entry.sweptCount) nhà (×2)"
            } else {
                badges[entry.seatIndex] = "\(signedChi(entry.totalChiNet)) chi"
            }
        }

        self.seatStepDelta = deltas
        self.seatStepBadge = badges

        if let sapLangIdx = settlement.sapLangSeatIndex,
           let winner = players.first(where: { $0.seatIndex == sapLangIdx }) {
            showBanner("👑 \(winner.name.uppercased()) SẬP LÀNG! Ăn trọn cả 3 nhà!", dramatic: true, duration: 2.2)
            MBSoundManager.shared.play(.sapLang, volume: 0.95)
            MBSoundManager.shared.playVoice(.sapLang, delay: 0.1)
            MBHapticManager.shared.dramaticCelebration()
        } else if settlement.entries.contains(where: { $0.isBinhLung }) {
            let foulNames = settlement.entries.filter(\.isBinhLung).map(\.name).joined(separator: ", ")
            showBanner("⚠️ \(foulNames) bị BINH LỦNG!", dramatic: true, duration: 1.8)
            MBSoundManager.shared.play(.cardLose, volume: 0.85)
            MBSoundManager.shared.playVoice(.binhLung, delay: 0.1)
        } else if settlement.entries.contains(where: { $0.sweptCount > 0 }) {
            let sweepers = settlement.entries.filter { $0.sweptCount > 0 }.map(\.name).joined(separator: ", ")
            showBanner("🔥 \(sweepers) ăn SẬP 3 CHI (×2)!", dramatic: true, duration: 1.8)
            MBSoundManager.shared.play(.cardChop, volume: 0.85)
            MBSoundManager.shared.playVoice(.sapBaChi, delay: 0.1)
        }
    }

    func skipToSummary() {
        guard case .comparing = tablePhase else { return }
        flowTask?.cancel()
        finishRoundAndPresentOverlay()
    }

    func openSettlementOverlay() {
        guard roundSettlement != nil else { return }
        withAnimation(.easeInOut(duration: 0.22)) {
            showSettlementOverlay = true
        }
    }

    func dismissSettlementOverlayToInspect() {
        withAnimation(.easeInOut(duration: 0.22)) {
            showSettlementOverlay = false
        }
    }

    private func finishRoundAndPresentOverlay() {
        guard let settlement = roundSettlement else { return }
        applyScoresIfNeeded(settlement)
        tablePhase = .roundOver

        // Hiển thị tổng chi cuối cùng trên từng ghế khi soi lại bài
        seatStepDelta = Dictionary(uniqueKeysWithValues: settlement.entries.map { ($0.seatIndex, $0.totalChiNet) })
        seatStepBadge = Dictionary(uniqueKeysWithValues: settlement.entries.map { entry in
            if entry.isSapLang { return (entry.seatIndex, "👑 SẬP LÀNG") }
            if let nat = entry.naturalHand { return (entry.seatIndex, "✨ \(nat.vietnameseName)") }
            if entry.isBinhLung { return (entry.seatIndex, "⚠️ BINH LỦNG") }
            return (entry.seatIndex, "\(signedChi(entry.totalChiNet)) chi")
        })

        let humanDelta = settlement.entries.first(where: { $0.seatIndex == 0 })?.totalChiNet ?? 0
        if humanDelta > 0 {
            MBSoundManager.shared.play(.cardWin, volume: 0.88)
            MBHapticManager.shared.roundFinished(won: true)
            if humanDelta >= 6 && settlement.sapLangSeatIndex == nil && !settlement.hasAnyNaturalWin {
                MBSoundManager.shared.playVoice(.win, delay: 0.15)
            }
        } else if humanDelta < 0 {
            MBSoundManager.shared.play(.cardLose, volume: 0.8)
            MBHapticManager.shared.roundFinished(won: false)
        }

        withAnimation(.easeInOut(duration: 0.25)) {
            showSettlementOverlay = true
        }
    }

    private func applyScoresIfNeeded(_ settlement: MBRoundSettlement) {
        guard !hasAppliedRoundScores else { return }
        hasAppliedRoundScores = true
        for entry in settlement.entries {
            if let idx = players.firstIndex(where: { $0.seatIndex == entry.seatIndex }) {
                players[idx].scoreK += entry.scoreDeltaK
            }
        }
    }

    // MARK: - Background Timers & Helpers

    private func startBotReadySimulation() {
        botReadyTask?.cancel()
        botReadyTask = Task { [weak self] in
            let order = [1, 2, 3].shuffled()
            for seat in order {
                let waitNs = UInt64.random(in: 1_200_000_000...2_600_000_000)
                try? await Task.sleep(nanoseconds: waitNs)
                guard !Task.isCancelled, let self, self.tablePhase == .arranging else { return }
                self.players[seat].isReady = true
            }
        }
    }

    private func startArrangeTimerIfNeeded() {
        timerTask?.cancel()
        guard let seconds = settings.timerMode.seconds else {
            remainingSeconds = nil
            return
        }
        remainingSeconds = seconds
        timerTask = Task { [weak self] in
            guard let self else { return }
            var left = seconds
            while left > 0 {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                guard !Task.isCancelled, self.tablePhase == .arranging else { return }
                left -= 1
                self.remainingSeconds = left
                if left == 10 {
                    self.showBanner("⏰ Còn 10 giây xếp bài!", dramatic: false, duration: 1.8)
                    MBHapticManager.shared.warning()
                }
            }
            guard !Task.isCancelled, self.tablePhase == .arranging else { return }
            self.showBinhLungConfirm = false
            self.proceedToShowdown()
        }
    }

    private func showBanner(_ text: String, dramatic: Bool, duration: TimeInterval) {
        bannerTask?.cancel()
        withAnimation(.spring(response: 0.28, dampingFraction: 0.78)) {
            bannerMessage = text
            isDramaticBanner = dramatic
        }
        bannerTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: UInt64(duration * 1_000_000_000))
            guard !Task.isCancelled, let self else { return }
            withAnimation(.easeOut(duration: 0.25)) {
                self.bannerMessage = nil
            }
        }
    }

    private func signedChi(_ value: Int) -> String {
        value > 0 ? "+\(value)" : "\(value)"
    }

    private func cancelAllTasks() {
        flowTask?.cancel()
        timerTask?.cancel()
        botReadyTask?.cancel()
        bannerTask?.cancel()
    }
}
