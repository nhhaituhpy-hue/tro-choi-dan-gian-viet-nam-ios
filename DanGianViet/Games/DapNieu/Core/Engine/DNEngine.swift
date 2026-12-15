import Foundation

/// Lõi luật chơi Đập Niêu Đất Hội Làng (100% thuần túy, xác định, dễ kiểm thử XCTest):
/// - Tất cả niêu đất giống hệt nhau bên ngoài; chỉ vỡ ra mới biết bên trong là Quà Thường (+10), Kho Báu Vàng (+25) hay Niêu Rơm (0đ).
/// - Hình thức Theo Mạng: 3 mạng (mỗi lần đánh hụt mất 1 mạng), đập trúng liên tiếp 10 cái tự hồi +1 mạng (tối đa 3)!
/// - Hình thức 1 Phút: Đập hụt thoải mái trong 60 giây, hết giờ tổng kết điểm!
enum DNEngine {
    static let strikerMinX: Double = 0.08
    static let strikerMaxX: Double = 0.92

    static func newMatch(mode: DNGameMode) -> DNMatchState {
        var rng = SystemRandomNumberGenerator()
        return newMatch(mode: mode, using: &rng)
    }

    static func newMatch<R: RandomNumberGenerator>(
        mode: DNGameMode,
        using rng: inout R
    ) -> DNMatchState {
        let initialLives = DNPlayRule.maxLives
        let players: [DNPlayerScore]

        switch mode {
        case .solo(_, _, let rawName):
            let name = rawName.trimmingCharacters(in: .whitespacesAndNewlines)
            players = [
                DNPlayerScore(
                    id: 0,
                    name: name.isEmpty ? "Bé" : name,
                    score: 0,
                    lives: initialLives,
                    smashedCount: 0,
                    missedCount: 0,
                    goldSmashedCount: 0,
                    currentStreak: 0,
                    bestStreak: 0,
                    collectedGifts: [],
                    turnsTaken: 0,
                    hasFinishedTimedRound: false
                )
            ]
        case .twoPlayers(_, _, let raw1, let raw2):
            let n1 = raw1.trimmingCharacters(in: .whitespacesAndNewlines)
            let n2 = raw2.trimmingCharacters(in: .whitespacesAndNewlines)
            players = [
                DNPlayerScore(
                    id: 0,
                    name: n1.isEmpty ? "Bé" : n1,
                    score: 0,
                    lives: initialLives,
                    smashedCount: 0,
                    missedCount: 0,
                    goldSmashedCount: 0,
                    currentStreak: 0,
                    bestStreak: 0,
                    collectedGifts: [],
                    turnsTaken: 0,
                    hasFinishedTimedRound: false
                ),
                DNPlayerScore(
                    id: 1,
                    name: n2.isEmpty ? "Ba / Mẹ" : n2,
                    score: 0,
                    lives: initialLives,
                    smashedCount: 0,
                    missedCount: 0,
                    goldSmashedCount: 0,
                    currentStreak: 0,
                    bestStreak: 0,
                    collectedGifts: [],
                    turnsTaken: 0,
                    hasFinishedTimedRound: false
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
            timeRemainingSeconds: DNPlayRule.timedDurationSeconds,
            awaitingSecondPlayerStart: false,
            isFinished: false
        )
    }

    /// Sinh 1 đợt niêu bí mật mới (bên ngoài tất cả niêu đều đồng nhất màu đất nung!).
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

    /// Thực hiện 1 cú vung gậy tre tại tọa độ `strikerX` ở thời điểm `elapsed` (giây).
    static func performSwing(
        strikerX: Double,
        at elapsed: Double,
        state: inout DNMatchState
    ) -> DNSwingOutcome? {
        guard !state.isFinished, !state.awaitingSecondPlayerStart else { return nil }

        let diff = state.mode.difficulty
        let rule = state.mode.playRule
        let pIdx = state.activePlayerIndex
        let hitRadius = diff.hitRadius
        let bullseyeRadius = hitRadius * 0.44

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

        state.players[pIdx].turnsTaken += 1

        let outcome: DNSwingOutcome

        if let hitIdx = closestIndex, closestDist <= hitRadius {
            state.pots[hitIdx].isBroken = true
            let pot = state.pots[hitIdx]

            // Đập trúng niêu (kể cả niêu rơm bí mật đều tính là đập trúng niêu, không bị phạt mất mạng!)
            state.players[pIdx].currentStreak += 1
            let streak = state.players[pIdx].currentStreak
            if streak > state.players[pIdx].bestStreak {
                state.players[pIdx].bestStreak = streak
            }

            // Kiểm tra mốc thưởng chuỗi 10:
            // - Chế độ Theo Mạng: hồi +1 mạng (hoặc +20đ nếu đã đầy 3 mạng)
            // - Chế độ 1 Phút: cộng dồn thêm +10 giây!
            var healedLife = false
            var streakTenBonus = 0
            var bonusSecondsAdded: Double = 0
            if streak > 0 && (streak % DNPlayRule.healStreakStep == 0) {
                if rule == .lives {
                    if state.players[pIdx].lives < DNPlayRule.maxLives {
                        state.players[pIdx].lives += 1
                        healedLife = true
                    } else {
                        streakTenBonus = 20
                    }
                } else if rule == .timed60s {
                    bonusSecondsAdded = DNPlayRule.timedBonusSeconds
                    state.timeRemainingSeconds += bonusSecondsAdded
                }
            }

            let remainingUnbroken = state.pots.contains { !$0.isBroken }

            if pot.kind == .straw {
                let headline: String
                let subtitle: String
                if healedLife {
                    headline = "NIÊU RƠM • HỒI +1 ❤️!"
                    subtitle = "Trúng \(streak) niêu liên tiếp — tự hồi thêm 1 mạng!"
                } else if bonusSecondsAdded > 0 {
                    headline = "NIÊU RƠM • +10 GIÂY!"
                    subtitle = "Trúng \(streak) niêu liên tiếp — cộng thêm +10 giây!"
                } else {
                    headline = "BỤP! NIÊU RƠM!"
                    subtitle = "Bên trong toàn rơm thôi! Không mất mạng đâu, đập tiếp nhé!"
                }
                outcome = DNSwingOutcome(
                    playerId: state.players[pIdx].id,
                    strikerX: strikerX,
                    hitPotId: pot.id,
                    hitPotX: closestPotX,
                    resultKind: .strawDummy,
                    pointsEarned: streakTenBonus,
                    unlockedGift: nil,
                    newStreak: streak,
                    lostLife: false,
                    healedLife: healedLife,
                    bonusSecondsAdded: bonusSecondsAdded,
                    headline: headline,
                    subtitle: subtitle,
                    waveCleared: !remainingUnbroken
                )
                state.players[pIdx].score += streakTenBonus
            } else {
                let isBullseye = closestDist <= bullseyeRadius
                state.players[pIdx].smashedCount += 1
                if pot.kind == .gold {
                    state.players[pIdx].goldSmashedCount += 1
                }
                if let gift = pot.gift {
                    state.players[pIdx].collectedGifts.append(gift)
                }

                let comboBonus: Int = streak >= 3 ? 10 : (streak == 2 ? 5 : 0)
                let centerBonus: Int = isBullseye ? 5 : 0
                let totalPoints = pot.kind.basePoints + comboBonus + centerBonus + streakTenBonus
                state.players[pIdx].score += totalPoints

                let headline: String
                if healedLife {
                    headline = "HỒI +1 ❤️! +\(totalPoints)"
                } else if bonusSecondsAdded > 0 {
                    headline = "CỘNG +10 GIÂY! +\(totalPoints)"
                } else if pot.kind == .gold {
                    headline = "KHO BÁU VÀNG! +\(totalPoints)"
                } else if isBullseye {
                    headline = "ĐẬP CHUẨN! +\(totalPoints)"
                } else {
                    headline = "VỠ NIÊU! +\(totalPoints)"
                }

                var subParts: [String] = []
                if healedLife {
                    subParts.append("Trúng \(streak) cái liên tiếp — hồi 1 mạng!")
                } else if bonusSecondsAdded > 0 {
                    subParts.append("Trúng \(streak) cái liên tiếp — cộng dồn +10 giây!")
                } else if streakTenBonus > 0 {
                    subParts.append("Chuỗi \(streak) siêu đỉnh (+20đ)!")
                }
                if let gift = pot.gift {
                    subParts.append("Quà: \(gift.displayName)")
                }
                if streak >= 2 && !healedLife && bonusSecondsAdded == 0 && streakTenBonus == 0 {
                    subParts.append("Chuỗi x\(streak)")
                }

                outcome = DNSwingOutcome(
                    playerId: state.players[pIdx].id,
                    strikerX: strikerX,
                    hitPotId: pot.id,
                    hitPotX: closestPotX,
                    resultKind: isBullseye ? .bullseye(pot.kind) : .hit(pot.kind),
                    pointsEarned: totalPoints,
                    unlockedGift: pot.gift,
                    newStreak: streak,
                    lostLife: false,
                    healedLife: healedLife,
                    bonusSecondsAdded: bonusSecondsAdded,
                    headline: headline,
                    subtitle: subParts.joined(separator: " • "),
                    waveCleared: !remainingUnbroken
                )
            }
        } else {
            // Đánh hụt!
            state.players[pIdx].currentStreak = 0
            state.players[pIdx].missedCount += 1

            var lostLife = false
            if rule == .lives {
                state.players[pIdx].lives = max(0, state.players[pIdx].lives - 1)
                lostLife = true
            }

            let leftLives = state.players[pIdx].lives
            let headline = lostLife ? "HỤT RỒI! -1 ❤️" : "VÙ! HỤT RỒI!"
            let subtitle: String
            if lostLife {
                subtitle = leftLives > 0
                    ? "Còn \(leftLives) mạng — đập trúng 10 niêu liên tiếp sẽ hồi 1 mạng!"
                    : "\(state.players[pIdx].name) đã hết cả 3 mạng!"
            } else {
                subtitle = "Hụt thoải mái! Nhanh tay đập tiếp trước khi hết 1 phút!"
            }

            outcome = DNSwingOutcome(
                playerId: state.players[pIdx].id,
                strikerX: strikerX,
                hitPotId: nil,
                hitPotX: nil,
                resultKind: .miss,
                pointsEarned: 0,
                unlockedGift: nil,
                newStreak: 0,
                lostLife: lostLife,
                healedLife: false,
                bonusSecondsAdded: 0,
                headline: headline,
                subtitle: subtitle,
                waveCleared: false
            )
        }

        // Cập nhật lượt & điều kiện kết thúc theo hình thức chơi
        if rule == .lives {
            let aliveIndices = state.players.indices.filter { state.players[$0].lives > 0 }
            if aliveIndices.isEmpty {
                state.isFinished = true
            } else if state.players.count > 1 {
                // Chuyển sang người chơi còn mạng tiếp theo
                let nextIdx = (pIdx + 1) % state.players.count
                if state.players[nextIdx].lives > 0 {
                    state.activePlayerIndex = nextIdx
                } else {
                    state.activePlayerIndex = aliveIndices[0]
                }
            }
        }

        return outcome
    }

    /// Kết thúc đồng hồ 60 giây cho lượt người chơi hiện tại (trong chế độ 1 Phút).
    static func completeTimedRound(state: inout DNMatchState) {
        guard state.mode.playRule == .timed60s, !state.isFinished else { return }
        let pIdx = state.activePlayerIndex
        state.players[pIdx].hasFinishedTimedRound = true
        state.timeRemainingSeconds = 0

        if state.players.count > 1 && pIdx == 0 {
            // Chuyển sang màn hình chuẩn bị cho lượt 60 giây của Người 2
            state.awaitingSecondPlayerStart = true
        } else {
            state.isFinished = true
        }
    }

    /// Bắt đầu lượt 60 giây của Người 2 (trong chế độ 2 Người + 1 Phút).
    static func startSecondPlayerTimedRound(state: inout DNMatchState) {
        var rng = SystemRandomNumberGenerator()
        startSecondPlayerTimedRound(state: &state, using: &rng)
    }

    static func startSecondPlayerTimedRound<R: RandomNumberGenerator>(
        state: inout DNMatchState,
        using rng: inout R
    ) {
        guard state.mode.playRule == .timed60s, state.players.count > 1 else { return }
        state.activePlayerIndex = 1
        state.awaitingSecondPlayerStart = false
        state.timeRemainingSeconds = DNPlayRule.timedDurationSeconds
        state.waveNumber = 1
        state.pots = generateWave(difficulty: state.mode.difficulty, waveNumber: 1, using: &rng)
    }

    /// Nạp đợt niêu đất mới khi đợt hiện tại đã vỡ sạch.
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
