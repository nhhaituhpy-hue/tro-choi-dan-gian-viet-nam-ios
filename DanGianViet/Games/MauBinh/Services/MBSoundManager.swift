import AVFoundation
import Foundation

/// Quản lý 3 kênh âm thanh độc lập trên hàng đợi nền (`com.maubinh.audio`):
/// 1. SFX: Chia bài, chọn bài, đổi lá, so từng chi, sập làng, thắng/thua ván.
/// 2. BGM: Dùng chung 4 bản hòa tấu Sáo Trúc qua `HubFluteBGMPlayer.shared` (không tạo nhạc nền chồng).
/// 3. Voice: Lồng tiếng 1 giọng nữ Việt Nam sạch (không chồng giọng) cho các pha đặc biệt: Tới Trắng, Binh Lủng, Sập 3 Chi, Sập Làng, Thùng Phá Sảnh, Tứ Quý, Sám Cô Chi Đầu, Thắng Đậm.
final class MBSoundManager: NSObject, @unchecked Sendable {
    static let shared = MBSoundManager()

    enum SoundEffect: String, CaseIterable {
        case uiTap = "ui_tap"
        case cardSelect = "card_select"
        case cardSwap = "mb_swap"
        case cardDeal = "card_deal"
        case cardPlay = "card_play"
        case compareChi = "mb_compare_chi"
        case sapLang = "mb_sap_lang"
        case cardChop = "card_chop"
        case cardWin = "card_win"
        case cardLose = "card_lose"
    }

    enum VoiceEvent: String, CaseIterable {
        case toiTrang = "voice_mb_toi_trang"
        case binhLung = "voice_mb_binh_lung"
        case sapBaChi = "voice_mb_sap_ba_chi"
        case sapLang = "voice_mb_sap_lang"
        case thungPhaSanh = "voice_mb_thung_pha_sanh"
        case tuQuy = "voice_mb_tu_quy"
        case samChiDau = "voice_mb_sam_chi_dau"
        case win = "voice_mb_win"
    }

    private let audioQueue = DispatchQueue(label: "com.maubinh.audio", qos: .userInteractive)

    private var _isEnabled = true
    private var _isVoiceEnabled = true
    private var _isAppActive = false

    var isEnabled: Bool {
        get { audioQueue.sync { _isEnabled } }
        set { audioQueue.async { self._isEnabled = newValue } }
    }

    var isMusicEnabled: Bool {
        get { HubFluteBGMPlayer.shared.isEnabled }
        set { HubFluteBGMPlayer.shared.isEnabled = newValue }
    }

    var musicVolume: MusicVolumeLevel {
        get { HubFluteBGMPlayer.shared.volume }
        set { HubFluteBGMPlayer.shared.volume = newValue }
    }

    var isVoiceEnabled: Bool {
        get { audioQueue.sync { _isVoiceEnabled } }
        set {
            audioQueue.async { [weak self] in
                guard let self else { return }
                self._isVoiceEnabled = newValue
                if !newValue { self.stopAllVoicesInternal() }
            }
        }
    }

    private var playerPools: [SoundEffect: [AVAudioPlayer]] = [:]
    private var poolIndices: [SoundEffect: Int] = [:]
    private var voicePlayers: [VoiceEvent: AVAudioPlayer] = [:]
    private var activeVoicePlayer: AVAudioPlayer?
    private var pendingVoiceWorkItem: DispatchWorkItem?

    private override init() {
        super.init()
        audioQueue.async { [weak self] in
            self?.configureAudioSession()
            self?.preloadSounds()
            self?.preloadVoices()
        }
    }

    private func configureAudioSession() {
        #if os(iOS)
        do {
            try AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default, options: [.mixWithOthers])
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {}
        #endif
    }

    private func preloadSounds() {
        for effect in SoundEffect.allCases {
            guard let url = Bundle.main.url(forResource: effect.rawValue, withExtension: "wav") else { continue }
            let poolSize = (effect == .cardSelect || effect == .cardSwap || effect == .cardDeal) ? 4 : 2
            var players: [AVAudioPlayer] = []
            for _ in 0..<poolSize {
                if let p = try? AVAudioPlayer(contentsOf: url) {
                    p.prepareToPlay()
                    players.append(p)
                }
            }
            if !players.isEmpty {
                playerPools[effect] = players
                poolIndices[effect] = 0
            }
        }
    }

    private func preloadVoices() {
        for ev in VoiceEvent.allCases {
            guard let url = Bundle.main.url(forResource: ev.rawValue, withExtension: "mp3")
                ?? Bundle.main.url(forResource: ev.rawValue, withExtension: "wav") else { continue }
            if let p = try? AVAudioPlayer(contentsOf: url) {
                p.enableRate = true
                p.prepareToPlay()
                voicePlayers[ev] = p
            }
        }
    }

    func handleAppSceneActive(_ active: Bool) {
        audioQueue.async { [weak self] in
            guard let self else { return }
            self._isAppActive = active
            if !active {
                self.stopAllVoicesInternal()
            }
        }
    }

    func playNextRandomMelody() {
        HubFluteBGMPlayer.shared.playNextRandomMelody()
    }

    func play(_ effect: SoundEffect, volume: Float = 0.85) {
        audioQueue.async { [weak self] in
            guard let self, self._isEnabled,
                  let players = self.playerPools[effect], !players.isEmpty else { return }
            let idx = self.poolIndices[effect] ?? 0
            let p = players[idx % players.count]
            self.poolIndices[effect] = (idx + 1) % players.count
            p.currentTime = 0
            p.volume = volume
            p.play()
        }
    }

    func playVoice(_ event: VoiceEvent, delay: TimeInterval = 0, volume: Float = 0.98) {
        audioQueue.async { [weak self] in
            guard let self, self._isVoiceEnabled, self._isAppActive else { return }
            self.stopAllVoicesInternal()

            let work = DispatchWorkItem { [weak self] in
                guard let self, self._isVoiceEnabled, self._isAppActive,
                      let p = self.voicePlayers[event] else { return }
                if let cur = self.activeVoicePlayer, cur.isPlaying { cur.stop() }
                self.activeVoicePlayer = p
                p.currentTime = 0
                p.rate = 1.04
                p.volume = volume
                p.play()
                HubFluteBGMPlayer.shared.duck(duration: p.duration + 0.30)
            }
            self.pendingVoiceWorkItem = work
            if delay <= 0.001 {
                work.perform()
            } else {
                self.audioQueue.asyncAfter(deadline: .now() + delay, execute: work)
            }
        }
    }

    func stopVoices() {
        audioQueue.async { [weak self] in
            self?.stopAllVoicesInternal()
        }
    }

    private func stopAllVoicesInternal() {
        pendingVoiceWorkItem?.cancel()
        pendingVoiceWorkItem = nil
        if let cur = activeVoicePlayer, cur.isPlaying { cur.stop() }
        activeVoicePlayer = nil
    }
}
