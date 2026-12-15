import Combine
import Foundation

/// Lưu trữ cài đặt & kỷ lục điểm cao Đập Niêu Đất (riêng cho Theo Mạng & 1 Phút) cục bộ qua `UserDefaults`.
@MainActor
final class DNSettingsStore: ObservableObject {
    @Published var soundEnabled: Bool {
        didSet {
            UserDefaults.standard.set(soundEnabled, forKey: Keys.soundEnabled)
            DNSoundManager.shared.isEnabled = soundEnabled
        }
    }

    @Published var musicEnabled: Bool {
        didSet {
            UserDefaults.standard.set(musicEnabled, forKey: Keys.musicEnabled)
            DNSoundManager.shared.isMusicEnabled = musicEnabled
        }
    }

    @Published var musicVolume: MusicVolumeLevel {
        didSet {
            UserDefaults.standard.set(musicVolume.rawValue, forKey: Keys.musicVolume)
            DNSoundManager.shared.musicVolume = musicVolume
        }
    }

    @Published var voiceEnabled: Bool {
        didSet {
            UserDefaults.standard.set(voiceEnabled, forKey: Keys.voiceEnabled)
            DNSoundManager.shared.isVoiceEnabled = voiceEnabled
        }
    }

    @Published var hapticsEnabled: Bool {
        didSet {
            UserDefaults.standard.set(hapticsEnabled, forKey: Keys.hapticsEnabled)
            DNHapticManager.shared.isEnabled = hapticsEnabled
        }
    }

    @Published var selectedPlayRule: DNPlayRule {
        didSet {
            UserDefaults.standard.set(selectedPlayRule.rawValue, forKey: Keys.selectedPlayRule)
        }
    }

    @Published var selectedDifficulty: DNDifficulty {
        didSet {
            UserDefaults.standard.set(selectedDifficulty.rawValue, forKey: Keys.selectedDifficulty)
        }
    }

    @Published var player1Name: String {
        didSet {
            UserDefaults.standard.set(player1Name, forKey: Keys.player1Name)
        }
    }

    @Published var player2Name: String {
        didSet {
            UserDefaults.standard.set(player2Name, forKey: Keys.player2Name)
        }
    }

    @Published var bestLivesScore: Int {
        didSet {
            UserDefaults.standard.set(bestLivesScore, forKey: Keys.bestLivesScore)
        }
    }

    @Published var bestTimedScore: Int {
        didSet {
            UserDefaults.standard.set(bestTimedScore, forKey: Keys.bestTimedScore)
        }
    }

    private enum Keys {
        static let soundEnabled = "dapnieu.soundEnabled"
        static let musicEnabled = "dangianviet.hubMusicEnabled"
        static let musicVolume = "dangianviet.hubMusicVolume"
        static let voiceEnabled = "dapnieu.voiceEnabled"
        static let hapticsEnabled = "dapnieu.hapticsEnabled"
        static let selectedPlayRule = "dapnieu.selectedPlayRule"
        static let selectedDifficulty = "dapnieu.selectedDifficulty"
        static let player1Name = "dapnieu.player1Name"
        static let player2Name = "dapnieu.player2Name"
        static let bestLivesScore = "dapnieu.bestLivesScore"
        static let bestTimedScore = "dapnieu.bestTimedScore"
    }

    init() {
        let d = UserDefaults.standard
        let sound = d.object(forKey: Keys.soundEnabled) as? Bool ?? true
        let music = d.object(forKey: Keys.musicEnabled) as? Bool ?? true
        let musicVol = MusicVolumeLevel(rawValue: d.string(forKey: Keys.musicVolume) ?? "") ?? .medium
        let voice = d.object(forKey: Keys.voiceEnabled) as? Bool ?? true
        let haptics = d.object(forKey: Keys.hapticsEnabled) as? Bool ?? true
        let rule = DNPlayRule(rawValue: d.string(forKey: Keys.selectedPlayRule) ?? "") ?? .lives
        let diff = DNDifficulty(rawValue: d.string(forKey: Keys.selectedDifficulty) ?? "") ?? .easy
        let p1 = d.string(forKey: Keys.player1Name) ?? "Bé"
        let p2 = d.string(forKey: Keys.player2Name) ?? "Ba / Mẹ"
        let bestL = d.integer(forKey: Keys.bestLivesScore)
        let bestT = d.integer(forKey: Keys.bestTimedScore)

        self.soundEnabled = sound
        self.musicEnabled = music
        self.musicVolume = musicVol
        self.voiceEnabled = voice
        self.hapticsEnabled = haptics
        self.selectedPlayRule = rule
        self.selectedDifficulty = diff
        self.player1Name = p1
        self.player2Name = p2
        self.bestLivesScore = bestL
        self.bestTimedScore = bestT

        DNSoundManager.shared.isEnabled = sound
        DNSoundManager.shared.musicVolume = musicVol
        DNSoundManager.shared.isMusicEnabled = music
        DNSoundManager.shared.isVoiceEnabled = voice
        DNHapticManager.shared.isEnabled = haptics
    }

    func bestScore(for rule: DNPlayRule) -> Int {
        switch rule {
        case .lives: return bestLivesScore
        case .timed60s: return bestTimedScore
        }
    }

    func recordSoloScoreIfBest(_ score: Int, for rule: DNPlayRule) -> Bool {
        switch rule {
        case .lives:
            if score > bestLivesScore && score > 0 {
                bestLivesScore = score
                return true
            }
            return false
        case .timed60s:
            if score > bestTimedScore && score > 0 {
                bestTimedScore = score
                return true
            }
            return false
        }
    }

    func resetDefaults() {
        soundEnabled = true
        musicEnabled = true
        musicVolume = .medium
        voiceEnabled = true
        hapticsEnabled = true
        selectedPlayRule = .lives
        selectedDifficulty = .easy
        player1Name = "Bé"
        player2Name = "Ba / Mẹ"
    }
}
