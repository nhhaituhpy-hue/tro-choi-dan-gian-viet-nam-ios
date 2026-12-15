import AVFoundation
import Foundation
import UIKit

/// Hiệu ứng âm thanh & giọng nữ trẻ hô Lô Tô ngắn gọn (`voice_lt_01.mp3`...`voice_lt_90.mp3`),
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
    private var numberVoiceCache: [Int: Data] = [:]
    private var kinhVoiceData: Data?
    private var dongKinhVoiceData: Data?
    private var activePlayers: [AVAudioPlayer] = []
    private var voicePlayer: AVAudioPlayer?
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
        voicePlayer?.stop()
        voicePlayer = nil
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

    /// Hô ngắn gọn con số vừa bốc bằng giọng nữ trẻ MP3 (`17` -> "mười bảy", `48` -> "bốn tám"),
    /// hoặc đọc cả câu rao dân gian nếu người dùng bật tùy chọn trong Cài đặt.
    func speakNumber(_ number: Int) {
        guard isEnabled && isVoiceEnabled else { return }
        stopVoices()

        if !speakRhymesEnabled, let data = numberVoiceCache[number] {
            playVoiceData(data, volume: 0.96, rate: 1.09)
            return
        }

        let text = LTRhymes.spokenPhrase(for: number, includeRhyme: speakRhymesEnabled)
        speakFallbackText(text, rate: 0.52)
    }

    /// Hô chúc mừng bằng giọng nữ trẻ khi có người "Kinh!" thắng ván.
    func speakKinhAnnouncement(winnerNames: [String]) {
        guard isEnabled && isVoiceEnabled else { return }
        stopVoices()
        HubFluteBGMPlayer.shared.duck(duration: 2.6)

        if winnerNames.count > 1, let data = dongKinhVoiceData {
            playVoiceData(data, volume: 0.96, rate: 1.08)
            return
        }
        if let data = kinhVoiceData {
            playVoiceData(data, volume: 0.96, rate: 1.08)
            return
        }

        let announcement = winnerNames.count > 1 ? "Đồng kinh rồi!" : "Kinh rồi! Chúc mừng chiến thắng!"
        speakFallbackText(announcement, rate: 0.52)
    }

    private func playVoiceData(_ data: Data, volume: Float, rate: Float) {
        do {
            let player = try AVAudioPlayer(data: data)
            player.enableRate = true
            player.rate = rate
            player.volume = volume
            player.prepareToPlay()
            player.play()
            voicePlayer = player
        } catch {
            voicePlayer = nil
        }
    }

    private func speakFallbackText(_ text: String, rate: Float) {
        let utterance = AVSpeechUtterance(string: text)
        let viVoices = AVSpeechSynthesisVoice.speechVoices().filter { $0.language.lowercased().hasPrefix("vi") }
        let femaleVoice = viVoices.first { $0.gender == .female } ?? AVSpeechSynthesisVoice(language: "vi-VN")
        utterance.voice = femaleVoice
        utterance.rate = rate
        utterance.pitchMultiplier = 1.22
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
        for n in 1...90 {
            let name = String(format: "voice_lt_%02d", n)
            if let url = locateSound(named: name, ext: "mp3"),
               let data = try? Data(contentsOf: url) {
                numberVoiceCache[n] = data
            }
        }
        if let url = locateSound(named: "voice_lt_kinh", ext: "mp3") {
            kinhVoiceData = try? Data(contentsOf: url)
        }
        if let url = locateSound(named: "voice_lt_dong_kinh", ext: "mp3") {
            dongKinhVoiceData = try? Data(contentsOf: url)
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
