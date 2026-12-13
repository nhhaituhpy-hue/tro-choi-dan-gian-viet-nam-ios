import AVFoundation
import Foundation

/// Quản lý toàn bộ 3 kênh âm thanh độc lập trên hàng đợi riêng (`com.baucua.audio`)
/// đảm bảo 0ms giật khung hình trên iPhone & iPad:
/// 1. SFX: Tiếng đậy nắp bát sứ, xáo xúc xắc gỗ, mở nắp, chuông kết quả thường & vỗ tay chúc mừng.
/// 2. BGM: 4 bản hòa tấu sáo trúc không lời nhẹ nhàng, tự động chọn ngẫu nhiên giai điệu khác nhau
///    mỗi khi hết bài (không lặp lại cùng 1 bản liên tiếp), có thể bật/tắt bất cứ lúc nào.
/// 3. Voice: Chỉ phát 1 giọng lồng tiếng chúc mừng rõ ràng (không chồng giọng) khi ra 2 mặt hoặc 3 mặt giống nhau!
final class BCSoundManager: NSObject, AVAudioPlayerDelegate, @unchecked Sendable {
    static let shared = BCSoundManager()

    enum SoundEffect: String, CaseIterable {
        case uiTap = "ui_tap"
        case lidClose = "lid_close"
        case bowlShake = "bowl_shake"
        case lidOpen = "lid_open"
        case resultNormal = "result_normal"
        case cheerDouble = "cheer_double"
        case cheerTriple = "cheer_triple"
    }

    enum VoiceEvent: CaseIterable {
        case doubleCheer
        case tripleCheer

        var fileCandidates: [String] {
            switch self {
            case .doubleCheer: return ["voice_double_a", "voice_double_b"]
            case .tripleCheer: return ["voice_triple_a", "voice_triple_b"]
            }
        }
    }

    private let fluteTrackNames = [
        "bgm_flute_1",
        "bgm_flute_2",
        "bgm_flute_3",
        "bgm_flute_4"
    ]

    private let audioQueue = DispatchQueue(label: "com.baucua.audio", qos: .userInteractive)

    private var _isEnabled: Bool = true
    private var _isMusicEnabled: Bool = true
    private var _musicVolume: MusicVolumeLevel = .medium
    private var _isVoiceEnabled: Bool = true
    private var _isAppActive: Bool = false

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
                if !newValue {
                    self.stopAllVoicesInternal()
                }
            }
        }
    }

    private var playerPools: [SoundEffect: [AVAudioPlayer]] = [:]
    private var poolIndices: [SoundEffect: Int] = [:]

    private var availableFluteURLs: [(name: String, url: URL)] = []
    private var currentFluteTrackName: String?
    private var bgmPlayer: AVAudioPlayer?

    private var voicePlayers: [String: AVAudioPlayer] = [:]
    private var activeVoicePlayer: AVAudioPlayer?
    private var pendingVoiceWorkItem: DispatchWorkItem?
    private var duckRestoreWorkItem: DispatchWorkItem?
    private var voiceVariantCursor: [VoiceEvent: Int] = [:]

    private override init() {
        super.init()
        audioQueue.async { [weak self] in
            self?.configureAudioSession()
            self?.preloadSounds()
            self?.discoverFluteTracks()
            self?.preloadVoices()
        }
    }

    // MARK: - Setup & Preloading

    private func configureAudioSession() {
        #if os(iOS)
        do {
            // .ambient tôn trọng công tắc gạt im lặng (Silent Switch) chuẩn Apple App Store HIG
            try AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default, options: [.mixWithOthers])
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {
            // Không chặn gameplay nếu hệ thống chưa cho kích hoạt audio session
        }
        #endif
    }

    private func preloadSounds() {
        for effect in SoundEffect.allCases {
            guard let url = Bundle.main.url(forResource: effect.rawValue, withExtension: "wav") else {
                continue
            }
            let poolSize = (effect == .uiTap) ? 3 : 2
            var players: [AVAudioPlayer] = []
            for _ in 0..<poolSize {
                if let player = try? AVAudioPlayer(contentsOf: url) {
                    player.prepareToPlay()
                    players.append(player)
                }
            }
            if !players.isEmpty {
                playerPools[effect] = players
                poolIndices[effect] = 0
            }
        }
    }

    private func discoverFluteTracks() {
        availableFluteURLs = fluteTrackNames.compactMap { name in
            guard let url = Bundle.main.url(forResource: name, withExtension: "m4a")
                ?? Bundle.main.url(forResource: name, withExtension: "mp3")
                ?? Bundle.main.url(forResource: name, withExtension: "wav") else {
                return nil
            }
            return (name: name, url: url)
        }

        // Sáo trúc BGM được quản lý chung qua HubFluteBGMPlayer!
    }

    private func preloadVoices() {
        let allNames = Set(VoiceEvent.allCases.flatMap(\.fileCandidates))
        for name in allNames {
            guard let url = Bundle.main.url(forResource: name, withExtension: "mp3")
                    ?? Bundle.main.url(forResource: name, withExtension: "wav") else {
                continue
            }
            if let player = try? AVAudioPlayer(contentsOf: url) {
                player.enableRate = true
                player.prepareToPlay()
                voicePlayers[name] = player
            }
        }
    }

    // MARK: - Random Bamboo Flute BGM Lifecycle & Ducking

    func handleAppSceneActive(_ active: Bool) {
        audioQueue.async { [weak self] in
            guard let self else { return }
            self._isAppActive = active
            if active {
                if self._isMusicEnabled {
                    self.startOrResumeBGMInternal()
                }
            } else {
                self.bgmPlayer?.pause()
                self.stopAllVoicesInternal()
            }
        }
    }

    /// Chuyển ngay sang một giai điệu sáo trúc ngẫu nhiên khác.
    func playNextRandomMelody() {
        HubFluteBGMPlayer.shared.playNextRandomMelody()
    }

    private func startOrResumeBGMInternal() {
        if let player = bgmPlayer {
            if !player.isPlaying {
                player.volume = _musicVolume.gain
                player.play()
            }
        } else {
            playNextRandomFluteTrackInternal()
        }
    }

    private func playNextRandomFluteTrackInternal() {
        guard !availableFluteURLs.isEmpty else { return }

        let pool = availableFluteURLs.count > 1
            ? availableFluteURLs.filter { $0.name != currentFluteTrackName }
            : availableFluteURLs
        guard let nextTrack = pool.randomElement() else { return }

        currentFluteTrackName = nextTrack.name
        bgmPlayer?.stop()

        guard let player = try? AVAudioPlayer(contentsOf: nextTrack.url) else { return }
        player.delegate = self
        player.numberOfLoops = 0 // Chơi trọn 1 bản rồi tự đổi ngẫu nhiên sang giai điệu khác!
        player.volume = 0.0
        player.prepareToPlay()
        bgmPlayer = player

        if _isMusicEnabled && _isAppActive {
            player.play()
            let targetGain = (duckRestoreWorkItem != nil) ? max(0.05, _musicVolume.gain * 0.25) : _musicVolume.gain
            player.setVolume(targetGain, fadeDuration: 0.65)
        }
    }

    // AVAudioPlayerDelegate — Tự động chuyển ngẫu nhiên sang giai điệu sáo trúc khác khi hết bài
    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        audioQueue.async { [weak self] in
            guard let self, player === self.bgmPlayer else { return }
            guard self._isMusicEnabled && self._isAppActive else { return }
            self.playNextRandomFluteTrackInternal()
        }
    }

    private func duckBGMInternal(duration: TimeInterval) {
        guard _isMusicEnabled, let player = bgmPlayer, player.isPlaying else { return }
        duckRestoreWorkItem?.cancel()

        let duckedGain = max(0.05, _musicVolume.gain * 0.25)
        player.setVolume(duckedGain, fadeDuration: 0.16)

        let restoreItem = DispatchWorkItem { [weak self] in
            guard let self, self._isMusicEnabled, let p = self.bgmPlayer else { return }
            self.duckRestoreWorkItem = nil
            p.setVolume(self._musicVolume.gain, fadeDuration: 0.60)
        }
        duckRestoreWorkItem = restoreItem
        audioQueue.asyncAfter(deadline: .now() + max(0.5, duration), execute: restoreItem)
    }

    // MARK: - SFX Playback

    func play(_ effect: SoundEffect, volume: Float = 0.88) {
        audioQueue.async { [weak self] in
            guard let self, self._isEnabled,
                  let players = self.playerPools[effect], !players.isEmpty else { return }
            let idx = self.poolIndices[effect] ?? 0
            let player = players[idx % players.count]
            self.poolIndices[effect] = (idx + 1) % players.count

            player.currentTime = 0
            player.volume = volume
            player.play()
        }
    }

    // MARK: - Clean Single-Track Celebratory Voice-Over (No Overlapping Voices)

    /// Phát duy nhất 1 giọng lồng tiếng chúc mừng rõ ràng (không chồng giọng)
    /// dành riêng cho kết quả đặc biệt: 2 mặt giống nhau hoặc 3 mặt giống nhau.
    func playVoice(_ event: VoiceEvent, delay: TimeInterval = 0, volume: Float = 1.0) {
        audioQueue.async { [weak self] in
            guard let self, self._isVoiceEnabled, self._isAppActive else { return }
            self.stopAllVoicesInternal()

            let work = DispatchWorkItem { [weak self] in
                guard let self, self._isVoiceEnabled, self._isAppActive else { return }
                let candidates = event.fileCandidates
                guard !candidates.isEmpty else { return }

                let cursor = self.voiceVariantCursor[event] ?? 0
                let chosenName = candidates[cursor % candidates.count]
                self.voiceVariantCursor[event] = (cursor + 1) % candidates.count

                guard let player = self.voicePlayers[chosenName] else { return }
                if let current = self.activeVoicePlayer, current.isPlaying {
                    current.stop()
                }
                self.activeVoicePlayer = player
                player.currentTime = 0
                player.rate = 1.04
                player.volume = volume
                player.play()

                HubFluteBGMPlayer.shared.duck(duration: player.duration + 0.30)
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
        if let current = activeVoicePlayer, current.isPlaying {
            current.stop()
        }
        activeVoicePlayer = nil
    }
}
