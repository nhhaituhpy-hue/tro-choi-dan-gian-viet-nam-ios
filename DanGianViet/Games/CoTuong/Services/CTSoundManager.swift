import AVFoundation
import Foundation
import UIKit

/// Hiệu ứng âm thanh tiếng quân cờ gỗ & lời hô Chiếu Tướng cho Cờ Tướng (dùng chung nhạc Sáo Trúc với Sảnh Dân Gian Việt).
@MainActor
final class CTSoundManager {
    static let shared = CTSoundManager()

    enum SFX: String, CaseIterable {
        case uiTap = "ui_tap"
        case select = "ct_select"
        case move = "ct_move"
        case capture = "ct_capture"
        case check = "ct_check"
        case victory = "ct_victory"
        case defeat = "ct_defeat"
    }

    enum Voice: String, CaseIterable {
        case chieuTuong = "voice_ct_chieu_tuong"
        case chieuBi = "voice_ct_chieu_bi"
        case hoaCo = "voice_ct_hoa_co"
    }

    var isEnabled: Bool = true
    var isVoiceEnabled: Bool = true

    var isMusicEnabled: Bool {
        get { HubFluteBGMPlayer.shared.isEnabled }
        set { HubFluteBGMPlayer.shared.isEnabled = newValue }
    }

    var musicVolume: MusicVolumeLevel {
        get { HubFluteBGMPlayer.shared.volume }
        set { HubFluteBGMPlayer.shared.volume = newValue }
    }

    private var sfxDataCache: [SFX: Data] = [:]
    private var voiceDataCache: [Voice: Data] = [:]
    private var activePlayers: [AVAudioPlayer] = []
    private var voicePlayer: AVAudioPlayer?

    private init() {
        preloadAssets()
    }

    func playNextRandomMelody() {
        HubFluteBGMPlayer.shared.playNextRandomMelody()
    }

    func handleAppSceneActive(_ isActive: Bool) {
        if !isActive {
            stopVoices()
        }
    }

    func stopVoices() {
        voicePlayer?.stop()
        voicePlayer = nil
    }

    func play(_ sfx: SFX, volume: Float = 0.88) {
        guard isEnabled else { return }
        guard let data = sfxDataCache[sfx] else { return }
        do {
            let player = try AVAudioPlayer(data: data)
            player.volume = volume
            player.prepareToPlay()
            player.play()
            activePlayers.removeAll { !$0.isPlaying }
            activePlayers.append(player)
        } catch {
            // Bỏ qua an toàn
        }
    }

    func playVoice(_ voice: Voice, volume: Float = 0.92) {
        guard isEnabled && isVoiceEnabled else { return }
        guard let data = voiceDataCache[voice] else { return }
        voicePlayer?.stop()
        do {
            let player = try AVAudioPlayer(data: data)
            player.volume = volume
            player.prepareToPlay()
            player.play()
            voicePlayer = player
        } catch {
            voicePlayer = nil
        }
    }

    private func preloadAssets() {
        for sfx in SFX.allCases {
            if let url = locateSound(named: sfx.rawValue, ext: "wav"),
               let data = try? Data(contentsOf: url) {
                sfxDataCache[sfx] = data
            }
        }
        for voice in Voice.allCases {
            if let url = locateSound(named: voice.rawValue, ext: "mp3"),
               let data = try? Data(contentsOf: url) {
                voiceDataCache[voice] = data
            }
        }
    }

    private func locateSound(named name: String, ext: String) -> URL? {
        if let url = Bundle.main.url(forResource: name, withExtension: ext, subdirectory: "Sounds") {
            return url
        }
        return Bundle.main.url(forResource: name, withExtension: ext)
    }
}

/// Phản hồi xúc giác gỗ chân thực cho Cờ Tướng.
@MainActor
final class CTHapticManager {
    static let shared = CTHapticManager()
    var isEnabled: Bool = true

    private let lightImpact = UIImpactFeedbackGenerator(style: .light)
    private let mediumImpact = UIImpactFeedbackGenerator(style: .medium)
    private let heavyImpact = UIImpactFeedbackGenerator(style: .heavy)
    private let notification = UINotificationFeedbackGenerator()

    private init() {}

    func select() {
        guard isEnabled else { return }
        lightImpact.impactOccurred(intensity: 0.55)
    }

    func move() {
        guard isEnabled else { return }
        mediumImpact.impactOccurred(intensity: 0.8)
    }

    func captureOrCheck() {
        guard isEnabled else { return }
        heavyImpact.impactOccurred(intensity: 1.0)
    }

    func gameOver(won: Bool) {
        guard isEnabled else { return }
        notification.notificationOccurred(won ? .success : .warning)
    }
}
