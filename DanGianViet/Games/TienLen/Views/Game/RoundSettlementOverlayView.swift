import SwiftUI

/// Bảng tổng kết sắc phong cuối ván hiển thị đầy đủ Nhất – Nhì – Ba – Bét, tiền chặt heo, úng heo/hàng & cóng.
struct RoundSettlementOverlayView: View {
    let settlement: RoundSettlement
    let players: [PlayerState]
    let onNextRound: () -> Void
    let onReturnHome: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.65)
                .ignoresSafeArea()

            VStack(spacing: 12) {
                // Tiêu đề sắc phong
                VStack(spacing: 4) {
                    HStack(spacing: 8) {
                        Image(systemName: "trophy.fill")
                            .font(.system(size: 20, weight: .bold))
                            .foregroundStyle(FolkTheme.lacquerRed)
                        Text(headerTitle)
                            .font(.system(size: 21, weight: .black, design: .serif))
                            .foregroundStyle(FolkTheme.lacquerRed)
                            .multilineTextAlignment(.center)
                    }
                    if let reason = settlement.instantWinReason {
                        Text(reason.title)
                            .font(.system(size: 13, weight: .black, design: .serif))
                            .foregroundStyle(FolkTheme.brightGold)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(FolkTheme.lacquerRed))
                    }
                }

                // Bảng chi tiết 4 người chơi
                VStack(spacing: 6) {
                    ForEach(settlement.entries) { entry in
                        let currentScore = players.first(where: { $0.seatIndex == entry.seatIndex })?.scoreK ?? 500
                        HStack(spacing: 10) {
                            Text(entry.rankLabel)
                                .font(.system(size: 11, weight: .black, design: .serif))
                                .foregroundStyle(entry.finishRank == 1 ? FolkTheme.brightGold : FolkTheme.parchment)
                                .frame(width: 48)
                                .padding(.vertical, 4)
                                .background(
                                    Capsule()
                                        .fill(entry.finishRank == 1 ? FolkTheme.lacquerRed : FolkTheme.darkWood.opacity(0.85))
                                )

                            VStack(alignment: .leading, spacing: 2) {
                                HStack(spacing: 6) {
                                    Text(entry.name)
                                        .font(.system(size: 14, weight: .bold))
                                        .foregroundStyle(FolkTheme.inkBrown)
                                    if entry.isCong {
                                        Text("CÓNG!")
                                            .font(.system(size: 9.5, weight: .black))
                                            .foregroundStyle(.white)
                                            .padding(.horizontal, 5)
                                            .padding(.vertical, 1.5)
                                            .background(Capsule().fill(FolkTheme.lacquerRed))
                                    }
                                }

                                Text(detailLine(for: entry))
                                    .font(.system(size: 10.5, weight: .medium))
                                    .foregroundStyle(FolkTheme.subtleInk)
                                    .lineLimit(2)
                            }

                            Spacer()

                            VStack(alignment: .trailing, spacing: 1) {
                                Text(signedK(entry.totalDeltaK))
                                    .font(.system(size: 15, weight: .black, design: .rounded))
                                    .foregroundStyle(entry.totalDeltaK >= 0 ? FolkTheme.jadeGreen : FolkTheme.lacquerRed)
                                Text("Tổng: \(currentScore)k")
                                    .font(.system(size: 10.5, weight: .semibold))
                                    .foregroundStyle(FolkTheme.subtleInk)
                            }
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(
                            RoundedRectangle(cornerRadius: 11, style: .continuous)
                                .fill(entry.seatIndex == 0 ? FolkTheme.warmGold.opacity(0.22) : Color.white.opacity(0.55))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                                        .strokeBorder(FolkTheme.warmGold.opacity(0.45), lineWidth: 1)
                                )
                        )
                    }
                }

                // Tóm tắt các pha chặt trong ván (nếu có)
                if !settlement.chopEvents.isEmpty {
                    HStack(spacing: 6) {
                        Image(systemName: "bolt.fill")
                            .foregroundStyle(FolkTheme.lacquerRed)
                            .font(.system(size: 11))
                        Text(settlement.chopEvents.map(\.summary).joined(separator: " • "))
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(FolkTheme.inkBrown)
                            .lineLimit(2)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(FolkTheme.lacquerRed.opacity(0.10))
                    )
                }

                // Nút Ván tiếp theo & Về Menu
                HStack(spacing: 12) {
                    Button {
                        TLSoundManager.shared.play(.uiTap, volume: 0.65)
                        TLHapticManager.shared.tap()
                        onReturnHome()
                    } label: {
                        Text("Về Menu")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(FolkTheme.parchment)
                            .frame(minWidth: 125)
                            .padding(.vertical, 10)
                    }
                    .buttonStyle(FolkActionButtonStyle(variant: .secondaryWood))

                    Button {
                        TLSoundManager.shared.play(.uiTap, volume: 0.72)
                        TLHapticManager.shared.tap()
                        onNextRound()
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "play.fill")
                            Text("Ván \(settlement.roundNumber + 1)")
                        }
                        .font(.system(size: 15, weight: .bold, design: .serif))
                        .foregroundStyle(FolkTheme.brightGold)
                        .frame(minWidth: 170)
                        .padding(.vertical, 10)
                    }
                    .buttonStyle(FolkActionButtonStyle(variant: .primaryRed))
                }
                .padding(.top, 2)
            }
            .padding(.horizontal, 22)
            .padding(.vertical, 18)
            .frame(maxWidth: 540)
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
            .padding(.horizontal, 20)
        }
    }

    private var headerTitle: String {
        let winner = players.first(where: { $0.seatIndex == settlement.winnerSeatIndex })?.name ?? "Người chơi"
        return "Tổng Kết Ván \(settlement.roundNumber) • \(winner) Nhất!"
    }

    private func detailLine(for entry: PlayerRoundSummary) -> String {
        var parts: [String] = ["Hạng \(signedK(entry.rankDeltaK))"]
        if entry.chopDeltaK != 0 {
            parts.append("Chặt \(signedK(entry.chopDeltaK))")
        }
        if entry.ungDeltaK != 0 {
            if !entry.ungNotes.isEmpty {
                parts.append(entry.ungNotes.joined(separator: ", "))
            } else {
                parts.append("Ăn úng \(signedK(entry.ungDeltaK))")
            }
        }
        if entry.congDeltaK != 0 {
            parts.append("Cóng \(signedK(entry.congDeltaK))")
        }
        return parts.joined(separator: " • ")
    }

    private func signedK(_ value: Int) -> String {
        value >= 0 ? "+\(value)k" : "\(value)k"
    }
}
