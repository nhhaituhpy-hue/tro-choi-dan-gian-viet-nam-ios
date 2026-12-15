import SwiftUI

/// Sảnh chính Đập Niêu Đất Hội Làng:
/// - Chọn Hình Thức: Theo Mạng (3 ❤️, trúng liên tiếp 10 hồi +1 ❤️) hoặc 1 Phút (60s đập hụt thoải mái).
/// - Chọn Cấp Độ: Bé Tập Chơi / Hội Xuân / Trạng Nguyên.
/// - Chơi 1 Người hoặc Thi Đấu 2 Người cùng máy.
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
            let bestForSelected = settings.bestScore(for: settings.selectedPlayRule)

            VStack(spacing: isCompactH ? 7 : 14) {
                // Thanh đỉnh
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

                HStack(alignment: .center, spacing: isCompactH ? 18 : 34) {
                    // Cột trái: Tiêu đề + 3 niêu đất nung bí ẩn + Kỷ lục theo hình thức đang chọn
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

                        Text("Niêu đất bí ẩn đồng nhất bên ngoài • Chơi 3 Mạng (trúng 10 hồi +1 ❤️) hoặc Thử thách 1 Phút!")
                            .font(.system(size: isCompactH ? 11.5 : 14, weight: .semibold))
                            .foregroundStyle(FolkTheme.parchment.opacity(0.95))
                            .shadow(color: Color.black.opacity(0.8), radius: 4, y: 2)
                            .fixedSize(horizontal: false, vertical: true)

                        HStack(spacing: 12) {
                            DNMiniPotPreview(potSize: isCompactH ? 36 : 48)

                            if bestForSelected > 0 {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("KỶ LỤC (\(settings.selectedPlayRule.shortName.uppercased()))")
                                        .font(.system(size: 9, weight: .bold))
                                        .foregroundStyle(FolkTheme.warmGold)
                                    HStack(spacing: 4) {
                                        Image(systemName: "trophy.fill")
                                            .foregroundStyle(FolkTheme.brightGold)
                                        Text("\(bestForSelected) điểm")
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
                    .frame(maxWidth: geo.size.width * 0.43, alignment: .leading)

                    // Cột phải: Chọn Hình Thức (3 Mạng / 1 Phút), Cấp Độ & Vào Chơi
                    VStack(spacing: isCompactH ? 8 : 12) {
                        // 1. Hình thức chơi
                        VStack(alignment: .leading, spacing: 5) {
                            Text("HÌNH THỨC CHƠI")
                                .font(.system(size: 10, weight: .bold))
                                .tracking(1.1)
                                .foregroundStyle(FolkTheme.warmGold)

                            HStack(spacing: 7) {
                                ForEach(DNPlayRule.allCases) { rule in
                                    let selected = settings.selectedPlayRule == rule
                                    Button {
                                        DNSoundManager.shared.play(.uiTap, volume: 0.5)
                                        DNHapticManager.shared.tap()
                                        settings.selectedPlayRule = rule
                                    } label: {
                                        HStack(spacing: 5) {
                                            Image(systemName: rule == .lives ? "heart.fill" : "timer")
                                                .font(.system(size: isCompactH ? 11.5 : 13, weight: .bold))
                                            Text(rule.displayName)
                                                .font(.system(size: isCompactH ? 11.5 : 13, weight: .bold))
                                                .lineLimit(1)
                                                .minimumScaleFactor(0.8)
                                        }
                                        .foregroundStyle(selected ? FolkTheme.brightGold : FolkTheme.parchment.opacity(0.82))
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, isCompactH ? 7 : 9)
                                        .padding(.horizontal, 6)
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

                            Text(settings.selectedPlayRule.description)
                                .font(.system(size: isCompactH ? 9.5 : 11, weight: .medium))
                                .foregroundStyle(FolkTheme.brightGold.opacity(0.92))
                                .lineLimit(2)
                                .minimumScaleFactor(0.82)
                        }

                        // 2. Cấp độ tốc độ
                        VStack(alignment: .leading, spacing: 5) {
                            Text("CẤP ĐỘ TỐC ĐỘ")
                                .font(.system(size: 10, weight: .bold))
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
                                            .font(.system(size: isCompactH ? 11 : 12.5, weight: .bold))
                                            .foregroundStyle(selected ? FolkTheme.brightGold : FolkTheme.parchment.opacity(0.82))
                                            .lineLimit(1)
                                            .minimumScaleFactor(0.8)
                                            .frame(maxWidth: .infinity)
                                            .padding(.vertical, isCompactH ? 6.5 : 9)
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
                        }

                        // 3. Hai nút vào chơi chính
                        VStack(spacing: isCompactH ? 7 : 10) {
                            Button {
                                DNSoundManager.shared.play(.uiTap, volume: 0.65)
                                DNHapticManager.shared.tap()
                                onStartGame(.solo(
                                    rule: settings.selectedPlayRule,
                                    difficulty: settings.selectedDifficulty,
                                    playerName: settings.player1Name
                                ))
                            } label: {
                                HStack(spacing: 8) {
                                    Image(systemName: "play.fill")
                                    Text("CHƠI 1 NGƯỜI (\(settings.selectedPlayRule.shortName.uppercased()))")
                                        .font(.system(size: isCompactH ? 12.5 : 14.5, weight: .black, design: .serif))
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.8)
                                }
                                .foregroundStyle(FolkTheme.brightGold)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, isCompactH ? 9.5 : 13)
                                .padding(.horizontal, 10)
                            }
                            .buttonStyle(FolkActionButtonStyle(variant: .primaryRed))

                            Button {
                                DNSoundManager.shared.play(.uiTap, volume: 0.65)
                                DNHapticManager.shared.tap()
                                onStartGame(.twoPlayers(
                                    rule: settings.selectedPlayRule,
                                    difficulty: settings.selectedDifficulty,
                                    player1Name: settings.player1Name,
                                    player2Name: settings.player2Name
                                ))
                            } label: {
                                HStack(spacing: 8) {
                                    Image(systemName: "person.2.fill")
                                    Text("THI ĐẤU 2 NGƯỜI (\(settings.player1Name) & \(settings.player2Name))")
                                        .font(.system(size: isCompactH ? 12 : 13.5, weight: .bold, design: .serif))
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.8)
                                }
                                .foregroundStyle(FolkTheme.parchment)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, isCompactH ? 8.5 : 12)
                                .padding(.horizontal, 10)
                            }
                            .buttonStyle(FolkActionButtonStyle(variant: .jadeAccent))
                        }
                    }
                    .padding(isCompactH ? 12 : 18)
                    .frame(maxWidth: min(478, geo.size.width * 0.51))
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
            .padding(.vertical, isCompactH ? 8 : 16)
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
