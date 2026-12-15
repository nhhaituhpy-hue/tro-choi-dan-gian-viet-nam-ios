import SwiftUI

/// Sảnh chính trò chơi Đập Niêu Đất Hội Làng — chọn cấp độ (Bé Tập Chơi / Hội Xuân / Trạng Nguyên),
/// chơi 1 người săn 3 sao vàng hoặc thi đấu 2 người cùng Ba/Mẹ trên cùng 1 máy.
struct DNMainMenuView: View {
    @ObservedObject var settings: DNSettingsStore
    let onStartGame: (DNGameMode) -> Void
    var onReturnToHub: (() -> Void)? = nil

    @State private var showRules = false
    @State private var showSettings = false

    var body: some View {
        GeometryReader { geo in
            let isCompactH = geo.size.height < 460
            let hPad = max(18, min(42, geo.size.width * 0.04))

            VStack(spacing: isCompactH ? 8 : 16) {
                // Thanh đỉnh: Sảnh Dân Gian + Nhạc sáo trúc + Luật chơi + Cài đặt
                HStack(spacing: 8) {
                    if let onReturnToHub {
                        Button {
                            DNSoundManager.shared.play(.uiTap, volume: 0.5)
                            DNHapticManager.shared.tap()
                            onReturnToHub()
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: "chevron.left")
                                Text("Sảnh Dân Gian")
                            }
                            .font(.system(size: 12.5, weight: .bold))
                            .foregroundStyle(FolkTheme.parchment)
                            .padding(.horizontal, 12)
                            .frame(minHeight: 36)
                        }
                        .buttonStyle(FolkActionButtonStyle(variant: .subtlePill))
                    }

                    Spacer()

                    Button {
                        settings.musicEnabled.toggle()
                        DNSoundManager.shared.play(.uiTap, volume: 0.5)
                        DNHapticManager.shared.tap()
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: settings.musicEnabled ? "music.note" : "speaker.slash.fill")
                            if !isCompactH { Text(settings.musicEnabled ? "Sáo trúc" : "Tắt nhạc") }
                        }
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(settings.musicEnabled ? FolkTheme.brightGold : FolkTheme.parchment.opacity(0.55))
                        .padding(.horizontal, 11)
                        .frame(minHeight: 36)
                    }
                    .buttonStyle(FolkActionButtonStyle(variant: .subtlePill))

                    Button {
                        DNSoundManager.shared.play(.uiTap, volume: 0.5)
                        showRules = true
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "book.fill")
                            if !isCompactH { Text("Luật chơi") }
                        }
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(FolkTheme.parchment)
                        .padding(.horizontal, 11)
                        .frame(minHeight: 36)
                    }
                    .buttonStyle(FolkActionButtonStyle(variant: .subtlePill))

                    Button {
                        DNSoundManager.shared.play(.uiTap, volume: 0.5)
                        showSettings = true
                    } label: {
                        Image(systemName: "gearshape.fill")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(FolkTheme.parchment)
                            .frame(width: 36, height: 36)
                    }
                    .buttonStyle(FolkActionButtonStyle(variant: .subtlePill))
                }

                Spacer(minLength: 0)

                // Bố cục ngang 2 cột cân đối
                HStack(alignment: .center, spacing: isCompactH ? 18 : 34) {
                    // Cột trái: Tiêu đề + 3 niêu đất minh họa + kỷ lục điểm cao
                    VStack(alignment: .leading, spacing: isCompactH ? 8 : 14) {
                        Text("TRÒ CHƠI HỘI LÀNG CHO BÉ & GIA ĐÌNH")
                            .font(.system(size: isCompactH ? 9.5 : 11.5, weight: .bold, design: .serif))
                            .tracking(1.4)
                            .foregroundStyle(FolkTheme.brightGold)
                            .padding(.horizontal, 11)
                            .padding(.vertical, 4)
                            .background(
                                Capsule()
                                    .fill(FolkTheme.darkWood.opacity(0.84))
                                    .overlay(Capsule().strokeBorder(FolkTheme.warmGold.opacity(0.7), lineWidth: 1))
                            )

                        Text("Đập Niêu Đất")
                            .font(.system(size: isCompactH ? 34 : 52, weight: .black, design: .serif))
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [FolkTheme.brightGold, FolkTheme.parchment, FolkTheme.warmGold],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .shadow(color: FolkTheme.darkWood.opacity(0.95), radius: 2, y: 3)
                            .shadow(color: Color.black.opacity(0.65), radius: 12, y: 5)

                        Text("Canh nhịp vung gậy tre đập vỡ niêu đất • Săn Niêu Vàng • Thu thập quà tuổi thơ Việt Nam!")
                            .font(.system(size: isCompactH ? 11.5 : 14, weight: .semibold))
                            .foregroundStyle(FolkTheme.parchment.opacity(0.95))
                            .shadow(color: Color.black.opacity(0.8), radius: 4, y: 2)
                            .fixedSize(horizontal: false, vertical: true)

                        HStack(spacing: 12) {
                            DNMiniPotPreview(potSize: isCompactH ? 36 : 48)

                            if settings.bestSoloScore > 0 {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("KỶ LỤC HỘI LÀNG")
                                        .font(.system(size: 9, weight: .bold))
                                        .foregroundStyle(FolkTheme.warmGold)
                                    HStack(spacing: 4) {
                                        Image(systemName: "trophy.fill")
                                            .foregroundStyle(FolkTheme.brightGold)
                                        Text("\(settings.bestSoloScore) điểm")
                                            .font(.system(size: isCompactH ? 13 : 16, weight: .black, design: .rounded))
                                            .foregroundStyle(FolkTheme.brightGold)
                                    }
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(
                                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                                        .fill(FolkTheme.darkWood.opacity(0.86))
                                        .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).strokeBorder(FolkTheme.warmGold.opacity(0.6), lineWidth: 1))
                                )
                            }
                        }
                        .padding(.top, 2)
                    }
                    .frame(maxWidth: geo.size.width * 0.44, alignment: .leading)

                    // Cột phải: Bảng gỗ sơn mài chọn cấp độ & vào chơi 1 người / 2 người
                    VStack(spacing: isCompactH ? 9 : 14) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("CHỌN CẤP ĐỘ")
                                .font(.system(size: 10.5, weight: .bold))
                                .tracking(1.1)
                                .foregroundStyle(FolkTheme.warmGold)

                            HStack(spacing: 7) {
                                ForEach(DNDifficulty.allCases) { diff in
                                    let selected = settings.selectedDifficulty == diff
                                    Button {
                                        DNSoundManager.shared.play(.uiTap, volume: 0.5)
                                        DNHapticManager.shared.tap()
                                        settings.selectedDifficulty = diff
                                    } label: {
                                        Text(diff.displayName)
                                            .font(.system(size: isCompactH ? 11.5 : 13, weight: .bold))
                                            .foregroundStyle(selected ? FolkTheme.brightGold : FolkTheme.parchment.opacity(0.82))
                                            .lineLimit(1)
                                            .minimumScaleFactor(0.8)
                                            .frame(maxWidth: .infinity)
                                            .padding(.vertical, isCompactH ? 8 : 10)
                                            .padding(.horizontal, 4)
                                            .background(
                                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                                    .fill(selected ? FolkTheme.lacquerRed : Color.white.opacity(0.08))
                                                    .overlay(
                                                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                                                            .strokeBorder(
                                                                selected ? FolkTheme.brightGold : FolkTheme.warmGold.opacity(0.35),
                                                                lineWidth: selected ? 1.8 : 1
                                                            )
                                                    )
                                            )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }

                            Text(settings.selectedDifficulty.shortSubtitle)
                                .font(.system(size: isCompactH ? 10.5 : 12, weight: .medium))
                                .foregroundStyle(FolkTheme.parchment.opacity(0.86))
                                .padding(.top, 2)
                        }

                        // Hai nút Vào Chơi chính
                        VStack(spacing: isCompactH ? 8 : 11) {
                            Button {
                                DNSoundManager.shared.play(.uiTap, volume: 0.65)
                                DNHapticManager.shared.tap()
                                onStartGame(.solo(
                                    difficulty: settings.selectedDifficulty,
                                    playerName: settings.player1Name
                                ))
                            } label: {
                                HStack(spacing: 8) {
                                    Image(systemName: "star.fill")
                                    Text("CHƠI 1 NGƯỜI (\(settings.selectedDifficulty.displayName.uppercased()))")
                                        .font(.system(size: isCompactH ? 12.5 : 14.5, weight: .black, design: .serif))
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.8)
                                }
                                .foregroundStyle(FolkTheme.brightGold)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, isCompactH ? 11 : 14)
                                .padding(.horizontal, 10)
                            }
                            .buttonStyle(FolkActionButtonStyle(variant: .primaryRed))

                            Button {
                                DNSoundManager.shared.play(.uiTap, volume: 0.65)
                                DNHapticManager.shared.tap()
                                onStartGame(.twoPlayers(
                                    difficulty: settings.selectedDifficulty,
                                    player1Name: settings.player1Name,
                                    player2Name: settings.player2Name
                                ))
                            } label: {
                                HStack(spacing: 8) {
                                    Image(systemName: "person.2.fill")
                                    Text("THI ĐẤU 2 NGƯỜI (\(settings.player1Name) & \(settings.player2Name))")
                                        .font(.system(size: isCompactH ? 12 : 14, weight: .bold, design: .serif))
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.8)
                                }
                                .foregroundStyle(FolkTheme.parchment)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, isCompactH ? 10 : 13)
                                .padding(.horizontal, 10)
                            }
                            .buttonStyle(FolkActionButtonStyle(variant: .jadeAccent))
                        }

                        // Gợi ý đổi tên trong Cài đặt
                        Button {
                            DNSoundManager.shared.play(.uiTap, volume: 0.5)
                            showSettings = true
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: "pencil")
                                Text("Đổi tên người chơi & cài đặt giọng khen")
                            }
                            .font(.system(size: isCompactH ? 10.5 : 11.5, weight: .semibold))
                            .foregroundStyle(FolkTheme.warmGold.opacity(0.92))
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(isCompactH ? 14 : 20)
                    .frame(maxWidth: min(468, geo.size.width * 0.49))
                    .background(
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .fill(FolkTheme.darkWood.opacity(0.90))
                            .overlay(
                                RoundedRectangle(cornerRadius: 22, style: .continuous)
                                    .strokeBorder(FolkTheme.goldBorderGradient, lineWidth: 2.2)
                            )
                            .shadow(color: Color.black.opacity(0.55), radius: 16, y: 8)
                    )
                }

                Spacer(minLength: 0)
            }
            .padding(.horizontal, hPad)
            .padding(.vertical, isCompactH ? 10 : 18)
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .background {
            ZStack {
                Image("dn_bg_menu")
                    .resizable()
                    .scaledToFill()
                LinearGradient(
                    colors: [Color.black.opacity(0.40), Color.black.opacity(0.24), Color.black.opacity(0.54)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
            .clipped()
            .ignoresSafeArea()
        }
        .sheet(isPresented: $showRules) {
            DNRulesGuideView()
        }
        .sheet(isPresented: $showSettings) {
            DNSettingsView(settings: settings)
        }
        .statusBarHidden(true)
    }
}
