import AVFoundation
import GameCore

/// Background music, made by scripts/music.py. Each zone has a track of its own; everywhere else
/// plays the theme, which is one piece in six stages from calm to epic. The stage follows the
/// guild's highest level, so the same tune grows as the guild does. A missing file is silence.
final class Music {
    static let shared = Music()

    /// Must agree with STAGE_SECONDS and the number of stages in scripts/music.py.
    static let stageSeconds: TimeInterval = 70
    static let stages = 6
    /// Levels 1–9 hear the first stage, 10–19 the second, and 50 and up the last.
    static func stage(level: Int) -> Int { max(0, min(stages - 1, level / 10)) }

    var muted = false { didSet { apply() } }
    private var ducked = false
    private var playing: String?
    private var player: AVAudioPlayer?
    private var span: ClosedRange<TimeInterval> = 0...0
    private var timer: Timer?
    private var turning = false
    private let fade: TimeInterval = 2.5

    private var level: Float { muted ? 0 : (ducked ? 0.12 : 0.32) }

    private lazy var dir: URL? = {
        let fm = FileManager.default
        let places = [Bundle.main.resourceURL?.appendingPathComponent("Music"),
                      URL(fileURLWithPath: fm.currentDirectoryPath).appendingPathComponent("Assets/Music")]
        return places.compactMap { $0 }.first { fm.fileExists(atPath: $0.path) }
    }()

    private func url(_ name: String) -> URL? {
        guard let u = dir?.appendingPathComponent(name + ".mp3"), FileManager.default.fileExists(atPath: u.path) else { return nil }
        return u
    }

    func has(_ name: String) -> Bool { url(name) != nil }

    /// The theme at the stage for this level.
    func theme(level: Int) {
        let s = Music.stage(level: level)
        // Keep clear of the seams, where one stage is turning into the next.
        let from = Double(s) * Music.stageSeconds + (s == 0 ? 0 : 3)
        play("theme", key: "theme\(s)", from: from, to: Double(s + 1) * Music.stageSeconds - 3)
    }

    /// A zone's own track, all of it, round and round.
    func zone(_ id: String) { play(id, key: id, from: 0, to: nil) }

    private func play(_ name: String, key: String, from: TimeInterval, to: TimeInterval?) {
        guard key != playing else { return }
        playing = key
        let old = player
        old?.setVolume(0, fadeDuration: 1.5)
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) { old?.stop() }
        player = nil; turning = false
        guard let u = url(name), let p = try? AVAudioPlayer(contentsOf: u) else { return }
        span = min(from, p.duration)...min(to ?? p.duration, p.duration)
        p.volume = 0
        p.currentTime = span.lowerBound
        p.play()
        p.setVolume(level, fadeDuration: fade)
        player = p
        if timer == nil {
            timer = Timer.scheduledTimer(withTimeInterval: 0.25, repeats: true) { [weak self] _ in self?.tick() }
        }
    }

    /// Near the end of its span, a track fades out, goes back to the start and fades in again.
    private func tick() {
        guard let p = player, !turning else { return }
        if p.currentTime >= span.upperBound - fade || !p.isPlaying {
            turning = true
            p.setVolume(0, fadeDuration: fade)
            DispatchQueue.main.asyncAfter(deadline: .now() + fade) { [weak self] in
                guard let self = self, self.player === p else { return }
                p.currentTime = self.span.lowerBound
                if !p.isPlaying { p.play() }
                p.setVolume(self.level, fadeDuration: self.fade)
                self.turning = false
            }
        }
    }

    /// Quieter while someone is speaking.
    func duck(_ on: Bool) {
        guard ducked != on else { return }
        ducked = on
        apply()
    }

    private func apply() {
        guard !turning else { return }
        player?.setVolume(level, fadeDuration: 0.6)
    }
}
