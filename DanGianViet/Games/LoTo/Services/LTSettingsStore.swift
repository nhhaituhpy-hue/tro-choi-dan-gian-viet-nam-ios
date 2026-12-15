import Combine
import Foundation

/// Lưu trữ cài đặt Lô Tô cục bộ qua `UserDefaults` (100% ngoại tuyến).
@MainActor
final class LTSettingsStore: ObservableObject {
    @Published var soundEnabled: Bool {
        didSet {
            UserDefaults.standard.set(soundEnabled, forKey: Keys.soundEnabled)
            LTSoundManager.shared.isEnabled = soundEnabled
        }
    }

    @Published var musicEnabled: Bool {
        didSet {
            UserDefaults.standard.set(musicEnabled, forKey: Keys.musicEnabled)
            LTSoundManager.shared.isMusicEnabled = musicEnabled
        }
    }

    @Published var musicVolume: MusicVolumeLevel {
        didSet {
            UserDefaults.standard.set(musicVolume.rawValue, forKey: Keys.musicVolume)
            LTSoundManager.shared.musicVolume = musicVolume
        }
    }

    @Published var voiceEnabled: Bool {
        didSet {
            UserDefaults.standard.set(voiceEnabled, forKey: Keys.voiceEnabled)
            LTSoundManager.shared.isVoiceEnabled = voiceEnabled
        }
    }

    @Published var speakRhymesEnabled: Bool {
        didSet {
            UserDefaults.standard.set(speakRhymesEnabled, forKey: Keys.speakRhymesEnabled)
            LTSoundManager.shared.speakRhymesEnabled = speakRhymesEnabled
        }
    }

    @Published var hapticsEnabled: Bool {
        didSet {
            UserDefaults.standard.set(hapticsEnabled, forKey: Keys.hapticsEnabled)
            LTHapticManager.shared.isEnabled = hapticsEnabled
        }
    }

    @Published var selectedPlayerCount: Int {
        didSet {
            let clamped = min(8, max(2, selectedPlayerCount))
            if clamped != selectedPlayerCount { selectedPlayerCount = clamped }
            UserDefaults.standard.set(clamped, forKey: Keys.selectedPlayerCount)
        }
    }

    @Published var drawSpeed: LTDrawSpeed {
        didSet {
            UserDefaults.standard.set(drawSpeed.rawValue, forKey: Keys.drawSpeed)
        }
    }

    /// Tự động dò & đánh dấu số cho người chơi ngay khi bốc số.
    @Published var autoMarkEnabled: Bool {
        didSet {
            UserDefaults.standard.set(autoMarkEnabled, forKey: Keys.autoMarkEnabled)
        }
    }

    /// Hiển thị câu rao Lô Tô dân gian bên dưới con cờ gỗ.
    @Published var showRhymesBanner: Bool {
        didSet {
            UserDefaults.standard.set(showRhymesBanner, forKey: Keys.showRhymesBanner)
        }
    }

    /// Tên tùy chỉnh cho tối đa 8 người chơi.
    @Published var customNames: [String] {
        didSet {
            UserDefaults.standard.set(customNames, forKey: Keys.customNames)
        }
    }

    private enum Keys {
        static let soundEnabled = "loto.soundEnabled"
        static let musicEnabled = "dangianviet.hubMusicEnabled"
        static let musicVolume = "dangianviet.hubMusicVolume"
        static let voiceEnabled = "loto.voiceEnabled"
        static let speakRhymesEnabled = "loto.speakRhymesEnabled"
        static let hapticsEnabled = "loto.hapticsEnabled"
        static let selectedPlayerCount = "loto.selectedPlayerCount"
        static let drawSpeed = "loto.drawSpeed"
        static let autoMarkEnabled = "loto.autoMarkEnabled"
        static let showRhymesBanner = "loto.showRhymesBanner"
        static let customNames = "loto.customNames"
    }

    init() {
        let d = UserDefaults.standard
        let sound = d.object(forKey: Keys.soundEnabled) as? Bool ?? true
        let music = d.object(forKey: Keys.musicEnabled) as? Bool ?? true
        let musicVol = MusicVolumeLevel(rawValue: d.string(forKey: Keys.musicVolume) ?? "") ?? .medium
        let voice = d.object(forKey: Keys.voiceEnabled) as? Bool ?? true
        let speakRhymes = d.object(forKey: Keys.speakRhymesEnabled) as? Bool ?? false
        let haptics = d.object(forKey: Keys.hapticsEnabled) as? Bool ?? true
        let count = d.object(forKey: Keys.selectedPlayerCount) as? Int ?? 4
        let speed = LTDrawSpeed(rawValue: d.string(forKey: Keys.drawSpeed) ?? "") ?? .normal
        let autoMark = d.object(forKey: Keys.autoMarkEnabled) as? Bool ?? true
        let showRhymes = d.object(forKey: Keys.showRhymesBanner) as? Bool ?? true
        let savedNames = d.stringArray(forKey: Keys.customNames) ?? []

        self.soundEnabled = sound
        self.musicEnabled = music
        self.musicVolume = musicVol
        self.voiceEnabled = voice
        self.speakRhymesEnabled = speakRhymes
        self.hapticsEnabled = haptics
        self.selectedPlayerCount = min(8, max(2, count))
        self.drawSpeed = speed
        self.autoMarkEnabled = autoMark
        self.showRhymesBanner = showRhymes
        self.customNames = savedNames

        LTSoundManager.shared.isEnabled = sound
        LTSoundManager.shared.musicVolume = musicVol
        LTSoundManager.shared.isMusicEnabled = music
        LTSoundManager.shared.isVoiceEnabled = voice
        LTSoundManager.shared.speakRhymesEnabled = speakRhymes
        LTHapticManager.shared.isEnabled = haptics
    }

    func resetDefaults() {
        soundEnabled = true
        musicEnabled = true
        musicVolume = .medium
        voiceEnabled = true
        speakRhymesEnabled = false
        hapticsEnabled = true
        selectedPlayerCount = 4
        drawSpeed = .normal
        autoMarkEnabled = true
        showRhymesBanner = true
        customNames = []
    }
}
