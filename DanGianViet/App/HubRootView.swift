import SwiftUI

/// Bộ điều hướng trung tâm của ứng dụng Trò Chơi Dân Gian Việt Nam (Ô Ăn Quan + Bầu Cua + Tiến Lên Miền Nam + Mậu Binh + Cờ Cá Ngựa + Cờ Tướng + Lô Tô + Đập Niêu Đất),
/// quản lý chuyển đổi mượt giữa 8 trò chơi và điều phối âm thanh nền không bao giờ chồng nhạc.
struct HubRootView: View {
    @State private var activeGame: FolkGameDestination? = nil
    @State private var lunarInitialDayOffset: Int = 0
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        ZStack {
            switch activeGame {
            case nil:
                HubHomeView { selected in
                    if selected == .lichAm {
                        lunarInitialDayOffset = 0
                    }
                    withAnimation(.easeInOut(duration: 0.28)) {
                        activeGame = selected
                    }
                }
                .transition(.opacity)

            case .lichAm:
                LunarCalendarContainerView(initialDayOffset: lunarInitialDayOffset) {
                    withAnimation(.easeInOut(duration: 0.28)) {
                        lunarInitialDayOffset = 0
                        activeGame = nil
                    }
                }
                .id("lunar-\(lunarInitialDayOffset)")
                .transition(.opacity)

            case .oAnQuan:
                OAnQuanContainerView {
                    withAnimation(.easeInOut(duration: 0.28)) {
                        activeGame = nil
                    }
                }
                .transition(.opacity)

            case .bauCua:
                BauCuaContainerView {
                    withAnimation(.easeInOut(duration: 0.28)) {
                        activeGame = nil
                    }
                }
                .transition(.opacity)

            case .tienLen:
                TienLenContainerView {
                    withAnimation(.easeInOut(duration: 0.28)) {
                        activeGame = nil
                    }
                }
                .transition(.opacity)

            case .mauBinh:
                MauBinhContainerView {
                    withAnimation(.easeInOut(duration: 0.28)) {
                        activeGame = nil
                    }
                }
                .transition(.opacity)

            case .coCaNgua:
                CoCaNguaContainerView {
                    withAnimation(.easeInOut(duration: 0.28)) {
                        activeGame = nil
                    }
                }
                .transition(.opacity)

            case .coTuong:
                CoTuongContainerView {
                    withAnimation(.easeInOut(duration: 0.28)) {
                        activeGame = nil
                    }
                }
                .transition(.opacity)

            case .loTo:
                LoToContainerView {
                    withAnimation(.easeInOut(duration: 0.28)) {
                        activeGame = nil
                    }
                }
                .transition(.opacity)

            case .dapNieu:
                DapNieuContainerView {
                    withAnimation(.easeInOut(duration: 0.28)) {
                        activeGame = nil
                    }
                }
                .transition(.opacity)
            }
        }
        .preferredColorScheme(.dark)
        .onAppear {
            syncAudioForActiveGame(activeGame, isSceneActive: true)
        }
        .onChange(of: activeGame) { newGame in
            syncAudioForActiveGame(newGame, isSceneActive: scenePhase == .active)
        }
        .onChange(of: scenePhase) { phase in
            syncAudioForActiveGame(activeGame, isSceneActive: phase == .active)
        }
        .onOpenURL { url in
            if let offset = LunarWidgetConstants.parseDayOffset(from: url) {
                lunarInitialDayOffset = offset
                withAnimation(.easeInOut(duration: 0.24)) {
                    activeGame = .lichAm
                }
            }
        }
    }

    private func syncAudioForActiveGame(_ game: FolkGameDestination?, isSceneActive: Bool) {
        let isOAQ = (game == .oAnQuan)
        // Ô Ăn Quan dùng nhạc nền làng quê riêng (`bgm_village.wav`), Sảnh + Bầu Cua + Tiến Lên + Mậu Binh + Cờ Cá Ngựa + Cờ Tướng + Lô Tô + Đập Niêu Đất dùng chung 4 bản Sáo Trúc!
        HubFluteBGMPlayer.shared.setSuspendedForOAnQuan(isOAQ)
        HubFluteBGMPlayer.shared.setSceneActive(isSceneActive)
        OAQSoundManager.shared.handleAppSceneActive(isSceneActive && isOAQ)
        BCSoundManager.shared.handleAppSceneActive(isSceneActive && game == .bauCua)
        TLSoundManager.shared.handleAppSceneActive(isSceneActive && game == .tienLen)
        MBSoundManager.shared.handleAppSceneActive(isSceneActive && game == .mauBinh)
        CNSoundManager.shared.handleAppSceneActive(isSceneActive && game == .coCaNgua)
        CTSoundManager.shared.handleAppSceneActive(isSceneActive && game == .coTuong)
        LTSoundManager.shared.handleAppSceneActive(isSceneActive && game == .loTo)
        DNSoundManager.shared.handleAppSceneActive(isSceneActive && game == .dapNieu)
    }
}

// MARK: - Container Wrappers cho từng trò chơi

private struct OAnQuanContainerView: View {
    @StateObject private var settings = OAQSettingsStore()
    @State private var activeMode: GameMode? = nil
    let onReturnToHub: () -> Void

    var body: some View {
        ZStack {
            if let mode = activeMode {
                OAQGameView(mode: mode, settings: settings) {
                    withAnimation(.easeInOut(duration: 0.26)) { activeMode = nil }
                }
                .id(mode)
                .transition(.opacity)
            } else {
                OAQMainMenuView(
                    settings: settings,
                    onStartGame: { selectedMode in
                        withAnimation(.easeInOut(duration: 0.26)) { activeMode = selectedMode }
                    },
                    onReturnToHub: onReturnToHub
                )
                .transition(.opacity)
            }
        }
    }
}

private struct BauCuaContainerView: View {
    @StateObject private var settings = BCSettingsStore()
    @State private var isPlaying = false
    let onReturnToHub: () -> Void

    var body: some View {
        ZStack {
            if isPlaying {
                BCGameView(settings: settings) {
                    BCSoundManager.shared.stopVoices()
                    withAnimation(.easeInOut(duration: 0.26)) { isPlaying = false }
                }
                .transition(.opacity)
            } else {
                BCMainMenuView(
                    settings: settings,
                    onEnterCourtyard: {
                        withAnimation(.easeInOut(duration: 0.26)) { isPlaying = true }
                    },
                    onReturnToHub: onReturnToHub
                )
                .transition(.opacity)
            }
        }
    }
}

private struct TienLenContainerView: View {
    @StateObject private var settings = TLSettingsStore()
    @State private var activeDifficulty: TLAIDifficulty? = nil
    let onReturnToHub: () -> Void

    var body: some View {
        ZStack {
            if let diff = activeDifficulty {
                TLGameView(difficulty: diff, settings: settings) {
                    TLSoundManager.shared.stopVoices()
                    withAnimation(.easeInOut(duration: 0.26)) { activeDifficulty = nil }
                }
                .id(diff)
                .transition(.opacity)
            } else {
                TLMainMenuView(
                    settings: settings,
                    onStartGame: { chosen in
                        withAnimation(.easeInOut(duration: 0.26)) { activeDifficulty = chosen }
                    },
                    onReturnToHub: onReturnToHub
                )
                .transition(.opacity)
            }
        }
    }
}

private struct MauBinhContainerView: View {
    @StateObject private var settings = MBSettingsStore()
    @State private var activeDifficulty: MBAIDifficulty? = nil
    let onReturnToHub: () -> Void

    var body: some View {
        ZStack {
            if let diff = activeDifficulty {
                MBGameView(difficulty: diff, settings: settings) {
                    MBSoundManager.shared.stopVoices()
                    withAnimation(.easeInOut(duration: 0.26)) { activeDifficulty = nil }
                }
                .id(diff)
                .transition(.opacity)
            } else {
                MBMainMenuView(
                    settings: settings,
                    onStartGame: { chosen in
                        withAnimation(.easeInOut(duration: 0.26)) { activeDifficulty = chosen }
                    },
                    onReturnToHub: onReturnToHub
                )
                .transition(.opacity)
            }
        }
    }
}

private struct CoCaNguaContainerView: View {
    @StateObject private var settings = CNSettingsStore()
    @State private var activeMode: CNGameMode? = nil
    let onReturnToHub: () -> Void

    var body: some View {
        ZStack {
            if let mode = activeMode {
                CNGameView(mode: mode, settings: settings) {
                    CNSoundManager.shared.stopVoices()
                    withAnimation(.easeInOut(duration: 0.26)) { activeMode = nil }
                }
                .id(mode)
                .transition(.opacity)
            } else {
                CNMainMenuView(
                    settings: settings,
                    onStartGame: { chosen in
                        withAnimation(.easeInOut(duration: 0.26)) { activeMode = chosen }
                    },
                    onReturnToHub: onReturnToHub
                )
                .transition(.opacity)
            }
        }
    }
}

private struct CoTuongContainerView: View {
    @StateObject private var settings = CTSettingsStore()
    @State private var activeMode: CTGameMode? = nil
    let onReturnToHub: () -> Void

    var body: some View {
        ZStack {
            if let mode = activeMode {
                CTGameView(mode: mode, settings: settings) {
                    CTSoundManager.shared.stopVoices()
                    withAnimation(.easeInOut(duration: 0.26)) { activeMode = nil }
                }
                .id(mode)
                .transition(.opacity)
            } else {
                CTMainMenuView(
                    settings: settings,
                    onStartGame: { chosen in
                        withAnimation(.easeInOut(duration: 0.26)) { activeMode = chosen }
                    },
                    onReturnToHub: onReturnToHub
                )
                .transition(.opacity)
            }
        }
    }
}

private struct LoToContainerView: View {
    @StateObject private var settings = LTSettingsStore()
    @State private var activeMode: LTGameMode? = nil
    let onReturnToHub: () -> Void

    var body: some View {
        ZStack {
            if let mode = activeMode {
                LTGameView(mode: mode, settings: settings) {
                    LTSoundManager.shared.stopVoices()
                    withAnimation(.easeInOut(duration: 0.26)) { activeMode = nil }
                }
                .id(mode)
                .transition(.opacity)
            } else {
                LTMainMenuView(
                    settings: settings,
                    onStartGame: { chosen in
                        withAnimation(.easeInOut(duration: 0.26)) { activeMode = chosen }
                    },
                    onReturnToHub: onReturnToHub
                )
                .transition(.opacity)
            }
        }
    }
}

private struct DapNieuContainerView: View {
    @StateObject private var settings = DNSettingsStore()
    @State private var activeMode: DNGameMode? = nil
    let onReturnToHub: () -> Void

    var body: some View {
        ZStack {
            if let mode = activeMode {
                DNGameView(mode: mode, settings: settings) {
                    DNSoundManager.shared.stopVoices()
                    withAnimation(.easeInOut(duration: 0.26)) { activeMode = nil }
                }
                .id(mode)
                .transition(.opacity)
            } else {
                DNMainMenuView(
                    settings: settings,
                    onStartGame: { chosen in
                        withAnimation(.easeInOut(duration: 0.26)) { activeMode = chosen }
                    },
                    onReturnToHub: onReturnToHub
                )
                .transition(.opacity)
            }
        }
    }
}
