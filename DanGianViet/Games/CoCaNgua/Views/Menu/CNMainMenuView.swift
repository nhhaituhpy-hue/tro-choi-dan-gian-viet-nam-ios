import SwiftUI

/// Sảnh chính trò chơi Cờ Cá Ngựa — chọn số người (2–4), độ khó máy & chế độ Đấu Máy / Chơi Chung.
struct CNMainMenuView: View {
    @ObservedObject var settings: CNSettingsStore
    let onStartGame: (CNGameMode) -> Void
    var onReturnToHub: (() -> Void)? = nil

    @State private var showRules = false
    @State private var showSettings = false

    var body: some View {
        GeometryReader { geo in
            let isCompactH = geo.size.height < 460
            let hPad = max(18, min(42, geo.size.width * 0.04))

            VStack(spacing: isCompactH ? 8 : 16) {
                // Thanh đỉnh: Quay về Sảnh Dân Gian + Nhạc sáo trúc + Luật chơi + Cài đặt
                HStack(spacing: 8) {
                    if let onReturnToHub {
                        Button {
                            CNSoundManager.shared.play(.uiTap, volume: 0.5)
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
                        CNSoundManager.shared.play(.uiTap, volume: 0.5)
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
                        CNSoundManager.shared.play(.uiTap, volume: 0.5)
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
                        CNSoundManager.shared.play(.uiTap, volume: 0.5)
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

                // Bố cục ngang 2 cột cân đối: Tiêu đề bên trái + Bảng chọn chế độ bên phải
                HStack(alignment: .center, spacing: isCompactH ? 18 : 34) {
                    // Cột trái: Tiêu đề & 4 quân Cá Ngựa sơn mài
                    VStack(alignment: .leading, spacing: isCompactH ? 8 : 14) {
                        Text("TRÒ CHƠI DÂN GIAN VIỆT NAM")
                            .font(.system(size: isCompactH ? 9.5 : 11.5, weight: .bold, design: .serif))
                            .tracking(1.6)
                            .foregroundStyle(FolkTheme.brightGold)
                            .padding(.horizontal, 11)
                            .padding(.vertical, 4)
                            .background(
                                Capsule()
                                    .fill(FolkTheme.darkWood.opacity(0.84))
                                    .overlay(Capsule().strokeBorder(FolkTheme.warmGold.opacity(0.7), lineWidth: 1))
                            )

                        Text("Cờ Cá Ngựa")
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

                        Text("Đổ 1 hoặc 6 xuất chuồng & thêm lượt • Đá ngựa về chuồng • Leo bậc 1→6 chuẩn cổ điển Việt Nam")
                            .font(.system(size: isCompactH ? 11.5 : 14, weight: .semibold))
                            .foregroundStyle(FolkTheme.parchment.opacity(0.95))
                            .shadow(color: Color.black.opacity(0.8), radius: 4, y: 2)
                            .fixedSize(horizontal: false, vertical: true)

                        HStack(spacing: 10) {
                            ForEach(CNPlayerColor.allCases) { color in
                                CNMiniHorseIcon(color: color, size: isCompactH ? 30 : 42)
                            }
                            CNDiceView(value: 6, size: isCompactH ? 30 : 42, spinCount: 0, isRolling: false, isHighlightedForTap: false)
                        }
                        .padding(.top, 4)
                    }
                    .frame(maxWidth: geo.size.width * 0.44, alignment: .leading)

                    // Cột phải: Khung gỗ sơn mài chọn số người, độ khó & vào bàn
                    VStack(spacing: isCompactH ? 10 : 14) {
                        // Chọn số người chơi (2 / 3 / 4)
                        VStack(alignment: .leading, spacing: 6) {
                            Text("SỐ NGƯỜI CHƠI")
                                .font(.system(size: 10.5, weight: .bold))
                                .tracking(1.1)
                                .foregroundStyle(FolkTheme.warmGold)

                            HStack(spacing: 8) {
                                ForEach([2, 3, 4], id: \.self) { count in
                                    let selected = settings.selectedPlayerCount == count
                                    Button {
                                        CNSoundManager.shared.play(.uiTap, volume: 0.5)
                                        settings.selectedPlayerCount = count
                                    } label: {
                                        Text("\(count) Người")
                                            .font(.system(size: isCompactH ? 12 : 13.5, weight: .bold))
                                            .foregroundStyle(selected ? FolkTheme.brightGold : FolkTheme.parchment.opacity(0.8))
                                            .frame(maxWidth: .infinity)
                                            .padding(.vertical, isCompactH ? 7 : 9)
                                            .background(
                                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                                    .fill(selected ? FolkTheme.lacquerRed : Color.white.opacity(0.08))
                                                    .overlay(
                                                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                                                            .strokeBorder(selected ? FolkTheme.brightGold : FolkTheme.warmGold.opacity(0.35), lineWidth: selected ? 1.6 : 1)
                                                    )
                                            )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }

                        // Chọn độ khó AI
                        VStack(alignment: .leading, spacing: 6) {
                            Text("ĐỘ KHÓ MÁY (KHI ĐẤU MÁY)")
                                .font(.system(size: 10.5, weight: .bold))
                                .tracking(1.1)
                                .foregroundStyle(FolkTheme.warmGold)

                            HStack(spacing: 8) {
                                ForEach(CNAIDifficulty.allCases) { diff in
                                    let selected = settings.selectedDifficulty == diff
                                    Button {
                                        CNSoundManager.shared.play(.uiTap, volume: 0.5)
                                        settings.selectedDifficulty = diff
                                    } label: {
                                        Text(diff.displayName)
                                            .font(.system(size: isCompactH ? 11.5 : 13, weight: .bold))
                                            .foregroundStyle(selected ? FolkTheme.brightGold : FolkTheme.parchment.opacity(0.8))
                                            .frame(maxWidth: .infinity)
                                            .padding(.vertical, isCompactH ? 7 : 9)
                                            .background(
                                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                                    .fill(selected ? FolkTheme.lacquerRed : Color.white.opacity(0.08))
                                                    .overlay(
                                                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                                                            .strokeBorder(selected ? FolkTheme.brightGold : FolkTheme.warmGold.opacity(0.35), lineWidth: selected ? 1.6 : 1)
                                                    )
                                            )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }

                        // Hai nút Vào Chơi chính
                        VStack(spacing: isCompactH ? 8 : 10) {
                            Button {
                                CNSoundManager.shared.play(.uiTap, volume: 0.6)
                                onStartGame(.vsAI(
                                    playerCount: settings.selectedPlayerCount,
                                    difficulty: settings.selectedDifficulty
                                ))
                            } label: {
                                HStack(spacing: 8) {
                                    Image(systemName: "cpu.fill")
                                    Text("ĐẤU VỚI MÁY (\(settings.selectedPlayerCount) NGƯỜI)")
                                        .font(.system(size: isCompactH ? 13 : 15, weight: .black, design: .serif))
                                }
                                .foregroundStyle(FolkTheme.brightGold)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, isCompactH ? 10 : 13)
                            }
                            .buttonStyle(FolkActionButtonStyle(variant: .primaryRed))

                            Button {
                                CNSoundManager.shared.play(.uiTap, volume: 0.6)
                                onStartGame(.passAndPlay(playerCount: settings.selectedPlayerCount))
                            } label: {
                                HStack(spacing: 8) {
                                    Image(systemName: "person.3.fill")
                                    Text("CHƠI CHUNG \(settings.selectedPlayerCount) NGƯỜI (TRÊN 1 MÁY)")
                                        .font(.system(size: isCompactH ? 12 : 14, weight: .bold, design: .serif))
                                }
                                .foregroundStyle(FolkTheme.parchment)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, isCompactH ? 9 : 12)
                            }
                            .buttonStyle(FolkActionButtonStyle(variant: .secondaryWood))
                        }
                        .padding(.top, 2)
                    }
                    .padding(isCompactH ? 14 : 20)
                    .frame(maxWidth: min(440, geo.size.width * 0.48))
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
                Image("cn_bg_menu")
                    .resizable()
                    .scaledToFill()
                LinearGradient(
                    colors: [Color.black.opacity(0.45), Color.black.opacity(0.28), Color.black.opacity(0.58)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
            .clipped()
            .ignoresSafeArea()
        }
        .sheet(isPresented: $showRules) {
            CNRulesView()
        }
        .sheet(isPresented: $showSettings) {
            CNSettingsView(settings: settings)
        }
        .statusBarHidden(true)
    }
}
