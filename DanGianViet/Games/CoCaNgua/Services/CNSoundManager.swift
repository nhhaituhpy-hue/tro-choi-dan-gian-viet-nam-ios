import AVFoundation
import Foundation
import UIKit

/// Hiệu ứng âm thanh & lời thoại lễ hội cho Cờ Cá Ngựa (dùng chung nhạc sáo trúc với Sảnh Dân Gian Việt).
@MainActor
final class CNSoundManager {
    static let shared = CNSoundManager()

    enum SFX: String, CaseIterable {
        case uiTap = "ui_tap"
        case diceRoll = "cn_dice_roll"
        case horseHop = "cn_horse_hop"
        case deploy = "cn_deploy"
        case kick = "cn_kick"
        case homeStep = "cn_home_step"
        case victory = "cn_victory"
    }

    enum Voice: String, CaseIterable {
        case daNgua = "voice_cn_da_ngua"
        case veChuong = "voice_cn_ve_chuong"
        case chienThang = "voice_cn_chien_thang"
        case xuatQuan = "voice_cn_xuat_quan"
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

    func playVoice(_ voice: Voice, volume: Float = 0.92) {
        guard isEnabled && isVoiceEnabled else { return }
        guard let data = voiceDataCache[voice] else { return }
        // Luôn dừng lời thoại trước đó để không bao giờ xen giọng vào nhau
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

/// Phản hồi xúc giác nhẹ nhàng cho Cờ Cá Ngựa.
@MainActor
final class CNHapticManager {
    static let shared = CNHapticManager()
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

    func diceLand() {
        guard isEnabled else { return }
        mediumImpact.impactOccurred(intensity: 0.85)
    }

    func hop() {
        guard isEnabled else { return }
        lightImpact.impactOccurred(intensity: 0.45)
    }

    func kick() {
        guard isEnabled else { return }
        heavyImpact.impactOccurred(intensity: 1.0)
    }

    func victory() {
        guard isEnabled else { return }
        notification.notificationOccurred(.success)
    }
}
