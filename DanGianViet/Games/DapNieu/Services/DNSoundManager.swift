import AVFoundation
import Foundation
import UIKit

/// Quản lý âm thanh hội làng (tiếng vung gậy tre, vỡ niêu đất, niêu vàng, niêu rơm, trống chiến thắng)
/// & giọng khen ngợi tiếng Việt thân thiện cho bé.
@MainActor
final class DNSoundManager {
    static let shared = DNSoundManager()

    enum SFX: String, CaseIterable {
        case uiTap = "ui_tap"
        case whoosh = "dn_whoosh"
        case potSmash = "dn_pot_smash"
        case goldSmash = "dn_gold_smash"
        case strawPoof = "dn_straw_poof"
        case victory = "dn_victory"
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
    private var activePlayers: [AVAudioPlayer] = []
    private let speechSynthesizer = AVSpeechSynthesizer()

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
        if speechSynthesizer.isSpeaking || speechSynthesizer.isPaused {
            speechSynthesizer.stopSpeaking(at: .immediate)
        }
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
            // Bỏ qua an toàn nếu thiết bị không sẵn sàng âm thanh
        }
    }

    /// Đọc lời khen cổ vũ vui tươi bằng giọng tiếng Việt (`vi-VN`).
    func speakCheer(_ text: String) {
        guard isEnabled && isVoiceEnabled else { return }
        stopVoices()
        HubFluteBGMPlayer.shared.duck(duration: 2.0)
        let utterance = AVSpeechUtterance(string: text)
        if let viVoice = AVSpeechSynthesisVoice(language: "vi-VN") {
            utterance.voice = viVoice
        }
        utterance.rate = 0.50
        utterance.pitchMultiplier = 1.08
        utterance.volume = 0.94
        speechSynthesizer.speak(utterance)
    }

    private func preloadAssets() {
        for sfx in SFX.allCases {
            if let url = locateSound(named: sfx.rawValue, ext: "wav"),
               let data = try? Data(contentsOf: url) {
                sfxDataCache[sfx] = data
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

/// Phản hồi xúc giác sống động khi vung gậy và đập vỡ niêu đất.
@MainActor
final class DNHapticManager {
    static let shared = DNHapticManager()
    var isEnabled: Bool = true

    private let lightImpact = UIImpactFeedbackGenerator(style: .light)
    private let mediumImpact = UIImpactFeedbackGenerator(style: .medium)
    private let heavyImpact = UIImpactFeedbackGenerator(style: .heavy)
    private let notification = UINotificationFeedbackGenerator()

    private init() {}

    func tap() {
        guard isEnabled else { return }
        lightImpact.impactOccurred(intensity: 0.6)
    }

    func swingMiss() {
        guard isEnabled else { return }
        lightImpact.impactOccurred(intensity: 0.5)
    }

    func potSmash() {
        guard isEnabled else { return }
        heavyImpact.impactOccurred(intensity: 0.95)
    }

    func goldSmash() {
        guard isEnabled else { return }
        notification.notificationOccurred(.success)
    }

    func strawPoof() {
        guard isEnabled else { return }
        mediumImpact.impactOccurred(intensity: 0.65)
    }

    func victory() {
        guard isEnabled else { return }
        notification.notificationOccurred(.success)
    }
}
