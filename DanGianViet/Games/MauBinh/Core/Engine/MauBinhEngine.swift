import Foundation

/// Bộ máy chấm điểm chuẩn Mậu Binh (Binh Xập Xám) 4 người:
/// - So từng cặp (6 cặp trên bàn 4 người) theo đúng 3 chi: Chi Đầu (3 lá), Chi Giữa (5 lá), Chi Cuối (5 lá).
/// - Tính đầy đủ Hàng đặc biệt (Sám chi đầu +3, Cù lũ chi giữa +2, Tứ quý chi cuối +4 / chi giữa +8, Thùng phá sảnh chi cuối +5 / chi giữa +10).
/// - Tính Sập 3 chi (×2), Sập Làng (+6 chi/nhà), Binh Lủng (thua trắng 3 chi ×2) & Mậu Binh Tới Trắng.
/// - Đảm bảo tổng chi toàn bàn luôn cân bằng bằng 0 (zero-sum).
enum MauBinhEngine {

    /// Số chi ăn được khi thắng 1 chi bằng bộ bài `rank` ở vị trí `slot` (đã gồm hàng đặc biệt).
    static func winningChiValue(for rank: MBHandRank, in slot: MBChiSlot) -> Int {
        switch slot {
        case .front:
            return rank.category == .threeOfAKind ? 3 : 1
        case .middle:
            switch rank.category {
            case .straightFlush: return 10
            case .fourOfAKind: return 8
            case .fullHouse: return 2
            default: return 1
            }
        case .back:
            switch rank.category {
            case .straightFlush: return 5
            case .fourOfAKind: return 4
            default: return 1
            }
        }
    }

    /// Nhãn hàng đặc biệt (nếu chi đạt thưởng cao hơn 1 chi).
    static func specialHandLabel(for rank: MBHandRank, in slot: MBChiSlot) -> String? {
        switch slot {
        case .front:
            return rank.category == .threeOfAKind ? "Sám chi đầu (+3)" : nil
        case .middle:
            switch rank.category {
            case .straightFlush: return "TPS chi giữa (+10)"
            case .fourOfAKind: return "Tứ quý chi giữa (+8)"
            case .fullHouse: return "Cù lũ chi giữa (+2)"
            default: return nil
            }
        case .back:
            switch rank.category {
            case .straightFlush: return "TPS chi cuối (+5)"
            case .fourOfAKind: return "Tứ quý chi cuối (+4)"
            default: return nil
            }
        }
    }

    /// So bài giữa 2 người chơi `playerA` và `playerB`.
    static func comparePair(playerA: MBPlayerState, playerB: MBPlayerState) -> MBPairwiseComparison {
        let arrA = playerA.arrangement
        let arrB = playerB.arrangement

        let natA = MBHandEvaluator.detectNaturalHand(in: arrA)
        let natB = MBHandEvaluator.detectNaturalHand(in: arrB)
        let foulA = (natA == nil) && MBHandEvaluator.isBinhLung(arrA)
        let foulB = (natB == nil) && MBHandEvaluator.isBinhLung(arrB)

        // 1. Có người Mậu Binh Tới Trắng
        if natA != nil || natB != nil {
            if let a = natA, let b = natB {
                if a > b {
                    let chi = a.chiPerOpponent
                    return MBPairwiseComparison(
                        seatA: playerA.seatIndex, seatB: playerB.seatIndex,
                        frontChiForA: 0, middleChiForA: 0, backChiForA: 0,
                        totalChiForA: chi, isSweepByA: false, isSweepByB: false,
                        specialNotes: ["\(playerA.name) tới trắng \(a.vietnameseName) (+\(chi) chi)"]
                    )
                } else if b > a {
                    let chi = b.chiPerOpponent
                    return MBPairwiseComparison(
                        seatA: playerA.seatIndex, seatB: playerB.seatIndex,
                        frontChiForA: 0, middleChiForA: 0, backChiForA: 0,
                        totalChiForA: -chi, isSweepByA: false, isSweepByB: false,
                        specialNotes: ["\(playerB.name) tới trắng \(b.vietnameseName) (+\(chi) chi)"]
                    )
                } else {
                    return MBPairwiseComparison(
                        seatA: playerA.seatIndex, seatB: playerB.seatIndex,
                        frontChiForA: 0, middleChiForA: 0, backChiForA: 0,
                        totalChiForA: 0, isSweepByA: false, isSweepByB: false,
                        specialNotes: ["Hòa Tới Trắng (\(a.vietnameseName))"]
                    )
                }
            } else if let a = natA {
                let chi = max(a.chiPerOpponent, foulB ? 6 : 0)
                return MBPairwiseComparison(
                    seatA: playerA.seatIndex, seatB: playerB.seatIndex,
                    frontChiForA: 0, middleChiForA: 0, backChiForA: 0,
                    totalChiForA: chi, isSweepByA: false, isSweepByB: false,
                    specialNotes: ["\(playerA.name) tới trắng \(a.vietnameseName) (+\(chi) chi)"]
                )
            } else if let b = natB {
                let chi = max(b.chiPerOpponent, foulA ? 6 : 0)
                return MBPairwiseComparison(
                    seatA: playerA.seatIndex, seatB: playerB.seatIndex,
                    frontChiForA: 0, middleChiForA: 0, backChiForA: 0,
                    totalChiForA: -chi, isSweepByA: false, isSweepByB: false,
                    specialNotes: ["\(playerB.name) tới trắng \(b.vietnameseName) (+\(chi) chi)"]
                )
            }
        }

        let fA = MBHandEvaluator.evaluate3(arrA.front)
        let mA = MBHandEvaluator.evaluate5(arrA.middle)
        let bA = MBHandEvaluator.evaluate5(arrA.back)

        let fB = MBHandEvaluator.evaluate3(arrB.front)
        let mB = MBHandEvaluator.evaluate5(arrB.middle)
        let bB = MBHandEvaluator.evaluate5(arrB.back)

        // 2. Có người Binh Lủng (không có Tới Trắng)
        if foulA && foulB {
            return MBPairwiseComparison(
                seatA: playerA.seatIndex, seatB: playerB.seatIndex,
                frontChiForA: 0, middleChiForA: 0, backChiForA: 0,
                totalChiForA: 0, isSweepByA: false, isSweepByB: false,
                specialNotes: ["Cả 2 cùng Binh Lủng (Hòa)"]
            )
        } else if foulA {
            let fLoss = winningChiValue(for: fB, in: .front)
            let mLoss = winningChiValue(for: mB, in: .middle)
            let bLoss = winningChiValue(for: bB, in: .back)
            let total = -(fLoss + mLoss + bLoss) * 2
            return MBPairwiseComparison(
                seatA: playerA.seatIndex, seatB: playerB.seatIndex,
                frontChiForA: -fLoss, middleChiForA: -mLoss, backChiForA: -bLoss,
                totalChiForA: total, isSweepByA: false, isSweepByB: true,
                specialNotes: ["\(playerA.name) Binh Lủng (\(total) chi)"]
            )
        } else if foulB {
            let fWin = winningChiValue(for: fA, in: .front)
            let mWin = winningChiValue(for: mA, in: .middle)
            let bWin = winningChiValue(for: bA, in: .back)
            let total = (fWin + mWin + bWin) * 2
            return MBPairwiseComparison(
                seatA: playerA.seatIndex, seatB: playerB.seatIndex,
                frontChiForA: fWin, middleChiForA: mWin, backChiForA: bWin,
                totalChiForA: total, isSweepByA: true, isSweepByB: false,
                specialNotes: ["\(playerB.name) Binh Lủng (+\(total) chi)"]
            )
        }

        // 3. Cả 2 cùng hợp lệ -> so trực tiếp 3 chi
        var notes: [String] = []

        let fChi: Int = {
            if fA > fB {
                let v = winningChiValue(for: fA, in: .front)
                if v > 1 { notes.append("\(playerA.name) Sám chi đầu") }
                return v
            } else if fB > fA {
                let v = winningChiValue(for: fB, in: .front)
                if v > 1 { notes.append("\(playerB.name) Sám chi đầu") }
                return -v
            }
            return 0
        }()

        let mChi: Int = {
            if mA > mB {
                let v = winningChiValue(for: mA, in: .middle)
                if let lbl = specialHandLabel(for: mA, in: .middle) { notes.append("\(playerA.name) \(lbl)") }
                return v
            } else if mB > mA {
                let v = winningChiValue(for: mB, in: .middle)
                if let lbl = specialHandLabel(for: mB, in: .middle) { notes.append("\(playerB.name) \(lbl)") }
                return -v
            }
            return 0
        }()

        let bChi: Int = {
            if bA > bB {
                let v = winningChiValue(for: bA, in: .back)
                if let lbl = specialHandLabel(for: bA, in: .back) { notes.append("\(playerA.name) \(lbl)") }
                return v
            } else if bB > bA {
                let v = winningChiValue(for: bB, in: .back)
                if let lbl = specialHandLabel(for: bB, in: .back) { notes.append("\(playerB.name) \(lbl)") }
                return -v
            }
            return 0
        }()

        let baseSum = fChi + mChi + bChi
        let sweepA = (fChi > 0 && mChi > 0 && bChi > 0)
        let sweepB = (fChi < 0 && mChi < 0 && bChi < 0)

        let total: Int
        if sweepA {
            total = baseSum * 2
            notes.append("\(playerA.name) Sập 3 chi \(playerB.name) (×2)")
        } else if sweepB {
            total = baseSum * 2
            notes.append("\(playerB.name) Sập 3 chi \(playerA.name) (×2)")
        } else {
            total = baseSum
        }

        return MBPairwiseComparison(
            seatA: playerA.seatIndex,
            seatB: playerB.seatIndex,
            frontChiForA: fChi,
            middleChiForA: mChi,
            backChiForA: bChi,
            totalChiForA: total,
            isSweepByA: sweepA,
            isSweepByB: sweepB,
            specialNotes: notes
        )
    }

    /// Tổng kết toàn bộ ván chơi 4 người (tính 6 cặp, kiểm tra Sập Làng & quy đổi sang điểm vui k).
    static func settleRound(roundNumber: Int, players: [MBPlayerState]) -> MBRoundSettlement {
        let count = players.count
        var pairwise: [MBPairwiseComparison] = []
        pairwise.reserveCapacity(6)

        var frontNet = Array(repeating: 0, count: count)
        var middleNet = Array(repeating: 0, count: count)
        var backNet = Array(repeating: 0, count: count)
        var totalNet = Array(repeating: 0, count: count)
        var sweptCount = Array(repeating: 0, count: count)

        for i in 0..<count {
            for j in (i + 1)..<count {
                let cmp = comparePair(playerA: players[i], playerB: players[j])
                pairwise.append(cmp)

                frontNet[i] += cmp.frontChiForA
                frontNet[j] -= cmp.frontChiForA

                middleNet[i] += cmp.middleChiForA
                middleNet[j] -= cmp.middleChiForA

                backNet[i] += cmp.backChiForA
                backNet[j] -= cmp.backChiForA

                totalNet[i] += cmp.totalChiForA
                totalNet[j] -= cmp.totalChiForA

                if cmp.isSweepByA { sweptCount[i] += 1 }
                if cmp.isSweepByB { sweptCount[j] += 1 }
            }
        }

        // Kiểm tra Sập Làng (1 nhà thắng sạch cả 3 chi trước tất cả 3 nhà còn lại, không ai Tới Trắng cản)
        let nats = players.map { MBHandEvaluator.detectNaturalHand(in: $0.arrangement) }
        let fouls = players.indices.map { i in (nats[i] == nil) && MBHandEvaluator.isBinhLung(players[i].arrangement) }
        var sapLangSeat: Int? = nil

        if count == 4 {
            for i in 0..<count where nats[i] == nil && !fouls[i] && sweptCount[i] == 3 {
                sapLangSeat = i
                // Thưởng Sập Làng: mỗi đối thủ trả thêm +6 chi (cân bằng zero-sum toàn bàn)
                let sapLangExtraPerOpponent = 6
                for j in 0..<count where j != i {
                    totalNet[i] += sapLangExtraPerOpponent
                    totalNet[j] -= sapLangExtraPerOpponent
                }
                break
            }
        }

        var summaries: [MBPlayerRoundSummary] = []
        for i in 0..<count {
            let p = players[i]
            let fRank = MBHandEvaluator.evaluate3(p.arrangement.front)
            let mRank = MBHandEvaluator.evaluate5(p.arrangement.middle)
            let bRank = MBHandEvaluator.evaluate5(p.arrangement.back)
            let nat = nats[i]
            let isFoul = fouls[i]
            let isSapLang = (sapLangSeat == i)

            let chiSum = frontNet[i] + middleNet[i] + backNet[i]
            let bonusNet = totalNet[i] - chiSum

            var highlights: [String] = []
            if let nat {
                highlights.append("Tới trắng: \(nat.vietnameseName)")
            } else if isFoul {
                highlights.append("Binh Lủng (phạt ×2)")
            } else {
                if isSapLang {
                    highlights.append("SẬP LÀNG (+18 chi thưởng)")
                } else if sweptCount[i] > 0 {
                    highlights.append("Sập 3 chi \(sweptCount[i]) nhà")
                }
                if let lbl = specialHandLabel(for: fRank, in: .front) { highlights.append(lbl) }
                if let lbl = specialHandLabel(for: mRank, in: .middle) { highlights.append(lbl) }
                if let lbl = specialHandLabel(for: bRank, in: .back) { highlights.append(lbl) }
            }

            summaries.append(
                MBPlayerRoundSummary(
                    seatIndex: p.seatIndex,
                    name: p.name,
                    arrangement: p.arrangement,
                    frontRank: fRank,
                    middleRank: mRank,
                    backRank: bRank,
                    isBinhLung: isFoul,
                    naturalHand: nat,
                    frontChiNet: frontNet[i],
                    middleChiNet: middleNet[i],
                    backChiNet: backNet[i],
                    bonusChiNet: bonusNet,
                    totalChiNet: totalNet[i],
                    scoreDeltaK: totalNet[i] * MBRoundSettlement.kPerChi,
                    isSapLang: isSapLang,
                    sweptCount: sweptCount[i],
                    highlights: highlights
                )
            )
        }

        let sortedEntries = summaries.sorted {
            if $0.totalChiNet != $1.totalChiNet { return $0.totalChiNet > $1.totalChiNet }
            return $0.seatIndex < $1.seatIndex
        }
        let topWinner = sortedEntries.first?.seatIndex ?? 0

        return MBRoundSettlement(
            roundNumber: roundNumber,
            entries: sortedEntries,
            pairwiseResults: pairwise,
            hasAnyNaturalWin: nats.contains(where: { $0 != nil }),
            sapLangSeatIndex: sapLangSeat,
            topWinnerSeatIndex: topWinner
        )
    }

    /// Chia đều 52 lá bài thành 4 phần (mỗi người 13 lá) đã xáo ngẫu nhiên.
    static func dealFourHands(using rng: inout some RandomNumberGenerator) -> [[MBCard]] {
        var deck = MBCard.standardDeck
        deck.shuffle(using: &rng)
        return [
            Array(deck[0..<13]),
            Array(deck[13..<26]),
            Array(deck[26..<39]),
            Array(deck[39..<52])
        ]
    }
}
