import AVFoundation

/// Recorded speech for dialogue, narration and field-book notes. A line's file is `<line id>.mp3`
/// (see Story.lineID and scripts/voices.py); a line with no file is simply silent, so the game
/// plays the same with none, some or all of the voices made.
final class Voice: NSObject, ObservableObject, AVAudioPlayerDelegate {
    static let shared = Voice()

    /// The same as `speaking`, for views to watch: a Stop button is there only while there is a voice to stop.
    @Published private(set) var talking = false
    private func tell() { if talking != speaking { talking = speaking } }

    var muted = false { didSet { if muted { stop() } } }
    private var queue: [(id: String, url: URL)] = []
    private var current: String?
    private var player: AVAudioPlayer?

    /// In the app bundle when built with scripts/make-app.sh; beside the sources when run with `swift run`.
    private lazy var dir: URL? = {
        let fm = FileManager.default
        let places = [Bundle.main.resourceURL?.appendingPathComponent("Voice"),
                      URL(fileURLWithPath: fm.currentDirectoryPath).appendingPathComponent("Assets/Voice")]
        return places.compactMap { $0 }.first { fm.fileExists(atPath: $0.path) }
    }()

    private func url(_ id: String) -> URL? {
        guard let u = dir?.appendingPathComponent(id + ".mp3"), FileManager.default.fileExists(atPath: u.path) else { return nil }
        return u
    }

    /// Says these lines one after another, replacing whatever was being said.
    func speak(_ ids: [String]) {
        stop()
        guard !muted else { return }
        queue = ids.compactMap { id in url(id).map { (id, $0) } }
        next()
    }

    /// Whether there is a recording of this line.
    func has(_ id: String) -> Bool { url(id) != nil }

    /// Something is being said, or about to be.
    var speaking: Bool { player != nil || !queue.isEmpty }

    /// The line being said and how far through it the voice is, from 0 to 1.
    var progress: (id: String, part: Double)? {
        guard let p = player, let id = current, p.duration > 0 else { return nil }
        return (id, p.isPlaying ? min(1, p.currentTime / p.duration) : 1)
    }

    func stop() {
        queue = []
        current = nil
        player?.stop()
        player = nil
        Music.shared.duck(false)
        tell()
    }

    private func next() {
        guard !queue.isEmpty else { player = nil; current = nil; Music.shared.duck(false); tell(); return }
        let (id, u) = queue.removeFirst()
        guard let p = try? AVAudioPlayer(contentsOf: u) else { next(); return }
        current = id
        p.delegate = self
        player = p
        Music.shared.duck(true)
        p.play()
        tell()
    }

    func audioPlayerDidFinishPlaying(_ p: AVAudioPlayer, successfully ok: Bool) {
        // A short breath between paragraphs.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { [weak self] in
            guard let self = self, self.player === p else { return }
            self.next()
        }
    }
}
