import Combine
import Foundation

/// Lưu trữ cài đặt Cờ Tướng cục bộ qua `UserDefaults` (100% ngoại tuyến).
@MainActor
final class CTSettingsStore: ObservableObject {
    @Published var soundEnabled: Bool {
        didSet {
            UserDefaults.standard.set(soundEnabled, forKey: Keys.soundEnabled)
            CTSoundManager.shared.isEnabled = soundEnabled
        }
    }

    @Published var musicEnabled: Bool {
        didSet {
            UserDefaults.standard.set(musicEnabled, forKey: Keys.musicEnabled)
            CTSoundManager.shared.isMusicEnabled = musicEnabled
        }
    }

    @Published var musicVolume: MusicVolumeLevel {
        didSet {
            UserDefaults.standard.set(musicVolume.rawValue, forKey: Keys.musicVolume)
            CTSoundManager.shared.musicVolume = musicVolume
        }
    }

    @Published var voiceEnabled: Bool {
        didSet {
            UserDefaults.standard.set(voiceEnabled, forKey: Keys.voiceEnabled)
            CTSoundManager.shared.isVoiceEnabled = voiceEnabled
        }
    }

    @Published var hapticsEnabled: Bool {
        didSet {
            UserDefaults.standard.set(hapticsEnabled, forKey: Keys.hapticsEnabled)
            CTHapticManager.shared.isEnabled = hapticsEnabled
        }
    }

    @Published var pieceScriptStyle: CTPieceScriptStyle {
        didSet {
            UserDefaults.standard.set(pieceScriptStyle.rawValue, forKey: Keys.pieceScriptStyle)
        }
    }

    @Published var timeControl: CTTimeControl {
        didSet {
            UserDefaults.standard.set(timeControl.rawValue, forKey: Keys.timeControl)
        }
    }

    @Published var selectedDifficulty: CTAIDifficulty {
        didSet {
            UserDefaults.standard.set(selectedDifficulty.rawValue, forKey: Keys.selectedDifficulty)
        }
    }

    private enum Keys {
        static let soundEnabled = "cotuong.soundEnabled"
        static let musicEnabled = "dangianviet.hubMusicEnabled"
        static let musicVolume = "dangianviet.hubMusicVolume"
        static let voiceEnabled = "cotuong.voiceEnabled"
        static let hapticsEnabled = "cotuong.hapticsEnabled"
        static let pieceScriptStyle = "cotuong.pieceScriptStyle"
        static let timeControl = "cotuong.timeControl"
        static let selectedDifficulty = "cotuong.selectedDifficulty"
    }

    init() {
        let d = UserDefaults.standard
        let sound = d.object(forKey: Keys.soundEnabled) as? Bool ?? true
        let music = d.object(forKey: Keys.musicEnabled) as? Bool ?? true
        let musicVol = MusicVolumeLevel(rawValue: d.string(forKey: Keys.musicVolume) ?? "") ?? .medium
        let voice = d.object(forKey: Keys.voiceEnabled) as? Bool ?? true
        let haptics = d.object(forKey: Keys.hapticsEnabled) as? Bool ?? true
        let script = CTPieceScriptStyle(rawValue: d.string(forKey: Keys.pieceScriptStyle) ?? "") ?? .traditionalHan
        let time = CTTimeControl(rawValue: d.string(forKey: Keys.timeControl) ?? "") ?? .unlimited
        let diff = CTAIDifficulty(rawValue: d.string(forKey: Keys.selectedDifficulty) ?? "") ?? .medium

        self.soundEnabled = sound
        self.musicEnabled = music
        self.musicVolume = musicVol
        self.voiceEnabled = voice
        self.hapticsEnabled = haptics
        self.pieceScriptStyle = script
        self.timeControl = time
        self.selectedDifficulty = diff

        CTSoundManager.shared.isEnabled = sound
        CTSoundManager.shared.musicVolume = musicVol
        CTSoundManager.shared.isMusicEnabled = music
        CTSoundManager.shared.isVoiceEnabled = voice
        CTHapticManager.shared.isEnabled = haptics
    }

    func resetDefaults() {
        soundEnabled = true
        musicEnabled = true
        musicVolume = .medium
        voiceEnabled = true
        hapticsEnabled = true
        pieceScriptStyle = .traditionalHan
        timeControl = .unlimited
        selectedDifficulty = .medium
    }
}
