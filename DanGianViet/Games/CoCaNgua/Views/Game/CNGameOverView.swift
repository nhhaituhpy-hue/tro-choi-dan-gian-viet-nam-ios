import SwiftUI

/// Bảng tổng kết chiến thắng ván Cờ Cá Ngựa phong cách sắc phong sơn mài.
struct CNGameOverView: View {
    let winnerColor: CNPlayerColor
    let boardState: CNBoardState
    let rules: CNRules
    let onPlayAgain: () -> Void
    let onExitToMenu: () -> Void

    var body: some View {
        let winnerPlayer = boardState.players.first { $0.color == winnerColor }
        let sortedStandings = boardState.players.sorted { a, b in
            if a.color == winnerColor { return true }
            if b.color == winnerColor { return false }
            let fa = boardState.finishedCount(for: a.color, rules: rules)
            let fb = boardState.finishedCount(for: b.color, rules: rules)
            if fa != fb { return fa > fb }
            return boardState.kickCounts[a.color, default: 0] > boardState.kickCounts[b.color, default: 0]
        }

        ZStack {
            Color.black.opacity(0.65)
                .ignoresSafeArea()

            VStack(spacing: 14) {
                HStack(spacing: 10) {
                    Image(systemName: "crown.fill")
                        .font(.system(size: 26, weight: .black))
                        .foregroundStyle(FolkTheme.warmGold)
                    CNMiniHorseIcon(color: winnerColor, size: 36)
                    Image(systemName: "crown.fill")
                        .font(.system(size: 26, weight: .black))
                        .foregroundStyle(FolkTheme.warmGold)
                }

                Text("CHIẾN THẮNG RỰC RỠ!")
                    .font(.system(size: 23, weight: .black, design: .serif))
                    .foregroundStyle(FolkTheme.lacquerRed)

                Text("\(winnerPlayer?.name ?? winnerColor.displayName) đã đưa đủ 4 ngựa về đích!")
                    .font(.system(size: 14.5, weight: .bold))
                    .foregroundStyle(FolkTheme.inkBrown)
                    .multilineTextAlignment(.center)

                VStack(spacing: 6) {
                    ForEach(Array(sortedStandings.enumerated()), id: \.element.id) { idx, p in
                        let done = boardState.finishedCount(for: p.color, rules: rules)
                        let kicks = boardState.kickCounts[p.color, default: 0]
                        HStack(spacing: 10) {
                            Text("#\(idx + 1)")
                                .font(.system(size: 13, weight: .black, design: .serif))
                                .foregroundStyle(idx == 0 ? FolkTheme.lacquerRed : FolkTheme.subtleInk)
                                .frame(width: 26)
                            CNMiniHorseIcon(color: p.color, size: 22)
                            Text(p.name)
                                .font(.system(size: 13.5, weight: .bold))
                                .foregroundStyle(FolkTheme.inkBrown)
                            Spacer()
                            Text("Về chuồng: \(done)/4")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(FolkTheme.subtleInk)
                            Text("• Đá: \(kicks)")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(FolkTheme.lacquerRed)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(idx == 0 ? FolkTheme.warmGold.opacity(0.24) : Color.white.opacity(0.45))
                        )
                    }
                }
                .padding(.vertical, 4)

                HStack(spacing: 12) {
                    Button {
                        CNSoundManager.shared.play(.uiTap, volume: 0.5)
                        onExitToMenu()
                    } label: {
                        Text("Về Sảnh")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(FolkTheme.parchment)
                            .frame(minWidth: 120)
                            .padding(.vertical, 10)
                    }
                    .buttonStyle(FolkActionButtonStyle(variant: .secondaryWood))

                    Button {
                        CNSoundManager.shared.play(.uiTap, volume: 0.5)
                        onPlayAgain()
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "arrow.counterclockwise")
                            Text("Chơi Ván Mới")
                        }
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(FolkTheme.brightGold)
                        .frame(minWidth: 150)
                        .padding(.vertical, 10)
                    }
                    .buttonStyle(FolkActionButtonStyle(variant: .primaryRed))
                }
            }
            .padding(.horizontal, 26)
            .padding(.vertical, 22)
            .frame(maxWidth: 480)
            .background(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(FolkTheme.parchmentGradient)
                    .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(FolkTheme.goldBorderGradient, lineWidth: 3))
                    .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(FolkTheme.lacquerRed.opacity(0.35), lineWidth: 1.2).padding(6))
                    .shadow(color: Color.black.opacity(0.65), radius: 24, y: 10)
            )
            .padding(.horizontal, 24)
        }
    }
}
