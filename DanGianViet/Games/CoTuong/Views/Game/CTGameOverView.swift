import SwiftUI

/// Bảng tổng kết cuối ván Cờ Tướng phong cách sắc phong sơn mài.
struct CTGameOverView: View {
    let outcome: CTGameOutcome
    let mode: CTGameMode
    let moveCount: Int
    let onPlayAgain: () -> Void
    let onExitToMenu: () -> Void

    var body: some View {
        let headline: String = {
            switch outcome {
            case let .checkmate(w):
                return mode.isVsAI ? (w == .red ? "CHIẾU BÍ! BẠN THẮNG!" : "MÁY CHIẾU BÍ!") : "\(w.displayName.uppercased()) CHIẾU BÍ!"
            case let .stalemateLoss(w):
                return "\(w.displayName.uppercased()) CHIẾN THẮNG!"
            case let .timeout(w):
                return "\(w.displayName.uppercased()) THẮNG HẾT GIỜ!"
            case let .resign(w):
                return "\(w.displayName.uppercased()) THẮNG!"
            case .draw:
                return "VÁN CỜ HÒA!"
            }
        }()

        let subtitle: String = {
            switch outcome {
            case let .checkmate(w): return "\(w.displayName) đã chiếu bí đối phương sau \(moveCount) nước đi."
            case let .stalemateLoss(w): return "Đối thủ hết nước đi hợp lệ (Khốn bí) sau \(moveCount) nước đi — \(w.displayName) thắng."
            case .timeout: return "Đối thủ đã hết thời gian thi đấu sau \(moveCount) nước đi."
            case .resign: return "Đối thủ đã nhận thua sau \(moveCount) nước đi."
            case let .draw(reason): return "\(reason) sau \(moveCount) nước đi."
            }
        }()

        ZStack {
            Color.black.opacity(0.65)
                .ignoresSafeArea()

            VStack(spacing: 14) {
                HStack(spacing: 10) {
                    Image(systemName: outcome.winner != nil ? "crown.fill" : "scale.3d")
                        .font(.system(size: 26, weight: .black))
                        .foregroundStyle(FolkTheme.warmGold)
                    if let winner = outcome.winner {
                        CTMiniPieceView(side: winner, type: .general, size: 38)
                    }
                    Image(systemName: outcome.winner != nil ? "crown.fill" : "scale.3d")
                        .font(.system(size: 26, weight: .black))
                        .foregroundStyle(FolkTheme.warmGold)
                }

                Text(headline)
                    .font(.system(size: 22, weight: .black, design: .serif))
                    .foregroundStyle(FolkTheme.lacquerRed)
                    .multilineTextAlignment(.center)

                Text(subtitle)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(FolkTheme.inkBrown)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 6)

                HStack(spacing: 12) {
                    Button {
                        CTSoundManager.shared.play(.uiTap, volume: 0.5)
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
                        CTSoundManager.shared.play(.uiTap, volume: 0.5)
                        onPlayAgain()
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "arrow.counterclockwise")
                            Text("Ván Cờ Mới")
                        }
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(FolkTheme.brightGold)
                        .frame(minWidth: 150)
                        .padding(.vertical, 10)
                    }
                    .buttonStyle(FolkActionButtonStyle(variant: .primaryRed))
                }
                .padding(.top, 4)
            }
            .padding(.horizontal, 26)
            .padding(.vertical, 22)
            .frame(maxWidth: 460)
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
