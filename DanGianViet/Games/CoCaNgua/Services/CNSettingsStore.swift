import Combine
import Foundation

/// Lưu trữ cài đặt Cờ Cá Ngựa cục bộ qua `UserDefaults` (100% ngoại tuyến).
@MainActor
final class CNSettingsStore: ObservableObject {
    @Published var soundEnabled: Bool {
        didSet {
            UserDefaults.standard.set(soundEnabled, forKey: Keys.soundEnabled)
            CNSoundManager.shared.isEnabled = soundEnabled
        }
    }

    @Published var musicEnabled: Bool {
        didSet {
            UserDefaults.standard.set(musicEnabled, forKey: Keys.musicEnabled)
            CNSoundManager.shared.isMusicEnabled = musicEnabled
        }
    }

    @Published var musicVolume: MusicVolumeLevel {
        didSet {
            UserDefaults.standard.set(musicVolume.rawValue, forKey: Keys.musicVolume)
            CNSoundManager.shared.musicVolume = musicVolume
        }
    }

    @Published var voiceEnabled: Bool {
        didSet {
            UserDefaults.standard.set(voiceEnabled, forKey: Keys.voiceEnabled)
            CNSoundManager.shared.isVoiceEnabled = voiceEnabled
        }
    }

    @Published var hapticsEnabled: Bool {
        didSet {
            UserDefaults.standard.set(hapticsEnabled, forKey: Keys.hapticsEnabled)
            CNHapticManager.shared.isEnabled = hapticsEnabled
        }
    }

    @Published var selectedDifficulty: CNAIDifficulty {
        didSet {
            UserDefaults.standard.set(selectedDifficulty.rawValue, forKey: Keys.selectedDifficulty)
        }
    }

    @Published var selectedPlayerCount: Int {
        didSet {
            let clamped = min(4, max(2, selectedPlayerCount))
            if clamped != selectedPlayerCount { selectedPlayerCount = clamped }
            UserDefaults.standard.set(clamped, forKey: Keys.selectedPlayerCount)
        }
    }

    @Published var rules: CNRules {
        didSet {
            if let data = try? JSONEncoder().encode(rules) {
                UserDefaults.standard.set(data, forKey: Keys.rules)
            }
        }
    }

    private enum Keys {
        static let soundEnabled = "cocangua.soundEnabled"
        static let musicEnabled = "dangianviet.hubMusicEnabled"
        static let musicVolume = "dangianviet.hubMusicVolume"
        static let voiceEnabled = "cocangua.voiceEnabled"
        static let hapticsEnabled = "cocangua.hapticsEnabled"
        static let selectedDifficulty = "cocangua.selectedDifficulty"
        static let selectedPlayerCount = "cocangua.selectedPlayerCount"
        static let rules = "cocangua.rules"
    }

    init() {
        let d = UserDefaults.standard
        let sound = d.object(forKey: Keys.soundEnabled) as? Bool ?? true
        let music = d.object(forKey: Keys.musicEnabled) as? Bool ?? true
        let musicVol = MusicVolumeLevel(rawValue: d.string(forKey: Keys.musicVolume) ?? "") ?? .medium
        let voice = d.object(forKey: Keys.voiceEnabled) as? Bool ?? true
        let haptics = d.object(forKey: Keys.hapticsEnabled) as? Bool ?? true
        let diff = CNAIDifficulty(rawValue: d.string(forKey: Keys.selectedDifficulty) ?? "") ?? .medium
        let count = d.object(forKey: Keys.selectedPlayerCount) as? Int ?? 4
        let decodedRules: CNRules = {
            if let data = d.data(forKey: Keys.rules),
               let r = try? JSONDecoder().decode(CNRules.self, from: data) {
                return r
            }
            return .classicVietnamese
        }()

        self.soundEnabled = sound
        self.musicEnabled = music
        self.musicVolume = musicVol
        self.voiceEnabled = voice
        self.hapticsEnabled = haptics
        self.selectedDifficulty = diff
        self.selectedPlayerCount = min(4, max(2, count))
        self.rules = decodedRules

        CNSoundManager.shared.isEnabled = sound
        CNSoundManager.shared.musicVolume = musicVol
        CNSoundManager.shared.isMusicEnabled = music
        CNSoundManager.shared.isVoiceEnabled = voice
        CNHapticManager.shared.isEnabled = haptics
    }

    func resetDefaults() {
        soundEnabled = true
        musicEnabled = true
        musicVolume = .medium
        voiceEnabled = true
        hapticsEnabled = true
        selectedDifficulty = .medium
        selectedPlayerCount = 4
        rules = .classicVietnamese
    }
}
