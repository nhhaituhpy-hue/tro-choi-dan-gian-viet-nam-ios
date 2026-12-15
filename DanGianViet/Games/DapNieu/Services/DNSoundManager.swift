import AVFoundation
import Foundation
import UIKit

/// Quản lý âm thanh hội làng (vung gậy tre, vỡ niêu đất, niêu vàng, niêu rơm, hụt gậy, mở quà mới, trống thắng)
/// & kho lời khen tiếng Việt đa dạng (cơ chế túi xáo trộn chống lặp câu!).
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

    enum CheerCategory: Hashable {
        case goldHit
        case bullseyeOrCombo
        case newGift
        case healLife
        case strawDummy
        case missEncourage
        case victoryThreeStar
        case victoryGood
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

    /// Túi câu thoại xáo trộn theo từng nhóm để KHÔNG BAO GIỜ đọc trùng câu liên tiếp!
    private var cheerBags: [CheerCategory: [String]] = [:]
    private var lastSpokenLine: [CheerCategory: String] = [:]
    private var lastCheerTimestamp: Date = .distantPast

    private static let cheerPools: [CheerCategory: [String]] = [
        .goldHit: [
            "Ồ! Niêu vàng lấp lánh luôn!",
            "Quá đỉnh! Trúng ngay kho báu!",
            "Woa! Niêu vàng vỡ tan tành rồi!",
            "Hay quá! Kho báu về tay rồi nè!",
            "Rực rỡ quá! Thưởng lớn rồi!",
            "Xuất sắc! Niêu vàng không thoát nổi!",
            "Đập phát nào chất phát đó luôn!"
        ],
        .bullseyeOrCombo: [
            "Đập chuẩn quá trời ơi!",
            "Mắt tinh tay nhanh quá đi!",
            "Bách phát bách trúng luôn nè!",
            "Vỡ giòn tan, nghe quá đã!",
            "Đỉnh cao hội làng luôn rồi!",
            "Chuỗi đập siêu đỉnh!",
            "Càng đánh càng hăng nè!"
        ],
        .newGift: [
            "Oa! Mở được quà mới rồi!",
            "Thêm món quà tuổi thơ mới nè!",
            "Quà mới siêu dễ thương luôn!",
            "Sưu tầm thêm quà hội làng rồi!"
        ],
        .healLife: [
            "Tuyệt vời! Trúng mười niêu liên tiếp, hồi lại một mạng rồi!",
            "Quá tài luôn! Cộng thêm một trái tim nữa nè!",
            "Đỉnh cao! Tự hồi thêm một mạng rồi đó!"
        ],
        .strawDummy: [
            "Ủa, toàn rơm không à!",
            "Bụp một cái, bay đầy rơm luôn!",
            "Hi hi, niêu rơm đánh lừa rồi!",
            "Rơm bay phấp phới luôn nè!"
        ],
        .missEncourage: [
            "Suýt trúng rồi, cố lên nhé!",
            "Hụt nhẹ một chút thôi, thử lại nào!",
            "Gần trúng lắm rồi đó!",
            "Canh thêm xíu nữa là vỡ ngay!"
        ],
        .victoryThreeStar: [
            "Xuất sắc quá! Ba ngôi sao vàng rực rỡ!",
            "Quá tài luôn! Xứng danh trạng nguyên đập niêu!",
            "Siêu đỉnh hội làng! Ba sao vàng trọn vẹn!"
        ],
        .victoryGood: [
            "Giỏi lắm! Hoàn thành hội đập niêu rồi!",
            "Vui quá! Chơi thêm ván nữa săn ba sao nhé!",
            "Khá lắm! Đập thêm ván nữa phá kỷ lục nào!"
        ]
    ]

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

    /// Chọn ngẫu nhiên 1 câu thoại mới từ túi xáo trộn (không lặp lại câu vừa đọc) và có giãn nhịp tự nhiên.
    func speakRandomCheer(_ category: CheerCategory, force: Bool = false) {
        guard isEnabled && isVoiceEnabled else { return }
        let now = Date()
        if !force && now.timeIntervalSince(lastCheerTimestamp) < 2.2 {
            return
        }
        guard let line = nextLine(for: category) else { return }
        lastCheerTimestamp = now
        speakCheer(line)
    }

    /// Đọc 1 câu thoại cụ thể (ví dụ tên người chiến thắng 2 người).
    func speakCheer(_ text: String) {
        guard isEnabled && isVoiceEnabled else { return }
        stopVoices()
        HubFluteBGMPlayer.shared.duck(duration: 2.0)
        let utterance = AVSpeechUtterance(string: text)
        if let viVoice = AVSpeechSynthesisVoice(language: "vi-VN") {
            utterance.voice = viVoice
        }
        utterance.rate = 0.50
        utterance.pitchMultiplier = 1.07
        utterance.volume = 0.94
        speechSynthesizer.speak(utterance)
    }

    private func nextLine(for category: CheerCategory) -> String? {
        guard let pool = Self.cheerPools[category], !pool.isEmpty else { return nil }
        var bag = cheerBags[category] ?? []
        if bag.isEmpty {
            bag = pool.shuffled()
            // Tránh phát lại đúng câu cuối của vòng trước
            if let last = lastSpokenLine[category], bag.count > 1, bag.first == last {
                bag.swapAt(0, bag.count - 1)
            }
        }
        let chosen = bag.removeFirst()
        cheerBags[category] = bag
        lastSpokenLine[category] = chosen
        return chosen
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
