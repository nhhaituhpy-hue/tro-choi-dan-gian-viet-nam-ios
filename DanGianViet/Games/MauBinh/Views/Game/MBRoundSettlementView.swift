import SwiftUI

/// Bảng tổng kết sắc phong cuối ván Mậu Binh: hiển thị 3 chi, thưởng hàng / sập 3 chi / sập làng / tới trắng / binh lủng,
/// tổng chi & quy đổi điểm vui (1 chi = 5k), cùng nút Xem lại bài trên bàn.
struct MBRoundSettlementView: View {
    let settlement: MBRoundSettlement
    let players: [MBPlayerState]
    let onInspectTable: () -> Void
    let onNextRound: () -> Void
    let onReturnHome: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.66)
                .ignoresSafeArea()

            VStack(spacing: 10) {
                // Tiêu đề sắc phong
                VStack(spacing: 4) {
                    HStack(spacing: 8) {
                        Image(systemName: settlement.sapLangSeatIndex != nil ? "crown.fill" : "trophy.fill")
                            .font(.system(size: 19, weight: .bold))
                            .foregroundStyle(FolkTheme.lacquerRed)
                        Text(headerTitle)
                            .font(.system(size: 20, weight: .black, design: .serif))
                            .foregroundStyle(FolkTheme.lacquerRed)
                            .multilineTextAlignment(.center)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }

                    if let sapIdx = settlement.sapLangSeatIndex,
                       let winner = players.first(where: { $0.seatIndex == sapIdx }) {
                        Text("👑 \(winner.name.uppercased()) SẬP LÀNG! THẮNG TRẮNG CẢ 3 NHÀ!")
                            .font(.system(size: 11.5, weight: .black, design: .serif))
                            .foregroundStyle(FolkTheme.brightGold)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 3.5)
                            .background(Capsule().fill(FolkTheme.lacquerRed))
                    } else if settlement.hasAnyNaturalWin {
                        let names = settlement.entries.compactMap { e -> String? in
                            guard let nat = e.naturalHand else { return nil }
                            return "\(e.name): \(nat.vietnameseName)"
                        }.joined(separator: " • ")
                        Text("✨ MẬU BINH TỚI TRẮNG • \(names)")
                            .font(.system(size: 11.5, weight: .black, design: .serif))
                            .foregroundStyle(FolkTheme.brightGold)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 3.5)
                            .background(Capsule().fill(FolkTheme.lacquerRed))
                    }
                }

                // Danh sách 4 người chơi
                VStack(spacing: 5.5) {
                    ForEach(Array(settlement.entries.enumerated()), id: \.element.id) { idx, entry in
                        let currentScore = players.first(where: { $0.seatIndex == entry.seatIndex })?.scoreK ?? 500
                        HStack(spacing: 9) {
                            Text("#\(idx + 1)")
                                .font(.system(size: 12, weight: .black, design: .rounded))
                                .foregroundStyle(idx == 0 ? FolkTheme.brightGold : FolkTheme.parchment)
                                .frame(width: 34)
                                .padding(.vertical, 4)
                                .background(
                                    Capsule()
                                        .fill(idx == 0 ? FolkTheme.lacquerRed : FolkTheme.darkWood.opacity(0.85))
                                )

                            VStack(alignment: .leading, spacing: 2) {
                                HStack(spacing: 5) {
                                    Text(entry.name)
                                        .font(.system(size: 13.5, weight: .bold))
                                        .foregroundStyle(FolkTheme.inkBrown)

                                    if entry.isSapLang {
                                        tagPill("SẬP LÀNG", color: FolkTheme.lacquerRed)
                                    } else if let nat = entry.naturalHand {
                                        tagPill(nat.vietnameseName.uppercased(), color: FolkTheme.lacquerRed)
                                    } else if entry.isBinhLung {
                                        tagPill("BINH LỦNG", color: Color(red: 0.55, green: 0.14, blue: 0.14))
                                    } else if entry.sweptCount > 0 {
                                        tagPill("Sập \(entry.sweptCount) nhà", color: FolkTheme.jadeGreen)
                                    }
                                }

                                Text(detailLine(for: entry))
                                    .font(.system(size: 10.5, weight: .medium))
                                    .foregroundStyle(FolkTheme.subtleInk)
                                    .lineLimit(2)
                            }

                            Spacer(minLength: 6)

                            VStack(alignment: .trailing, spacing: 1) {
                                Text("\(signed(entry.totalChiNet)) chi (\(signedK(entry.scoreDeltaK)))")
                                    .font(.system(size: 13.5, weight: .black, design: .rounded))
                                    .foregroundStyle(entry.totalChiNet >= 0 ? FolkTheme.jadeGreen : FolkTheme.lacquerRed)
                                Text("Tổng: \(currentScore)k")
                                    .font(.system(size: 10.5, weight: .semibold))
                                    .foregroundStyle(FolkTheme.subtleInk)
                            }
                        }
                        .padding(.horizontal, 11)
                        .padding(.vertical, 6.5)
                        .background(
                            RoundedRectangle(cornerRadius: 11, style: .continuous)
                                .fill(entry.seatIndex == 0 ? FolkTheme.warmGold.opacity(0.24) : Color.white.opacity(0.55))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                                        .strokeBorder(entry.seatIndex == 0 ? FolkTheme.warmGold : FolkTheme.warmGold.opacity(0.45), lineWidth: entry.seatIndex == 0 ? 1.5 : 1)
                                )
                        )
                    }
                }

                // Hàng nút hành động
                HStack(spacing: 10) {
                    Button {
                        MBSoundManager.shared.play(.uiTap, volume: 0.65)
                        MBHapticManager.shared.tap()
                        onReturnHome()
                    } label: {
                        Text("Về Menu")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(FolkTheme.parchment)
                            .frame(minWidth: 96)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 9)
                    }
                    .buttonStyle(FolkActionButtonStyle(variant: .secondaryWood))

                    Button {
                        MBSoundManager.shared.play(.uiTap, volume: 0.65)
                        MBHapticManager.shared.tap()
                        onInspectTable()
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "eye.fill")
                            Text("Xem lại bài")
                        }
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(FolkTheme.parchment)
                        .frame(minWidth: 112)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 9)
                    }
                    .buttonStyle(FolkActionButtonStyle(variant: .jadeAccent))

                    Button {
                        MBSoundManager.shared.play(.uiTap, volume: 0.72)
                        MBHapticManager.shared.tap()
                        onNextRound()
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "play.fill")
                            Text("Ván \(settlement.roundNumber + 1)")
                        }
                        .font(.system(size: 14.5, weight: .bold, design: .serif))
                        .foregroundStyle(FolkTheme.brightGold)
                        .frame(minWidth: 138)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 9)
                    }
                    .buttonStyle(FolkActionButtonStyle(variant: .primaryRed))
                }
                .padding(.top, 2)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
            .frame(maxWidth: 580)
            .background(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(FolkTheme.parchmentGradient)
                    .overlay(
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .strokeBorder(FolkTheme.goldBorderGradient, lineWidth: 3)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .strokeBorder(FolkTheme.lacquerRed.opacity(0.3), lineWidth: 1.1)
                            .padding(6)
                    )
                    .shadow(color: Color.black.opacity(0.6), radius: 22, y: 10)
            )
            .padding(.horizontal, 18)
        }
    }

    private var headerTitle: String {
        let winner = players.first(where: { $0.seatIndex == settlement.topWinnerSeatIndex })?.name ?? "Người chơi"
        return "Tổng Kết Ván \(settlement.roundNumber) • \(winner) Dẫn Đầu!"
    }

    private func tagPill(_ text: String, color: Color) -> some View {
        Text(text)
            .font(.system(size: 9, weight: .black))
            .foregroundStyle(FolkTheme.brightGold)
            .padding(.horizontal, 6)
            .padding(.vertical, 1.5)
            .background(Capsule().fill(color))
    }

    private func detailLine(for entry: MBPlayerRoundSummary) -> String {
        if let nat = entry.naturalHand {
            return "Ăn trắng \(nat.vietnameseName) (+\(nat.chiPerOpponent) chi/nhà)"
        }
        if entry.isBinhLung {
            return "Chi 1: \(entry.frontRank.displayName) • Chi 2: \(entry.middleRank.displayName) • Chi 3: \(entry.backRank.displayName)"
        }
        var parts: [String] = [
            "Chi 1 (\(entry.frontRank.displayName)): \(signed(entry.frontChiNet))",
            "Chi 2 (\(entry.middleRank.displayName)): \(signed(entry.middleChiNet))",
            "Chi 3 (\(entry.backRank.displayName)): \(signed(entry.backChiNet))"
        ]
        if entry.bonusChiNet != 0 {
            parts.append("Thưởng/Phạt: \(signed(entry.bonusChiNet))")
        }
        return parts.joined(separator: " • ")
    }

    private func signed(_ value: Int) -> String {
        value > 0 ? "+\(value)" : "\(value)"
    }

    private func signedK(_ value: Int) -> String {
        value >= 0 ? "+\(value)k" : "\(value)k"
    }
}
