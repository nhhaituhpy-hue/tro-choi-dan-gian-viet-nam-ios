import AVFoundation
import Foundation

/// Quản lý 3 kênh âm thanh độc lập trên hàng đợi nền (`com.tienlen.audio`):
/// 1. SFX: Chia bài, chọn bài, đánh bài, bỏ lượt, chặt heo trống chiêng, thắng/thua ván.
/// 2. BGM: 4 bản hòa tấu sáo trúc không lời đổi giai điệu ngẫu nhiên (đồng bộ chuỗi game dân gian).
/// 3. Voice: Lồng tiếng 1 giọng sạch (không chồng giọng) cho các pha đặc biệt: Chặt Heo, Chặt Đôi Heo, Chặt Chồng, Tới Trắng, Về Nhất, Úng Heo.
final class TLSoundManager: NSObject, AVAudioPlayerDelegate, @unchecked Sendable {
    static let shared = TLSoundManager()

    enum SoundEffect: String, CaseIterable {
        case uiTap = "ui_tap"
        case cardSelect = "card_select"
        case cardPlay = "card_play"
        case cardDeal = "card_deal"
        case cardPass = "card_pass"
        case cardChop = "card_chop"
        case cardWin = "card_win"
        case cardLose = "card_lose"
    }

    enum VoiceEvent: String, CaseIterable {
        case chatHeo = "voice_chat_heo"
        case chatDoiHeo = "voice_chat_doi_heo"
        case chatChong = "voice_chat_chong"
        case toiTrang = "voice_toi_trang"
        case nhat = "voice_nhat"
        case ungHeo = "voice_ung_heo"
    }

    private let audioQueue = DispatchQueue(label: "com.tienlen.audio", qos: .userInteractive)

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
            let poolSize = (effect == .cardSelect || effect == .cardPlay) ? 4 : 2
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

    /// BGM sáo trúc được quản lý duy nhất qua HubFluteBGMPlayer (không tạo bản phát nhạc nền thứ 2).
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
