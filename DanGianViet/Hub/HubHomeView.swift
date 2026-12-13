import SwiftUI

/// Định danh 3 trò chơi trong tuyển tập Trò Chơi Dân Gian Việt Nam.
enum FolkGameDestination: String, Identifiable {
    case oAnQuan
    case bauCua
    case tienLen

    var id: String { rawValue }
}

/// Sảnh Sân Đình — Màn hình chọn 1 trong 3 trò chơi dân gian Việt Nam (Ô Ăn Quan, Bầu Cua, Tiến Lên Miền Nam).
struct HubHomeView: View {
    let onSelectGame: (FolkGameDestination) -> Void

    @State private var isMusicOn = HubFluteBGMPlayer.shared.isEnabled

    var body: some View {
        GeometryReader { geo in
            let isCompactH = geo.size.height < 460
            let hPad = max(18, min(42, geo.size.width * 0.042))

            VStack(spacing: isCompactH ? 10 : 20) {
                // Header: Huy hiệu + Tiêu đề Sân Đình + Nút bật/tắt & đổi giai điệu sáo trúc
                HStack(alignment: .center, spacing: 12) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("TUYỂN TẬP TRÒ CHƠI DÂN GIAN VIỆT NAM")
                            .font(.system(size: isCompactH ? 10 : 12, weight: .bold, design: .serif))
                            .tracking(2.0)
                            .foregroundStyle(FolkTheme.brightGold)
                            .padding(.horizontal, 11)
                            .padding(.vertical, 4)
                            .background(
                                Capsule()
                                    .fill(FolkTheme.darkWood.opacity(0.84))
                                    .overlay(Capsule().strokeBorder(FolkTheme.warmGold.opacity(0.7), lineWidth: 1))
                            )

                        Text("Sân Đình Quê Việt")
                            .font(.system(size: isCompactH ? 28 : 42, weight: .black, design: .serif))
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [FolkTheme.brightGold, FolkTheme.parchment, FolkTheme.warmGold],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .shadow(color: FolkTheme.darkWood.opacity(0.95), radius: 2, y: 3)
                            .shadow(color: Color.black.opacity(0.6), radius: 12, y: 6)
                    }

                    Spacer()

                    // Cụm điều khiển nhạc sáo trúc không lời ở Sảnh Chính
                    HStack(spacing: 8) {
                        if isMusicOn {
                            Button {
                                HubFluteBGMPlayer.shared.playUITap()
                                HubFluteBGMPlayer.shared.playNextRandomMelody()
                            } label: {
                                HStack(spacing: 5) {
                                    Image(systemName: "shuffle")
                                    if !isCompactH { Text("Đổi sáo") }
                                }
                                .font(.system(size: 12.5, weight: .bold))
                                .foregroundStyle(FolkTheme.parchment)
                                .padding(.horizontal, 12)
                                .frame(minHeight: 36)
                            }
                            .buttonStyle(FolkActionButtonStyle(variant: .subtlePill))
                        }

                        Button {
                            isMusicOn.toggle()
                            HubFluteBGMPlayer.shared.isEnabled = isMusicOn
                            HubFluteBGMPlayer.shared.playUITap()
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: isMusicOn ? "music.note" : "speaker.slash.fill")
                                Text(isMusicOn ? "Sáo trúc" : "Đã tắt")
                            }
                            .font(.system(size: 12.5, weight: .bold))
                            .foregroundStyle(isMusicOn ? FolkTheme.brightGold : FolkTheme.parchment.opacity(0.55))
                            .padding(.horizontal, 13)
                            .frame(minHeight: 36)
                        }
                        .buttonStyle(FolkActionButtonStyle(variant: .subtlePill))
                    }
                }

                // 3 Thẻ Trò Chơi Dân Gian xếp ngang cân đối
                HStack(spacing: isCompactH ? 12 : 20) {
                    gameCard(
                        title: "Ô Ăn Quan",
                        subtitle: "Bốc rải sỏi • Ăn Quan • Bán ruộng",
                        tag: "Đấu Máy & 2 Người",
                        bgAsset: "oaq_bg_menu",
                        compact: isCompactH,
                        preview: {
                            HStack(spacing: 6) {
                                QuanStoneView(size: isCompactH ? 28 : 36, isGlowing: true)
                                HStack(spacing: -4) {
                                    DanPebbleView(seed: 1, size: isCompactH ? 13 : 16)
                                    DanPebbleView(seed: 2, size: isCompactH ? 14 : 17)
                                    DanPebbleView(seed: 3, size: isCompactH ? 12 : 15)
                                }
                            }
                        }
                    ) {
                        HubFluteBGMPlayer.shared.playUITap()
                        onSelectGame(.oAnQuan)
                    }

                    gameCard(
                        title: "Bầu Cua",
                        subtitle: "Đậy nắp • Xóc bát • Nặn bát hò reo",
                        tag: "Thuần Dân Gian 4+",
                        bgAsset: "bc_bg_menu",
                        compact: isCompactH,
                        preview: {
                            HStack(spacing: 6) {
                                ForEach([Mascot.bau, Mascot.cua, Mascot.ca]) { m in
                                    Image(m.assetName)
                                        .resizable()
                                        .scaledToFill()
                                        .frame(width: isCompactH ? 28 : 38, height: isCompactH ? 28 : 38)
                                        .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                                        .overlay(RoundedRectangle(cornerRadius: 7, style: .continuous).strokeBorder(FolkTheme.brightGold, lineWidth: 1.2))
                                }
                            }
                        }
                    ) {
                        HubFluteBGMPlayer.shared.playUITap()
                        onSelectGame(.bauCua)
                    }

                    gameCard(
                        title: "Tiến Lên",
                        subtitle: "3♠ đi trước • Sảnh 4 lá • Chặt heo",
                        tag: "Bàn 4 Người AI",
                        bgAsset: "tl_bg_menu",
                        compact: isCompactH,
                        preview: {
                            HStack(spacing: -12) {
                                PlayingCardView(card: Card(rank: .three, suit: .spades), width: isCompactH ? 28 : 38)
                                    .rotationEffect(.degrees(-10))
                                PlayingCardView(card: Card(rank: .two, suit: .hearts), width: isCompactH ? 28 : 38)
                                    .rotationEffect(.degrees(10))
                            }
                        }
                    ) {
                        HubFluteBGMPlayer.shared.playUITap()
                        onSelectGame(.tienLen)
                    }
                }
                .frame(maxHeight: .infinity)

                // Footer nhẹ nhàng
                HStack(spacing: 8) {
                    Image(systemName: "leaf.fill").foregroundStyle(FolkTheme.warmGold).font(.system(size: 11))
                    Text("3 trò chơi dân gian cổ điển trong 1 ứng dụng • 100% Ngoại tuyến • Không quảng cáo")
                        .font(.system(size: isCompactH ? 10.5 : 12, weight: .semibold))
                        .foregroundStyle(FolkTheme.parchment.opacity(0.86))
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 5)
                .background(
                    Capsule()
                        .fill(FolkTheme.darkWood.opacity(0.75))
                        .overlay(Capsule().strokeBorder(FolkTheme.warmGold.opacity(0.35), lineWidth: 0.9))
                )
            }
            .padding(.horizontal, hPad)
            .padding(.vertical, isCompactH ? 12 : 24)
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .background {
            ZStack {
                Image("oaq_bg_menu")
                    .resizable()
                    .scaledToFill()
                LinearGradient(
                    colors: [Color.black.opacity(0.42), Color.black.opacity(0.28), Color.black.opacity(0.55)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
            .ignoresSafeArea()
        }
        .statusBarHidden(true)
    }

    private func gameCard<Preview: View>(
        title: String,
        subtitle: String,
        tag: String,
        bgAsset: String,
        compact: Bool,
        @ViewBuilder preview: () -> Preview,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(spacing: 0) {
                // Ảnh bìa sân đình + biểu trưng sống động của từng game
                ZStack {
                    Image(bgAsset)
                        .resizable()
                        .scaledToFill()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .clipped()

                    LinearGradient(
                        colors: [Color.black.opacity(0.18), Color.black.opacity(0.56)],
                        startPoint: .top,
                        endPoint: .bottom
                    )

                    VStack(spacing: compact ? 6 : 10) {
                        Text(tag)
                            .font(.system(size: compact ? 9.5 : 11, weight: .bold))
                            .foregroundStyle(FolkTheme.brightGold)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 3)
                            .background(
                                Capsule()
                                    .fill(FolkTheme.lacquerRed.opacity(0.92))
                                    .overlay(Capsule().strokeBorder(FolkTheme.brightGold.opacity(0.8), lineWidth: 0.9))
                            )

                        Spacer()

                        preview()
                            .shadow(color: Color.black.opacity(0.5), radius: 6, y: 3)

                        Spacer()
                    }
                    .padding(compact ? 8 : 12)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                // Phần bảng gỗ sơn mài tên game & nút Vào Chơi
                VStack(spacing: compact ? 4 : 7) {
                    Text(title)
                        .font(.system(size: compact ? 18 : 24, weight: .black, design: .serif))
                        .foregroundStyle(FolkTheme.brightGold)
                        .lineLimit(1)

                    Text(subtitle)
                        .font(.system(size: compact ? 10 : 12, weight: .medium))
                        .foregroundStyle(FolkTheme.parchment.opacity(0.86))
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)

                    HStack(spacing: 5) {
                        Image(systemName: "play.fill").font(.system(size: 10, weight: .bold))
                        Text("Vào Chơi")
                            .font(.system(size: compact ? 12 : 13.5, weight: .bold, design: .serif))
                    }
                    .foregroundStyle(FolkTheme.brightGold)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, compact ? 6 : 8)
                    .background(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(FolkTheme.lacquerButtonGradient)
                            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(FolkTheme.goldBorderGradient, lineWidth: 1.2))
                    )
                }
                .padding(compact ? 10 : 14)
                .background(FolkTheme.darkWood.opacity(0.95))
            }
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .strokeBorder(FolkTheme.goldBorderGradient, lineWidth: 2.2)
            )
            .shadow(color: Color.black.opacity(0.55), radius: 14, y: 7)
        }
        .buttonStyle(.plain)
    }
}
