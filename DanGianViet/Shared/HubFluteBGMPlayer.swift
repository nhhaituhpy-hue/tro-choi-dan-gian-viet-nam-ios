import AVFoundation
import Foundation

/// Mức âm lượng nhạc nền dân gian dùng chung cho toàn bộ ứng dụng.
enum MusicVolumeLevel: String, Codable, CaseIterable, Identifiable, Sendable {
    case low
    case medium
    case high

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .low: return "Nhỏ"
        case .medium: return "Vừa"
        case .high: return "Lớn"
        }
    }

    var gain: Float {
        switch self {
        case .low: return 0.16
        case .medium: return 0.28
        case .high: return 0.44
        }
    }
}

/// Trình phát nhạc nền Sáo Trúc Không Lời hợp nhất (4 giai điệu đổi ngẫu nhiên) cho Sảnh Chính, Bầu Cua & Tiến Lên,
/// tự động nhường kênh âm thanh khi người chơi mở Ô Ăn Quan (phát nhạc làng quê riêng) để KHÔNG BAO GIỜ bị phát 2 nhạc chồng nhau!
final class HubFluteBGMPlayer: NSObject, AVAudioPlayerDelegate, @unchecked Sendable {
    static let shared = HubFluteBGMPlayer()

    private let fluteTrackNames = ["bgm_flute_1", "bgm_flute_2", "bgm_flute_3", "bgm_flute_4"]
    private let queue = DispatchQueue(label: "com.dangianviet.bgm", qos: .userInteractive)

    private var _isEnabled = true
    private var _volume: MusicVolumeLevel = .medium
    private var _isSceneActive = true
    private var _isSuspendedForOAnQuan = false

    private var tracks: [(name: String, url: URL)] = []
    private var currentTrackName: String?
    private var player: AVAudioPlayer?
    private var uiTapPlayer: AVAudioPlayer?
    private var duckRestoreWork: DispatchWorkItem?

    var isEnabled: Bool {
        get { queue.sync { _isEnabled } }
        set {
            queue.async { [weak self] in
                guard let self else { return }
                self._isEnabled = newValue
                UserDefaults.standard.set(newValue, forKey: "dangianviet.hubMusicEnabled")
                self.syncPlaybackInternal()
            }
        }
    }

    var volume: MusicVolumeLevel {
        get { queue.sync { _volume } }
        set {
            queue.async { [weak self] in
                guard let self else { return }
                self._volume = newValue
                UserDefaults.standard.set(newValue.rawValue, forKey: "dangianviet.hubMusicVolume")
                if self.duckRestoreWork == nil {
                    self.player?.setVolume(newValue.gain, fadeDuration: 0.25)
                }
            }
        }
    }

    private override init() {
        super.init()
        let savedEnabled = UserDefaults.standard.object(forKey: "dangianviet.hubMusicEnabled") as? Bool ?? true
        let savedVolRaw = UserDefaults.standard.string(forKey: "dangianviet.hubMusicVolume") ?? MusicVolumeLevel.medium.rawValue
        _isEnabled = savedEnabled
        _volume = MusicVolumeLevel(rawValue: savedVolRaw) ?? .medium
        queue.async { [weak self] in
            self?.configureSession()
            self?.discoverTracks()
        }
    }

    private func configureSession() {
        #if os(iOS)
        do {
            try AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default, options: [.mixWithOthers])
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {}
        #endif
    }

    private func discoverTracks() {
        tracks = fluteTrackNames.compactMap { name in
            guard let url = Bundle.main.url(forResource: name, withExtension: "wav") else { return nil }
            return (name, url)
        }
        if let tapURL = Bundle.main.url(forResource: "ui_tap", withExtension: "wav"),
           let tap = try? AVAudioPlayer(contentsOf: tapURL) {
            tap.prepareToPlay()
            uiTapPlayer = tap
        }
        syncPlaybackInternal()
    }

    func playUITap() {
        queue.async { [weak self] in
            guard let p = self?.uiTapPlayer else { return }
            p.currentTime = 0
            p.volume = 0.65
            p.play()
        }
    }

    func setSceneActive(_ active: Bool) {
        queue.async { [weak self] in
            guard let self else { return }
            self._isSceneActive = active
            self.syncPlaybackInternal()
        }
    }

    func setSuspendedForOAnQuan(_ suspended: Bool) {
        queue.async { [weak self] in
            guard let self else { return }
            self._isSuspendedForOAnQuan = suspended
            self.syncPlaybackInternal()
        }
    }

    func playNextRandomMelody() {
        queue.async { [weak self] in
            guard let self, self._isEnabled, self._isSceneActive, !self._isSuspendedForOAnQuan else { return }
            self.playNextTrackInternal()
        }
    }

    func duck(duration: TimeInterval) {
        queue.async { [weak self] in
            guard let self, self._isEnabled, let p = self.player, p.isPlaying else { return }
            self.duckRestoreWork?.cancel()
            p.setVolume(max(0.05, self._volume.gain * 0.25), fadeDuration: 0.16)
            let work = DispatchWorkItem { [weak self] in
                guard let self, self._isEnabled, let pl = self.player else { return }
                self.duckRestoreWork = nil
                pl.setVolume(self._volume.gain, fadeDuration: 0.55)
            }
            self.duckRestoreWork = work
            self.queue.asyncAfter(deadline: .now() + max(0.5, duration), execute: work)
        }
    }

    private func syncPlaybackInternal() {
        let shouldPlay = _isEnabled && _isSceneActive && !_isSuspendedForOAnQuan
        if shouldPlay {
            if let p = player {
                if !p.isPlaying {
                    p.volume = _volume.gain
                    p.play()
                }
            } else {
                playNextTrackInternal()
            }
        } else {
            player?.pause()
        }
    }

    private func playNextTrackInternal() {
        guard !tracks.isEmpty else { return }
        let pool = tracks.count > 1 ? tracks.filter { $0.name != currentTrackName } : tracks
        guard let next = pool.randomElement() else { return }
        currentTrackName = next.name
        player?.stop()
        guard let p = try? AVAudioPlayer(contentsOf: next.url) else { return }
        p.delegate = self
        p.numberOfLoops = 0
        p.volume = 0.0
        p.prepareToPlay()
        player = p
        if _isEnabled && _isSceneActive && !_isSuspendedForOAnQuan {
            p.play()
            let target = (duckRestoreWork != nil) ? max(0.05, _volume.gain * 0.25) : _volume.gain
            p.setVolume(target, fadeDuration: 0.65)
        }
    }

    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        queue.async { [weak self] in
            guard let self, player === self.player else { return }
            if self._isEnabled && self._isSceneActive && !self._isSuspendedForOAnQuan {
                self.playNextTrackInternal()
            }
        }
    }
}
