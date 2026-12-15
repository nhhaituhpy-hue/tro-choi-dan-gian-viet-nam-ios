import SwiftUI

/// Sảnh chính trò chơi Lô Tô Việt Nam — chọn 2–8 người chơi, tùy chỉnh tên,
/// vào Chơi Chung Gia Đình hoặc Chơi Với Máy.
struct LTMainMenuView: View {
    @ObservedObject var settings: LTSettingsStore
    let onStartGame: (LTGameMode) -> Void
    var onReturnToHub: (() -> Void)? = nil

    @State private var showRules = false
    @State private var showSettings = false
    @State private var showNamesSheet = false

    var body: some View {
        GeometryReader { geo in
            let isCompactH = geo.size.height < 460
            let hPad = max(18, min(42, geo.size.width * 0.04))

            VStack(spacing: isCompactH ? 8 : 16) {
                // Thanh đỉnh: Quay về Sảnh Dân Gian + Nhạc sáo trúc + Luật chơi + Cài đặt
                HStack(spacing: 8) {
                    if let onReturnToHub {
                        Button {
                            LTSoundManager.shared.play(.uiTap, volume: 0.5)
                            LTHapticManager.shared.tap()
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
                        LTSoundManager.shared.play(.uiTap, volume: 0.5)
                        LTHapticManager.shared.tap()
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
                        LTSoundManager.shared.play(.uiTap, volume: 0.5)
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
                        LTSoundManager.shared.play(.uiTap, volume: 0.5)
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

                // Bố cục ngang 2 cột cân đối: Tiêu đề bên trái + Bảng thiết lập bên phải
                HStack(alignment: .center, spacing: isCompactH ? 18 : 34) {
                    // Cột trái: Tiêu đề & con cờ gỗ Lô Tô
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

                        Text("Lô Tô")
                            .font(.system(size: isCompactH ? 38 : 58, weight: .black, design: .serif))
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [FolkTheme.brightGold, FolkTheme.parchment, FolkTheme.warmGold],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .shadow(color: FolkTheme.darkWood.opacity(0.95), radius: 2, y: 3)
                            .shadow(color: Color.black.opacity(0.65), radius: 12, y: 5)

                        Text("Tùy chọn 2–8 người chơi • Phát ngẫu nhiên giấy dò 9×9 • Bốc số 1–90 rộn ràng đến khi hô KINH!")
                            .font(.system(size: isCompactH ? 11.5 : 14, weight: .semibold))
                            .foregroundStyle(FolkTheme.parchment.opacity(0.95))
                            .shadow(color: Color.black.opacity(0.8), radius: 4, y: 2)
                            .fixedSize(horizontal: false, vertical: true)

                        HStack(spacing: 12) {
                            LTMiniTokensPreview(tokenSize: isCompactH ? 34 : 46)

                            VStack(alignment: .leading, spacing: 2) {
                                Text("90 câu rao dân gian")
                                    .font(.system(size: isCompactH ? 11 : 13, weight: .bold, design: .serif))
                                    .foregroundStyle(FolkTheme.brightGold)
                                Text("Thuần giải trí gia đình • Không đặt cược")
                                    .font(.system(size: isCompactH ? 9.5 : 11, weight: .medium))
                                    .foregroundStyle(FolkTheme.parchment.opacity(0.84))
                            }
                        }
                        .padding(.top, 4)
                    }
                    .frame(maxWidth: geo.size.width * 0.43, alignment: .leading)

                    // Cột phải: Khung gỗ sơn mài chọn số người (2–8), đặt tên & vào ván
                    VStack(spacing: isCompactH ? 9 : 14) {
                        // Chọn số người chơi 2..8
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text("SỐ NGƯỜI CHƠI")
                                    .font(.system(size: 10.5, weight: .bold))
                                    .tracking(1.1)
                                    .foregroundStyle(FolkTheme.warmGold)

                                Spacer()

                                Text("\(settings.selectedPlayerCount) Người • \(settings.selectedPlayerCount) Tờ Giấy Dò")
                                    .font(.system(size: 10.5, weight: .bold))
                                    .foregroundStyle(FolkTheme.brightGold)
                            }

                            HStack(spacing: isCompactH ? 5 : 7) {
                                ForEach(2...8, id: \.self) { count in
                                    let selected = settings.selectedPlayerCount == count
                                    Button {
                                        LTSoundManager.shared.play(.uiTap, volume: 0.5)
                                        LTHapticManager.shared.tap()
                                        settings.selectedPlayerCount = count
                                    } label: {
                                        Text("\(count)")
                                            .font(.system(size: isCompactH ? 13 : 15, weight: .black, design: .rounded))
                                            .foregroundStyle(selected ? FolkTheme.brightGold : FolkTheme.parchment.opacity(0.84))
                                            .frame(maxWidth: .infinity)
                                            .padding(.vertical, isCompactH ? 7 : 10)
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
                                    .accessibilityLabel("\(count) người chơi")
                                }
                            }
                        }

                        // Tùy chỉnh tên người chơi + tốc độ tự bốc
                        HStack(spacing: 8) {
                            Button {
                                LTSoundManager.shared.play(.uiTap, volume: 0.5)
                                showNamesSheet = true
                            } label: {
                                HStack(spacing: 5) {
                                    Image(systemName: "person.text.rectangle.fill")
                                    Text("Đặt tên (\(settings.selectedPlayerCount) người)")
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.8)
                                }
                                .font(.system(size: isCompactH ? 11.5 : 13, weight: .bold))
                                .foregroundStyle(FolkTheme.parchment)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, isCompactH ? 7 : 9)
                                .padding(.horizontal, 8)
                            }
                            .buttonStyle(FolkActionButtonStyle(variant: .secondaryWood))

                            Button {
                                LTSoundManager.shared.play(.uiTap, volume: 0.5)
                                let all = LTDrawSpeed.allCases
                                if let idx = all.firstIndex(of: settings.drawSpeed) {
                                    settings.drawSpeed = all[(idx + 1) % all.count]
                                }
                            } label: {
                                HStack(spacing: 5) {
                                    Image(systemName: "speedometer")
                                    Text("Nhịp: \(settings.drawSpeed.shortLabel)")
                                }
                                .font(.system(size: isCompactH ? 11.5 : 13, weight: .bold))
                                .foregroundStyle(FolkTheme.brightGold)
                                .padding(.vertical, isCompactH ? 7 : 9)
                                .padding(.horizontal, 11)
                            }
                            .buttonStyle(FolkActionButtonStyle(variant: .secondaryWood))
                        }

                        // Hai nút Vào Chơi chính
                        VStack(spacing: isCompactH ? 7 : 10) {
                            Button {
                                LTSoundManager.shared.play(.uiTap, volume: 0.65)
                                LTHapticManager.shared.tap()
                                onStartGame(.passAndPlay(
                                    playerCount: settings.selectedPlayerCount,
                                    playerNames: settings.customNames
                                ))
                            } label: {
                                HStack(spacing: 8) {
                                    Image(systemName: "person.3.fill")
                                    Text("CHƠI CHUNG \(settings.selectedPlayerCount) NGƯỜI (TRÊN 1 MÁY)")
                                        .font(.system(size: isCompactH ? 12.5 : 14.5, weight: .black, design: .serif))
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.8)
                                }
                                .foregroundStyle(FolkTheme.brightGold)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, isCompactH ? 10 : 13)
                                .padding(.horizontal, 10)
                            }
                            .buttonStyle(FolkActionButtonStyle(variant: .primaryRed))

                            Button {
                                LTSoundManager.shared.play(.uiTap, volume: 0.65)
                                LTHapticManager.shared.tap()
                                onStartGame(.vsAI(
                                    playerCount: settings.selectedPlayerCount,
                                    playerNames: settings.customNames
                                ))
                            } label: {
                                HStack(spacing: 8) {
                                    Image(systemName: "cpu.fill")
                                    Text("CHƠI VỚI MÁY (BẠN + \(settings.selectedPlayerCount - 1) MÁY)")
                                        .font(.system(size: isCompactH ? 12 : 14, weight: .bold, design: .serif))
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.8)
                                }
                                .foregroundStyle(FolkTheme.parchment)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, isCompactH ? 9 : 12)
                                .padding(.horizontal, 10)
                            }
                            .buttonStyle(FolkActionButtonStyle(variant: .jadeAccent))
                        }
                        .padding(.top, 2)
                    }
                    .padding(isCompactH ? 13 : 20)
                    .frame(maxWidth: min(468, geo.size.width * 0.50))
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
                Image("lt_bg_menu")
                    .resizable()
                    .scaledToFill()
                LinearGradient(
                    colors: [Color.black.opacity(0.42), Color.black.opacity(0.28), Color.black.opacity(0.58)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
            .clipped()
            .ignoresSafeArea()
        }
        .sheet(isPresented: $showRules) {
            LTRulesGuideView()
        }
        .sheet(isPresented: $showSettings) {
            LTSettingsView(settings: settings)
        }
        .sheet(isPresented: $showNamesSheet) {
            LTPlayerNamesSheet(
                playerCount: settings.selectedPlayerCount,
                names: $settings.customNames
            )
        }
        .statusBarHidden(true)
    }
}

/// Bảng tùy chỉnh tên hiển thị cho từng người chơi trước khi phát giấy dò.
private struct LTPlayerNamesSheet: View {
    let playerCount: Int
    @Binding var names: [String]
    @Environment(\.dismiss) private var dismiss

    @State private var draftNames: [String] = []

    var body: some View {
        NavigationStack {
            Form {
                Section("Tên Hiển Thị (\(playerCount) Người Chơi)") {
                    ForEach(0..<playerCount, id: \.self) { idx in
                        HStack {
                            Text("Người \(idx + 1)")
                                .font(.subheadline.bold())
                                .foregroundStyle(.secondary)
                                .frame(width: 72, alignment: .leading)
                            TextField(
                                "Để trống dùng tên mặc định",
                                text: Binding(
                                    get: { idx < draftNames.count ? draftNames[idx] : "" },
                                    set: { newValue in
                                        ensureCapacity(idx + 1)
                                        draftNames[idx] = newValue
                                    }
                                )
                            )
                        }
                    }
                }

                Section {
                    Button(role: .destructive) {
                        draftNames = Array(repeating: "", count: playerCount)
                    } label: {
                        Text("Xóa hết để dùng tên mặc định")
                    }
                }
            }
            .tint(FolkTheme.lacquerRed)
            .navigationTitle("Đặt Tên Người Chơi")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Hủy") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Lưu") {
                        names = draftNames
                        dismiss()
                    }
                    .fontWeight(.bold)
                }
            }
            .onAppear {
                var arr = names
                while arr.count < playerCount {
                    arr.append("")
                }
                draftNames = arr
            }
        }
    }

    private func ensureCapacity(_ count: Int) {
        while draftNames.count < count {
            draftNames.append("")
        }
    }
}
