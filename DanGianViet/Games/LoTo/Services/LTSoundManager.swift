import AVFoundation
import Foundation
import UIKit

/// Hiệu ứng âm thanh & giọng hô Lô Tô tiếng Việt (`AVSpeechSynthesizer` `vi-VN`),
/// dùng chung 4 bản hòa tấu Sáo Trúc với Sảnh Dân Gian Việt.
@MainActor
final class LTSoundManager {
    static let shared = LTSoundManager()

    enum SFX: String, CaseIterable {
        case uiTap = "ui_tap"
        case bagShake = "lt_bag_shake"
        case tokenPop = "lt_token_pop"
        case mark = "lt_mark"
        case nearWin = "lt_near_win"
        case kinhWin = "lt_kinh_win"
    }

    var isEnabled: Bool = true
    var isVoiceEnabled: Bool = true
    var speakRhymesEnabled: Bool = false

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

    func play(_ sfx: SFX, volume: Float = 0.85) {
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

    /// Đọc hô con số vừa bốc bằng giọng tiếng Việt (`vi-VN`), tự ngắt câu cũ nếu bốc nhanh.
    func speakNumber(_ number: Int) {
        guard isEnabled && isVoiceEnabled else { return }
        stopVoices()
        let text = LTRhymes.spokenPhrase(for: number, includeRhyme: speakRhymesEnabled)
        speakText(text, rate: speakRhymesEnabled ? 0.50 : 0.48)
    }

    /// Hô chúc mừng khi có người "Kinh!" thắng ván.
    func speakKinhAnnouncement(winnerNames: [String]) {
        guard isEnabled && isVoiceEnabled else { return }
        stopVoices()
        HubFluteBGMPlayer.shared.duck(duration: 2.8)
        let announcement: String
        if winnerNames.count == 1, let name = winnerNames.first {
            announcement = "Kinh rồi! Chúc mừng \(name) thắng ván!"
        } else if winnerNames.count > 1 {
            announcement = "Đồng Kinh rồi! Chúc mừng \(winnerNames.joined(separator: " và "))!"
        } else {
            announcement = "Kinh rồi! Chúc mừng chiến thắng!"
        }
        speakText(announcement, rate: 0.49)
    }

    private func speakText(_ text: String, rate: Float) {
        let utterance = AVSpeechUtterance(string: text)
        if let viVoice = AVSpeechSynthesisVoice(language: "vi-VN") {
            utterance.voice = viVoice
        }
        utterance.rate = rate
        utterance.pitchMultiplier = 1.04
        utterance.volume = 0.95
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

/// Phản hồi xúc giác nhẹ nhàng cho Lô Tô Việt Nam.
@MainActor
final class LTHapticManager {
    static let shared = LTHapticManager()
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

    func tokenDraw() {
        guard isEnabled else { return }
        mediumImpact.impactOccurred(intensity: 0.85)
    }

    func markCell() {
        guard isEnabled else { return }
        lightImpact.impactOccurred(intensity: 0.72)
    }

    func nearWin() {
        guard isEnabled else { return }
        heavyImpact.impactOccurred(intensity: 0.85)
    }

    func kinhVictory() {
        guard isEnabled else { return }
        notification.notificationOccurred(.success)
    }

    func invalidTap() {
        guard isEnabled else { return }
        notification.notificationOccurred(.warning)
    }
}
