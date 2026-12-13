import Combine
import Foundation

/// Lưu trữ cài đặt người dùng bền vững trên thiết bị qua `UserDefaults` (100% ngoại tuyến).
@MainActor
final class BCSettingsStore: ObservableObject {
    @Published var soundEnabled: Bool {
        didSet {
            UserDefaults.standard.set(soundEnabled, forKey: Keys.soundEnabled)
            BCSoundManager.shared.isEnabled = soundEnabled
        }
    }

    @Published var musicEnabled: Bool {
        didSet {
            UserDefaults.standard.set(musicEnabled, forKey: Keys.musicEnabled)
            BCSoundManager.shared.isMusicEnabled = musicEnabled
        }
    }

    @Published var musicVolume: MusicVolumeLevel {
        didSet {
            UserDefaults.standard.set(musicVolume.rawValue, forKey: Keys.musicVolume)
            BCSoundManager.shared.musicVolume = musicVolume
        }
    }

    @Published var voiceEnabled: Bool {
        didSet {
            UserDefaults.standard.set(voiceEnabled, forKey: Keys.voiceEnabled)
            BCSoundManager.shared.isVoiceEnabled = voiceEnabled
        }
    }

    @Published var hapticsEnabled: Bool {
        didSet {
            UserDefaults.standard.set(hapticsEnabled, forKey: Keys.hapticsEnabled)
            BCHapticManager.shared.isEnabled = hapticsEnabled
        }
    }

    /// Cho phép lắc điện thoại / iPad để xáo bát ngẫu nhiên khi nắp đang đậy.
    @Published var shakeDeviceEnabled: Bool {
        didSet {
            UserDefaults.standard.set(shakeDeviceEnabled, forKey: Keys.shakeDeviceEnabled)
        }
    }

    private enum Keys {
        static let soundEnabled = "baucua.soundEnabled"
        static let musicEnabled = "dangianviet.hubMusicEnabled"
        static let musicVolume = "dangianviet.hubMusicVolume"
        static let voiceEnabled = "baucua.voiceEnabled"
        static let hapticsEnabled = "baucua.hapticsEnabled"
        static let shakeDeviceEnabled = "baucua.shakeDeviceEnabled"
    }

    init() {
        let defaults = UserDefaults.standard
        let sound = defaults.object(forKey: Keys.soundEnabled) as? Bool ?? true
        let music = defaults.object(forKey: Keys.musicEnabled) as? Bool ?? true
        let musicVolRaw = defaults.string(forKey: Keys.musicVolume) ?? MusicVolumeLevel.medium.rawValue
        let voice = defaults.object(forKey: Keys.voiceEnabled) as? Bool ?? true
        let haptics = defaults.object(forKey: Keys.hapticsEnabled) as? Bool ?? true
        let shakeDevice = defaults.object(forKey: Keys.shakeDeviceEnabled) as? Bool ?? true

        let loadedMusicVol = MusicVolumeLevel(rawValue: musicVolRaw) ?? .medium

        self.soundEnabled = sound
        self.musicEnabled = music
        self.musicVolume = loadedMusicVol
        self.voiceEnabled = voice
        self.hapticsEnabled = haptics
        self.shakeDeviceEnabled = shakeDevice

        BCSoundManager.shared.isEnabled = sound
        BCSoundManager.shared.musicVolume = loadedMusicVol
        BCSoundManager.shared.isMusicEnabled = music
        BCSoundManager.shared.isVoiceEnabled = voice
        BCHapticManager.shared.isEnabled = haptics
    }

    func resetDefaults() {
        soundEnabled = true
        musicEnabled = true
        musicVolume = .medium
        voiceEnabled = true
        hapticsEnabled = true
        shakeDeviceEnabled = true
    }
}
