import AVFoundation
import Foundation
import UIKit

/// Quản lý âm thanh hội làng (vung gậy tre, "BỐP!", vỡ niêu loảng xoảng, hụt gậy, mở quà, trống thắng)
/// & giọng nữ trẻ tiếng Việt (`vi-VN-HoaiMyNeural` MP3) chỉ phát ở mốc chuỗi 5, 10, 15, 20... và khi kết thúc ván!
@MainActor
final class DNSoundManager {
    static let shared = DNSoundManager()

    enum SFX: String, CaseIterable {
        case uiTap = "ui_tap"
        case whoosh = "dn_whoosh"
        case bopHit = "dn_bop_hit"
        case shardsClatter = "dn_shards_clatter"
        case goldClatter = "dn_gold_clatter"
        case potSmash = "dn_pot_smash"
        case goldSmash = "dn_gold_smash"
        case strawPoof = "dn_straw_poof"
        case missWhiff = "dn_miss_whiff"
        case giftUnlock = "dn_gift_unlock"
        case victory = "dn_victory"
    }

    enum Voice: String, CaseIterable {
        case streak5A = "voice_dn_streak_5_a"
        case streak5B = "voice_dn_streak_5_b"
        case streak10A = "voice_dn_streak_10_a"
        case streak10B = "voice_dn_streak_10_b"
        case healA = "voice_dn_heal_a"
        case healB = "voice_dn_heal_b"
        case bonusTimeA = "voice_dn_bonus_time_a"
        case bonusTimeB = "voice_dn_bonus_time_b"
        case streak15A = "voice_dn_streak_15_a"
        case streak15B = "voice_dn_streak_15_b"
        case streak20A = "voice_dn_streak_20_a"
        case streak20B = "voice_dn_streak_20_b"
        case win3StarA = "voice_dn_win_3star_a"
        case win3StarB = "voice_dn_win_3star_b"
        case winGoodA = "voice_dn_win_good_a"
        case winGoodB = "voice_dn_win_good_b"
        case win2P = "voice_dn_win_2p"
        case draw2P = "voice_dn_draw_2p"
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
    private var lastVoiceByGroup: [String: Voice] = [:]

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
            // Bỏ qua an toàn nếu thiết bị không sẵn sàng âm thanh
        }
    }

    /// Chỉ phát giọng nữ trẻ ở đúng các mốc chuỗi bội số của 5 (5, 10, 15, 20, 25...).
    func playStreakMilestoneVoice(streak: Int, healedLife: Bool, addedBonusTime: Bool = false) {
        guard streak > 0 && streak % 5 == 0 else { return }

        if healedLife {
            playAlternating(group: "heal", choices: [.healA, .healB])
            return
        }

        if addedBonusTime {
            playAlternating(group: "bonusTime", choices: [.bonusTimeA, .bonusTimeB])
            return
        }

        switch streak {
        case 5:
            playAlternating(group: "s5", choices: [.streak5A, .streak5B])
        case 10:
            playAlternating(group: "s10", choices: [.streak10A, .streak10B])
        case 15:
            playAlternating(group: "s15", choices: [.streak15A, .streak15B])
        default:
            playAlternating(group: "s20", choices: [.streak20A, .streak20B])
        }
    }

    /// Phát giọng nữ trẻ chúc mừng khi kết thúc ván chơi Đập Niêu.
    func playFinishVoice(isTwoPlayers: Bool, isDraw: Bool, stars: Int) {
        if isTwoPlayers {
            playVoice(isDraw ? .draw2P : .win2P)
        } else if stars >= 3 {
            playAlternating(group: "win3", choices: [.win3StarA, .win3StarB])
        } else {
            playAlternating(group: "winGood", choices: [.winGoodA, .winGoodB])
        }
    }

    private func playAlternating(group: String, choices: [Voice]) {
        guard !choices.isEmpty else { return }
        let pool = choices.count > 1 ? choices.filter { $0 != lastVoiceByGroup[group] } : choices
        let chosen = pool.randomElement() ?? choices[0]
        lastVoiceByGroup[group] = chosen
        playVoice(chosen)
    }

    private func playVoice(_ voice: Voice, volume: Float = 0.94) {
        guard isEnabled && isVoiceEnabled else { return }
        guard let data = voiceDataCache[voice] else { return }
        voicePlayer?.stop()
        HubFluteBGMPlayer.shared.duck(duration: 2.2)
        do {
            let player = try AVAudioPlayer(data: data)
            player.enableRate = true
            player.rate = 1.09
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
        lightImpact.impactOccurred(intensity: 0.55)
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
        mediumImpact.impactOccurred(intensity: 0.68)
    }

    func victory() {
        guard isEnabled else { return }
        notification.notificationOccurred(.success)
    }
}
