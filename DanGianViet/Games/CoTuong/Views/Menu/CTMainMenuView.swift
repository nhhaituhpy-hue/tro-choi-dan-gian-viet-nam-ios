import SwiftUI

/// Sảnh chính trò chơi Cờ Tướng — chọn cấp độ AI, kiểu chữ quân cờ & chế độ Đấu Máy / 2 Người Chơi Chung.
struct CTMainMenuView: View {
    @ObservedObject var settings: CTSettingsStore
    let onStartGame: (CTGameMode) -> Void
    var onReturnToHub: (() -> Void)? = nil

    @State private var showRules = false
    @State private var showSettings = false

    var body: some View {
        GeometryReader { geo in
            let isCompactH = geo.size.height < 460
            let hPad = max(18, min(42, geo.size.width * 0.04))

            VStack(spacing: isCompactH ? 8 : 16) {
                HStack(spacing: 8) {
                    if let onReturnToHub {
                        Button {
                            CTSoundManager.shared.play(.uiTap, volume: 0.5)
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
                        CTSoundManager.shared.play(.uiTap, volume: 0.5)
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
                        CTSoundManager.shared.play(.uiTap, volume: 0.5)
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
                        CTSoundManager.shared.play(.uiTap, volume: 0.5)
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
                    // Cột trái: Tiêu đề & bộ quân cờ gỗ tiện chạm khắc
                    VStack(alignment: .leading, spacing: isCompactH ? 8 : 14) {
                        Text("KỲ ĐẠO DÂN GIAN VIỆT NAM")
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

                        Text("Cờ Tướng")
                            .font(.system(size: isCompactH ? 34 : 54, weight: .black, design: .serif))
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [FolkTheme.brightGold, FolkTheme.parchment, FolkTheme.warmGold],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .shadow(color: FolkTheme.darkWood.opacity(0.95), radius: 2, y: 3)
                            .shadow(color: Color.black.opacity(0.65), radius: 12, y: 5)

                        Text("Bàn gỗ sơn mài cổ điển • Quân gỗ chạm chữ Hán/Việt • Trí tuệ nhân tạo 3 cấp độ & Đấu 2 người")
                            .font(.system(size: isCompactH ? 11.5 : 14, weight: .semibold))
                            .foregroundStyle(FolkTheme.parchment.opacity(0.95))
                            .shadow(color: Color.black.opacity(0.8), radius: 4, y: 2)
                            .fixedSize(horizontal: false, vertical: true)

                        HStack(spacing: 8) {
                            CTMiniPieceView(side: .red, type: .general, size: isCompactH ? 30 : 42, scriptStyle: settings.pieceScriptStyle)
                            CTMiniPieceView(side: .red, type: .chariot, size: isCompactH ? 28 : 38, scriptStyle: settings.pieceScriptStyle)
                            CTMiniPieceView(side: .red, type: .cannon, size: isCompactH ? 28 : 38, scriptStyle: settings.pieceScriptStyle)
                            CTMiniPieceView(side: .black, type: .general, size: isCompactH ? 30 : 42, scriptStyle: settings.pieceScriptStyle)
                            CTMiniPieceView(side: .black, type: .horse, size: isCompactH ? 28 : 38, scriptStyle: settings.pieceScriptStyle)
                        }
                        .padding(.top, 4)
                    }
                    .frame(maxWidth: geo.size.width * 0.44, alignment: .leading)

                    // Cột phải: Bảng chọn độ khó AI, kiểu chữ & Vào bàn
                    VStack(spacing: isCompactH ? 10 : 14) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("CẤP ĐỘ MÁY (AI)")
                                .font(.system(size: 10.5, weight: .bold))
                                .tracking(1.1)
                                .foregroundStyle(FolkTheme.warmGold)

                            HStack(spacing: 8) {
                                ForEach(CTAIDifficulty.allCases) { diff in
                                    let selected = settings.selectedDifficulty == diff
                                    Button {
                                        CTSoundManager.shared.play(.uiTap, volume: 0.5)
                                        settings.selectedDifficulty = diff
                                    } label: {
                                        Text(diff.displayName)
                                            .font(.system(size: isCompactH ? 11.5 : 13, weight: .bold))
                                            .foregroundStyle(selected ? FolkTheme.brightGold : FolkTheme.parchment.opacity(0.82))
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

                        VStack(alignment: .leading, spacing: 6) {
                            Text("CHỮ TRÊN QUÂN CỜ")
                                .font(.system(size: 10.5, weight: .bold))
                                .tracking(1.1)
                                .foregroundStyle(FolkTheme.warmGold)

                            HStack(spacing: 8) {
                                ForEach(CTPieceScriptStyle.allCases) { style in
                                    let selected = settings.pieceScriptStyle == style
                                    let label: String = {
                                        switch style {
                                        case .traditionalHan: return "Chữ Hán"
                                        case .hanWithVietnameseSub: return "Hán + Việt"
                                        case .pureVietnamese: return "Chữ Việt"
                                        }
                                    }()
                                    Button {
                                        CTSoundManager.shared.play(.uiTap, volume: 0.5)
                                        settings.pieceScriptStyle = style
                                    } label: {
                                        Text(label)
                                            .font(.system(size: isCompactH ? 11 : 12.5, weight: .bold))
                                            .foregroundStyle(selected ? FolkTheme.brightGold : FolkTheme.parchment.opacity(0.82))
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

                        VStack(spacing: isCompactH ? 8 : 10) {
                            Button {
                                CTSoundManager.shared.play(.uiTap, volume: 0.6)
                                onStartGame(.vsAI(difficulty: settings.selectedDifficulty))
                            } label: {
                                HStack(spacing: 8) {
                                    Image(systemName: "cpu.fill")
                                    Text("ĐẤU VỚI MÁY (\(settings.selectedDifficulty.displayName.uppercased()))")
                                        .font(.system(size: isCompactH ? 12.5 : 15, weight: .black, design: .serif))
                                }
                                .foregroundStyle(FolkTheme.brightGold)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, isCompactH ? 10 : 13)
                            }
                            .buttonStyle(FolkActionButtonStyle(variant: .primaryRed))

                            Button {
                                CTSoundManager.shared.play(.uiTap, volume: 0.6)
                                onStartGame(.twoPlayers)
                            } label: {
                                HStack(spacing: 8) {
                                    Image(systemName: "person.2.fill")
                                    Text("CHƠI CHUNG 2 NGƯỜI (TRÊN 1 MÁY)")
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
                    .frame(maxWidth: min(445, geo.size.width * 0.48))
                    .background(
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .fill(FolkTheme.darkWood.opacity(0.90))
                            .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(FolkTheme.goldBorderGradient, lineWidth: 2.2))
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
                Image("ct_bg_menu")
                    .resizable()
                    .scaledToFill()
                LinearGradient(
                    colors: [Color.black.opacity(0.45), Color.black.opacity(0.28), Color.black.opacity(0.6)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
            .clipped()
            .ignoresSafeArea()
        }
        .sheet(isPresented: $showRules) { CTRulesView() }
        .sheet(isPresented: $showSettings) { CTSettingsView(settings: settings) }
        .statusBarHidden(true)
    }
}
