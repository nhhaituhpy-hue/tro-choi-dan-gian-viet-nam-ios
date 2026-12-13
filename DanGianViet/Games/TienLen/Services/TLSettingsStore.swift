import Combine
import Foundation

/// Lưu trữ cài đặt người dùng cục bộ qua `UserDefaults` (100% ngoại tuyến).
@MainActor
final class TLSettingsStore: ObservableObject {
    @Published var soundEnabled: Bool {
        didSet {
            UserDefaults.standard.set(soundEnabled, forKey: Keys.soundEnabled)
            TLSoundManager.shared.isEnabled = soundEnabled
        }
    }

    @Published var musicEnabled: Bool {
        didSet {
            UserDefaults.standard.set(musicEnabled, forKey: Keys.musicEnabled)
            TLSoundManager.shared.isMusicEnabled = musicEnabled
        }
    }

    @Published var musicVolume: MusicVolumeLevel {
        didSet {
            UserDefaults.standard.set(musicVolume.rawValue, forKey: Keys.musicVolume)
            TLSoundManager.shared.musicVolume = musicVolume
        }
    }

    @Published var voiceEnabled: Bool {
        didSet {
            UserDefaults.standard.set(voiceEnabled, forKey: Keys.voiceEnabled)
            TLSoundManager.shared.isVoiceEnabled = voiceEnabled
        }
    }

    @Published var hapticsEnabled: Bool {
        didSet {
            UserDefaults.standard.set(hapticsEnabled, forKey: Keys.hapticsEnabled)
            TLHapticManager.shared.isEnabled = hapticsEnabled
        }
    }

    @Published var selectedDifficulty: TLAIDifficulty {
        didSet {
            UserDefaults.standard.set(selectedDifficulty.rawValue, forKey: Keys.selectedDifficulty)
        }
    }

    @Published var playerName: String {
        didSet {
            UserDefaults.standard.set(playerName, forKey: Keys.playerName)
        }
    }

    private enum Keys {
        static let soundEnabled = "tienlen.soundEnabled"
        static let musicEnabled = "dangianviet.hubMusicEnabled"
        static let musicVolume = "dangianviet.hubMusicVolume"
        static let voiceEnabled = "tienlen.voiceEnabled"
        static let hapticsEnabled = "tienlen.hapticsEnabled"
        static let selectedDifficulty = "tienlen.selectedDifficulty"
        static let playerName = "tienlen.playerName"
    }

    init() {
        let d = UserDefaults.standard
        let sound = d.object(forKey: Keys.soundEnabled) as? Bool ?? true
        let music = d.object(forKey: Keys.musicEnabled) as? Bool ?? true
        let musicVol = MusicVolumeLevel(rawValue: d.string(forKey: Keys.musicVolume) ?? "") ?? .medium
        let voice = d.object(forKey: Keys.voiceEnabled) as? Bool ?? true
        let haptics = d.object(forKey: Keys.hapticsEnabled) as? Bool ?? true
        let diff = TLAIDifficulty(rawValue: d.string(forKey: Keys.selectedDifficulty) ?? "") ?? .medium
        let name = d.string(forKey: Keys.playerName) ?? "Bạn"

        self.soundEnabled = sound
        self.musicEnabled = music
        self.musicVolume = musicVol
        self.voiceEnabled = voice
        self.hapticsEnabled = haptics
        self.selectedDifficulty = diff
        self.playerName = name

        TLSoundManager.shared.isEnabled = sound
        TLSoundManager.shared.musicVolume = musicVol
        TLSoundManager.shared.isMusicEnabled = music
        TLSoundManager.shared.isVoiceEnabled = voice
        TLHapticManager.shared.isEnabled = haptics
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
        playerName = "Bạn"
    }
}
