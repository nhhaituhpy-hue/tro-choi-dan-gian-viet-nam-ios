import SwiftUI

/// Màn hình chính Tiến Lên Miền Nam trên nền sân đình mái ngói cong, gạch đỏ, chiếu cói & cây đa,
/// đồng bộ hoàn toàn thiết kế với Ô Ăn Quan và Bầu Cua.
struct TLMainMenuView: View {
    @ObservedObject var settings: TLSettingsStore
    let onStartGame: (TLAIDifficulty) -> Void
    let onReturnToHub: () -> Void

    @State private var showRules = false
    @State private var showSettings = false

    var body: some View {
        GeometryReader { geo in
            let isCompactHeight = geo.size.height < 460

            HStack(spacing: 24) {
                // Cột trái: Huy hiệu chuỗi game + Tiêu đề thư pháp + Quạt bài minh họa 3♠ & Đôi Heo
                VStack(alignment: .leading, spacing: isCompactHeight ? 10 : 16) {
                    Button {
                        TLSoundManager.shared.play(.uiTap, volume: 0.65)
                        TLHapticManager.shared.tap()
                        onReturnToHub()
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 12, weight: .bold))
                            Text("Sảnh Chính")
                                .font(.system(size: 12.5, weight: .bold))
                        }
                        .foregroundStyle(FolkTheme.parchment)
                        .padding(.horizontal, 13)
                        .padding(.vertical, 7)
                    }
                    .buttonStyle(FolkActionButtonStyle(variant: .subtlePill))

                    Spacer()

                    Text("TRÒ CHƠI DÂN GIAN VIỆT NAM")
                        .font(.system(size: isCompactHeight ? 11 : 12, weight: .bold, design: .serif))
                        .tracking(2.0)
                        .foregroundStyle(FolkTheme.brightGold)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 5)
                        .background(
                            Capsule()
                                .fill(FolkTheme.darkWood.opacity(0.82))
                                .overlay(Capsule().strokeBorder(FolkTheme.warmGold.opacity(0.7), lineWidth: 1))
                        )

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Tiến Lên\nMiền Nam")
                            .font(.system(size: isCompactHeight ? 38 : 54, weight: .black, design: .serif))
                            .lineSpacing(-4)
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [FolkTheme.brightGold, FolkTheme.parchment, FolkTheme.warmGold],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .shadow(color: FolkTheme.darkWood.opacity(0.92), radius: 2, x: 0, y: 3)
                            .shadow(color: Color.black.opacity(0.65), radius: 14, x: 0, y: 8)

                        Text("3♠ đi trước • Sảnh từ 4 lá • Chặt heo chống ép phe • Sáo trúc êm dịu")
                            .font(.system(size: isCompactHeight ? 12.5 : 14.5, weight: .medium, design: .serif))
                            .foregroundStyle(FolkTheme.parchment.opacity(0.94))
                            .shadow(color: Color.black.opacity(0.75), radius: 6, y: 2)
                    }

                    // Quạt 3 lá bài biểu trưng: 3♠, 2♦, 2♥
                    HStack(spacing: -14) {
                        PlayingCardView(card: Card(rank: .three, suit: .spades), width: isCompactHeight ? 42 : 52)
                            .rotationEffect(.degrees(-12))
                        PlayingCardView(card: Card(rank: .two, suit: .diamonds), width: isCompactHeight ? 42 : 52)
                            .offset(y: -4)
                        PlayingCardView(card: Card(rank: .two, suit: .hearts), width: isCompactHeight ? 42 : 52)
                            .rotationEffect(.degrees(12))
                    }
                    .padding(.top, 4)

                    Spacer()
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                // Cột phải: Chọn độ khó 3 Máy & Tiện ích
                VStack(spacing: isCompactHeight ? 8 : 11) {
                    Text("Chọn trình độ bàn 4 người")
                        .font(.system(size: 13, weight: .bold, design: .serif))
                        .foregroundStyle(FolkTheme.brightGold)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    ForEach(TLAIDifficulty.allCases) { level in
                        let isSelected = settings.selectedDifficulty == level
                        Button {
                            TLSoundManager.shared.play(.uiTap, volume: 0.72)
                            TLHapticManager.shared.tap()
                            settings.selectedDifficulty = level
                            onStartGame(level)
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: level.iconName)
                                    .font(.system(size: 16, weight: .bold))
                                    .foregroundStyle(isSelected ? FolkTheme.brightGold : FolkTheme.warmGold)
                                    .frame(width: 24)
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(level.title)
                                        .font(.system(size: isCompactHeight ? 14 : 16, weight: .bold, design: .serif))
                                        .foregroundStyle(isSelected ? FolkTheme.brightGold : FolkTheme.parchment)
                                    Text(level.subtitle)
                                        .font(.system(size: 10.5, weight: .medium))
                                        .foregroundStyle(FolkTheme.parchment.opacity(0.78))
                                        .lineLimit(1)
                                }
                                Spacer()
                                Image(systemName: "play.fill")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundStyle(FolkTheme.brightGold)
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, isCompactHeight ? 9 : 12)
                        }
                        .buttonStyle(FolkActionButtonStyle(variant: isSelected ? .primaryRed : .secondaryWood))
                    }

                    HStack(spacing: 8) {
                        Button {
                            TLSoundManager.shared.play(.uiTap, volume: 0.65)
                            showRules = true
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: "book.closed.fill")
                                Text("Luật bàn")
                            }
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(FolkTheme.parchment)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, isCompactHeight ? 9 : 11)
                        }
                        .buttonStyle(FolkActionButtonStyle(variant: .secondaryWood))

                        Button {
                            TLSoundManager.shared.play(.uiTap, volume: 0.65)
                            showSettings = true
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: "gearshape.fill")
                                Text("Cài đặt")
                            }
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(FolkTheme.parchment)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, isCompactHeight ? 9 : 11)
                        }
                        .buttonStyle(FolkActionButtonStyle(variant: .secondaryWood))

                        Button {
                            settings.musicEnabled.toggle()
                            TLSoundManager.shared.play(.uiTap, volume: 0.6)
                            TLHapticManager.shared.tap()
                        } label: {
                            Image(systemName: settings.musicEnabled ? "music.note" : "speaker.slash.fill")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(settings.musicEnabled ? FolkTheme.brightGold : FolkTheme.parchment.opacity(0.5))
                                .frame(width: 42)
                                .padding(.vertical, isCompactHeight ? 9 : 11)
                        }
                        .buttonStyle(FolkActionButtonStyle(variant: .secondaryWood))
                        .accessibilityLabel(settings.musicEnabled ? "Tắt nhạc sáo trúc" : "Bật nhạc sáo trúc")
                    }
                }
                .padding(isCompactHeight ? 14 : 20)
                .background(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .fill(FolkTheme.darkWood.opacity(0.86))
                        .overlay(
                            RoundedRectangle(cornerRadius: 22, style: .continuous)
                                .strokeBorder(FolkTheme.goldBorderGradient, lineWidth: 2)
                        )
                        .shadow(color: Color.black.opacity(0.55), radius: 20, y: 10)
                )
                .frame(width: min(370, geo.size.width * 0.45))
            }
            .padding(.horizontal, max(24, geo.size.width * 0.055))
            .padding(.vertical, isCompactHeight ? 14 : 26)
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .background {
            ZStack {
                Image("tl_bg_menu")
                    .resizable()
                    .scaledToFill()
                LinearGradient(
                    colors: [Color.black.opacity(0.34), Color.black.opacity(0.18), Color.black.opacity(0.56)],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            }
            .ignoresSafeArea()
        }
        .sheet(isPresented: $showRules) {
            TLRulesGuideView()
        }
        .sheet(isPresented: $showSettings) {
            TLSettingsView(settings: settings)
        }
        .statusBarHidden(true)
    }
}
