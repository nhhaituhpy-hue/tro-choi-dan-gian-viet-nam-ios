import Foundation

/// Lõi luật chơi Đập Niêu Đất Hội Làng (100% thuần túy, xác định, dễ kiểm thử XCTest).
enum DNEngine {
    static let strikerMinX: Double = 0.08
    static let strikerMaxX: Double = 0.92

    /// Khởi tạo ván chơi mới với đợt niêu đất đầu tiên.
    static func newMatch(mode: DNGameMode) -> DNMatchState {
        var rng = SystemRandomNumberGenerator()
        return newMatch(mode: mode, using: &rng)
    }

    static func newMatch<R: RandomNumberGenerator>(
        mode: DNGameMode,
        using rng: inout R
    ) -> DNMatchState {
        let players: [DNPlayerScore]
        switch mode {
        case .solo(_, let rawName):
            let name = rawName.trimmingCharacters(in: .whitespacesAndNewlines)
            players = [
                DNPlayerScore(
                    id: 0,
                    name: name.isEmpty ? "Bé Yêu" : name,
                    score: 0,
                    smashedCount: 0,
                    goldSmashedCount: 0,
                    currentStreak: 0,
                    bestStreak: 0,
                    collectedGifts: [],
                    turnsTaken: 0
                )
            ]
        case .twoPlayers(_, let raw1, let raw2):
            let n1 = raw1.trimmingCharacters(in: .whitespacesAndNewlines)
            let n2 = raw2.trimmingCharacters(in: .whitespacesAndNewlines)
            players = [
                DNPlayerScore(
                    id: 0,
                    name: n1.isEmpty ? "Bé" : n1,
                    score: 0,
                    smashedCount: 0,
                    goldSmashedCount: 0,
                    currentStreak: 0,
                    bestStreak: 0,
                    collectedGifts: [],
                    turnsTaken: 0
                ),
                DNPlayerScore(
                    id: 1,
                    name: n2.isEmpty ? "Ba / Mẹ" : n2,
                    score: 0,
                    smashedCount: 0,
                    goldSmashedCount: 0,
                    currentStreak: 0,
                    bestStreak: 0,
                    collectedGifts: [],
                    turnsTaken: 0
                )
            ]
        }

        let pots = generateWave(difficulty: mode.difficulty, waveNumber: 1, using: &rng)
        return DNMatchState(
            mode: mode,
            waveNumber: 1,
            pots: pots,
            players: players,
            activePlayerIndex: 0,
            turnsRemaining: mode.totalTurns,
            totalTurns: mode.totalTurns
        )
    }

    /// Sinh 1 hàng niêu mới treo đều trên dây hội làng (gồm niêu đất, niêu vàng & niêu rơm tùy độ khó).
    static func generateWave(difficulty: DNDifficulty, waveNumber: Int) -> [DNPotItem] {
        var rng = SystemRandomNumberGenerator()
        return generateWave(difficulty: difficulty, waveNumber: waveNumber, using: &rng)
    }

    static func generateWave<R: RandomNumberGenerator>(
        difficulty: DNDifficulty,
        waveNumber: Int,
        using rng: inout R
    ) -> [DNPotItem] {
        let count = difficulty.potsPerWave
        let goldCount = (difficulty == .hard && waveNumber >= 2) ? 2 : 1
        let strawCount = difficulty.strawPotCount

        var kinds: [DNPotKind] = []
        for _ in 0..<goldCount { kinds.append(.gold) }
        for _ in 0..<strawCount { kinds.append(.straw) }
        while kinds.count < count {
            kinds.append(.clay)
        }
        kinds.shuffle(using: &rng)

        let leftEdge = 0.17
        let rightEdge = 0.83
        let step = count > 1 ? (rightEdge - leftEdge) / Double(count - 1) : 0.0

        var stdPool = DNGift.standardGifts.shuffled(using: &rng)
        var rarePool = DNGift.rareGifts.shuffled(using: &rng)

        return (0..<count).map { idx in
            let kind = kinds[idx]
            let gift: DNGift?
            switch kind {
            case .clay:
                gift = stdPool.isEmpty ? DNGift.standardGifts[idx % DNGift.standardGifts.count] : stdPool.removeFirst()
            case .gold:
                gift = rarePool.isEmpty ? DNGift.rareGifts[idx % DNGift.rareGifts.count] : rarePool.removeFirst()
            case .straw:
                gift = nil
            }
            let baseX = leftEdge + step * Double(idx)
            let phase = Double.random(in: 0...(Double.pi * 2), using: &rng)
            let drop = Double.random(in: 0.88...1.14, using: &rng)
            return DNPotItem(
                id: UUID(),
                slotIndex: idx,
                kind: kind,
                gift: gift,
                baseX: baseX,
                swayPhase: phase,
                ropeDropFactor: drop,
                isBroken: false
            )
        }
    }

    /// Thực hiện 1 cú vung gậy tại tọa độ `strikerX` ở thời điểm `elapsed` (giây).
    static func performSwing(
        strikerX: Double,
        at elapsed: Double,
        state: inout DNMatchState
    ) -> DNSwingOutcome? {
        guard !state.isFinished else { return nil }

        let diff = state.mode.difficulty
        let pIdx = state.activePlayerIndex
        let hitRadius = diff.hitRadius
        let bullseyeRadius = hitRadius * 0.44

        // Tìm niêu chưa vỡ gần vị trí vung gậy nhất
        var closestIndex: Int? = nil
        var closestDist = Double.greatestFiniteMagnitude
        var closestPotX: Double = strikerX

        for i in state.pots.indices where !state.pots[i].isBroken {
            let potX = state.pots[i].currentX(at: elapsed, difficulty: diff)
            let dist = abs(strikerX - potX)
            if dist < closestDist {
                closestDist = dist
                closestIndex = i
                closestPotX = potX
            }
        }

        state.turnsRemaining = max(0, state.turnsRemaining - 1)
        state.players[pIdx].turnsTaken += 1

        let outcome: DNSwingOutcome

        if let hitIdx = closestIndex, closestDist <= hitRadius {
            state.pots[hitIdx].isBroken = true
            let pot = state.pots[hitIdx]

            if pot.kind == .straw {
                state.players[pIdx].currentStreak = 0
                outcome = DNSwingOutcome(
                    playerId: state.players[pIdx].id,
                    strikerX: strikerX,
                    hitPotId: pot.id,
                    hitPotX: closestPotX,
                    resultKind: .strawDummy,
                    pointsEarned: 0,
                    unlockedGift: nil,
                    newStreak: 0,
                    headline: "BỤP! NIÊU RƠM!",
                    subtitle: "Văng rơm vui quá! Thử đập niêu đất đỏ hoặc niêu vàng nhé!",
                    waveCleared: false
                )
            } else {
                let isBullseye = closestDist <= bullseyeRadius
                state.players[pIdx].currentStreak += 1
                let streak = state.players[pIdx].currentStreak
                if streak > state.players[pIdx].bestStreak {
                    state.players[pIdx].bestStreak = streak
                }
                state.players[pIdx].smashedCount += 1
                if pot.kind == .gold {
                    state.players[pIdx].goldSmashedCount += 1
                }
                if let gift = pot.gift {
                    state.players[pIdx].collectedGifts.append(gift)
                }

                let comboBonus: Int = streak >= 3 ? 10 : (streak == 2 ? 5 : 0)
                let centerBonus: Int = isBullseye ? 5 : 0
                let totalPoints = pot.kind.basePoints + comboBonus + centerBonus
                state.players[pIdx].score += totalPoints

                let headline: String
                if pot.kind == .gold {
                    headline = "NIÊU VÀNG! +\(totalPoints)"
                } else if isBullseye {
                    headline = "ĐẬP CHUẨN! +\(totalPoints)"
                } else {
                    headline = "VỠ NIÊU RỒI! +\(totalPoints)"
                }

                var subParts: [String] = []
                if let gift = pot.gift {
                    subParts.append("Nhận quà: \(gift.displayName)")
                }
                if streak >= 2 {
                    subParts.append("Chuỗi x\(streak)!")
                }
                let subtitle = subParts.joined(separator: " • ")

                let remainingRewardPots = state.pots.contains { !$0.isBroken && $0.kind.isRewardPot }
                outcome = DNSwingOutcome(
                    playerId: state.players[pIdx].id,
                    strikerX: strikerX,
                    hitPotId: pot.id,
                    hitPotX: closestPotX,
                    resultKind: isBullseye ? .bullseye(pot.kind) : .hit(pot.kind),
                    pointsEarned: totalPoints,
                    unlockedGift: pot.gift,
                    newStreak: streak,
                    headline: headline,
                    subtitle: subtitle,
                    waveCleared: !remainingRewardPots
                )
            }
        } else {
            state.players[pIdx].currentStreak = 0
            outcome = DNSwingOutcome(
                playerId: state.players[pIdx].id,
                strikerX: strikerX,
                hitPotId: nil,
                hitPotX: nil,
                resultKind: .miss,
                pointsEarned: 0,
                unlockedGift: nil,
                newStreak: 0,
                headline: "VÙ! HỤT RỒI!",
                subtitle: "Suýt trúng rồi! Canh đúng giữa niêu rồi chạm nhé!",
                waveCleared: false
            )
        }

        // Chuyển lượt nếu là chế độ 2 người và ván chưa kết thúc
        if state.players.count > 1 && !state.isFinished {
            state.activePlayerIndex = (state.activePlayerIndex + 1) % state.players.count
        }

        return outcome
    }

    /// Nạp hàng niêu mới khi tất cả niêu quà của đợt hiện tại đã vỡ sạch.
    static func advanceToNextWave(state: inout DNMatchState) {
        var rng = SystemRandomNumberGenerator()
        advanceToNextWave(state: &state, using: &rng)
    }

    static func advanceToNextWave<R: RandomNumberGenerator>(
        state: inout DNMatchState,
        using rng: inout R
    ) {
        state.waveNumber += 1
        state.pots = generateWave(difficulty: state.mode.difficulty, waveNumber: state.waveNumber, using: &rng)
    }
}
