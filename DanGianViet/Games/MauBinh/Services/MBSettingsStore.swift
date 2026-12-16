import Combine
import Foundation

/// Lưu trữ cài đặt Mậu Binh cục bộ qua `UserDefaults` (100% ngoại tuyến).
@MainActor
final class MBSettingsStore: ObservableObject {
    @Published var soundEnabled: Bool {
        didSet {
            UserDefaults.standard.set(soundEnabled, forKey: Keys.soundEnabled)
            MBSoundManager.shared.isEnabled = soundEnabled
        }
    }

    @Published var musicEnabled: Bool {
        didSet {
            UserDefaults.standard.set(musicEnabled, forKey: Keys.musicEnabled)
            MBSoundManager.shared.isMusicEnabled = musicEnabled
        }
    }

    @Published var musicVolume: MusicVolumeLevel {
        didSet {
            UserDefaults.standard.set(musicVolume.rawValue, forKey: Keys.musicVolume)
            MBSoundManager.shared.musicVolume = musicVolume
        }
    }

    @Published var voiceEnabled: Bool {
        didSet {
            UserDefaults.standard.set(voiceEnabled, forKey: Keys.voiceEnabled)
            MBSoundManager.shared.isVoiceEnabled = voiceEnabled
        }
    }

    @Published var hapticsEnabled: Bool {
        didSet {
            UserDefaults.standard.set(hapticsEnabled, forKey: Keys.hapticsEnabled)
            MBHapticManager.shared.isEnabled = hapticsEnabled
        }
    }

    @Published var selectedDifficulty: MBAIDifficulty {
        didSet {
            UserDefaults.standard.set(selectedDifficulty.rawValue, forKey: Keys.selectedDifficulty)
        }
    }

    @Published var timerMode: MBTimerMode {
        didSet {
            UserDefaults.standard.set(timerMode.rawValue, forKey: Keys.timerMode)
        }
    }

    @Published var playerName: String {
        didSet {
            UserDefaults.standard.set(playerName, forKey: Keys.playerName)
        }
    }

    private enum Keys {
        static let soundEnabled = "maubinh.soundEnabled"
        static let musicEnabled = "dangianviet.hubMusicEnabled"
        static let musicVolume = "dangianviet.hubMusicVolume"
        static let voiceEnabled = "maubinh.voiceEnabled"
        static let hapticsEnabled = "maubinh.hapticsEnabled"
        static let selectedDifficulty = "maubinh.selectedDifficulty"
        static let timerMode = "maubinh.timerMode"
        static let playerName = "maubinh.playerName"
    }

    init() {
        let d = UserDefaults.standard
        let sound = d.object(forKey: Keys.soundEnabled) as? Bool ?? true
        let music = d.object(forKey: Keys.musicEnabled) as? Bool ?? true
        let musicVol = MusicVolumeLevel(rawValue: d.string(forKey: Keys.musicVolume) ?? "") ?? .medium
        let voice = d.object(forKey: Keys.voiceEnabled) as? Bool ?? true
        let haptics = d.object(forKey: Keys.hapticsEnabled) as? Bool ?? true
        let diff = MBAIDifficulty(rawValue: d.string(forKey: Keys.selectedDifficulty) ?? "") ?? .medium
        let timer = MBTimerMode(rawValue: d.string(forKey: Keys.timerMode) ?? "") ?? .relaxed60
        let name = d.string(forKey: Keys.playerName) ?? "Bạn"

        self.soundEnabled = sound
        self.musicEnabled = music
        self.musicVolume = musicVol
        self.voiceEnabled = voice
        self.hapticsEnabled = haptics
        self.selectedDifficulty = diff
        self.timerMode = timer
        self.playerName = name

        MBSoundManager.shared.isEnabled = sound
        MBSoundManager.shared.musicVolume = musicVol
        MBSoundManager.shared.isMusicEnabled = music
        MBSoundManager.shared.isVoiceEnabled = voice
        MBHapticManager.shared.isEnabled = haptics
    }

    var resolvedPlayerName: String {
        let trimmed = playerName.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "Bạn" : trimmed
    }

    func resetDefaults() {
        soundEnabled = true
        musicEnabled = true
        musicVolume = .medium
        voiceEnabled = true
        hapticsEnabled = true
        selectedDifficulty = .medium
        timerMode = .relaxed60
        playerName = "Bạn"
    }
}
