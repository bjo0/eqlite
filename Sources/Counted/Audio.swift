import AVFoundation
import GameCore
import QuartzCore

/// All sound is synthesized at startup: no audio files, nothing to license.
/// Each cue is a short mono buffer built from sine/saw sweeps and filtered noise.
final class Audio {
    static let shared = Audio()

    var muted = false
    private let engine = AVAudioEngine()
    private let rate = 44100.0
    private lazy var format = AVAudioFormat(standardFormatWithSampleRate: rate, channels: 1)!
    private var players: [AVAudioPlayerNode] = []
    private var buffers: [String: AVAudioPCMBuffer] = [:]
    private var last: [String: TimeInterval] = [:]
    private var next = 0
    /// The level-up gongs ring for four seconds, so they have players of their own: the twelve
    /// above are reused in turn and a busy fight would cut a gong short.
    private var gongPlayers: [AVAudioPlayerNode] = []
    private var nextGong = 0
    private var gongFree: TimeInterval = 0
    private var rng = RNG(seed: 4242)

    private init() {
        for _ in 0..<12 {
            let p = AVAudioPlayerNode()
            engine.attach(p)
            engine.connect(p, to: engine.mainMixerNode, format: format)
            players.append(p)
        }
        for _ in 0..<6 {
            let p = AVAudioPlayerNode()
            engine.attach(p)
            engine.connect(p, to: engine.mainMixerNode, format: format)
            gongPlayers.append(p)
        }
        engine.mainMixerNode.outputVolume = 0.55
        build()
        // The gongs are fourteen long buffers of many partials: built off the main thread so the
        // game does not wait on them. Nobody gains a level in the first second.
        DispatchQueue.global(qos: .userInitiated).async { [self] in
            let made = ClassKind.allCases.map { ("levelup-" + $0.rawValue, levelUp($0)) }
            DispatchQueue.main.async { for (name, s) in made { self.add(name, s) } }
        }
        do { try engine.start() } catch { print("audio unavailable: \(error)") }
        if engine.isRunning { (players + gongPlayers).forEach { $0.play() } }
    }

    /// A level gained. When several of the group gain one on the same kill the gongs ring one
    /// after another, a peal and not a single smear, so each class's own is heard.
    private func playGong(_ name: String) {
        let now = CACurrentMediaTime()
        let at = max(now, gongFree)
        gongFree = at + 0.5
        DispatchQueue.main.asyncAfter(deadline: .now() + (at - now)) { [self] in
            guard !muted, engine.isRunning, let b = buffers[name] else { return }
            let p = gongPlayers[nextGong]
            nextGong = (nextGong + 1) % gongPlayers.count
            p.volume = at > now ? 0.75 : 1      // the later ones of a peal sit on the tails of the earlier
            p.scheduleBuffer(b, at: nil, options: .interrupts, completionHandler: nil)
            if !p.isPlaying { p.play() }
        }
    }

    /// Plays a cue. The same cue will not retrigger within `gap` seconds, which keeps
    /// twelve people hitting one dragon from turning into noise.
    func play(_ name: String, volume: Float = 1, gap: TimeInterval = 0.07) {
        if name.hasPrefix("levelup-") { playGong(name); return }
        guard !muted, engine.isRunning, let b = buffers[name] else { return }
        let now = CACurrentMediaTime()
        if now - (last[name] ?? 0) < gap { return }
        last[name] = now
        let p = players[next]
        next = (next + 1) % players.count
        p.volume = volume
        p.scheduleBuffer(b, at: nil, options: .interrupts, completionHandler: nil)
        if !p.isPlaying { p.play() }
    }

    // MARK: Synthesis

    private typealias Wave = (Double) -> Double       // phase in turns -> -1...1
    private let sine: Wave = { sin($0 * 2 * .pi) }
    private let saw: Wave = { 2 * ($0 - ($0).rounded(.down)) - 1 }
    private let square: Wave = { ($0 - ($0).rounded(.down)) < 0.5 ? 1 : -1 }
    private let tri: Wave = { let f = $0 - ($0).rounded(.down); return 4 * abs(f - 0.5) - 1 }

    private func env(_ t: Double, _ decay: Double) -> Double { min(1, t / 0.004) * exp(-t * decay) }

    /// Pitch glide from f0 to f1 with an exponential decay envelope.
    private func sweep(_ dur: Double, _ f0: Double, _ f1: Double, _ wave: Wave, decay: Double, vol: Double) -> [Float] {
        let n = Int(dur * rate)
        var out = [Float](repeating: 0, count: n)
        var phase = 0.0
        for i in 0..<n {
            let t = Double(i) / rate
            let f = f0 + (f1 - f0) * (t / dur)
            phase += f / rate
            out[i] = Float(wave(phase) * env(t, decay) * vol)
        }
        return out
    }

    /// White noise through a one-pole low-pass whose cutoff glides from c0 to c1.
    private func noise(_ dur: Double, _ c0: Double, _ c1: Double, decay: Double, vol: Double) -> [Float] {
        let n = Int(dur * rate)
        var out = [Float](repeating: 0, count: n)
        var y = 0.0
        for i in 0..<n {
            let t = Double(i) / rate
            let c = c0 + (c1 - c0) * (t / dur)
            let a = 1 - exp(-2 * .pi * c / rate)
            y += a * (rng.range(-1, 1) - y)
            out[i] = Float(y * env(t, decay) * vol * 2)
        }
        return out
    }

    private func mix(_ parts: [(Double, [Float])]) -> [Float] {
        let len = parts.map { Int($0.0 * rate) + $0.1.count }.max() ?? 0
        var out = [Float](repeating: 0, count: len)
        for (at, s) in parts {
            let o = Int(at * rate)
            for i in 0..<s.count { out[o + i] += s[i] }
        }
        return out
    }

    private func notes(_ freqs: [Double], step: Double, len: Double, _ wave: Wave, decay: Double, vol: Double) -> [Float] {
        mix(freqs.enumerated().map { (Double($0.offset) * step, sweep(len, $0.element, $0.element, wave, decay: decay, vol: vol)) })
    }

    private func add(_ name: String, _ s: [Float]) {
        guard let b = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(s.count)), let ch = b.floatChannelData else { return }
        b.frameLength = AVAudioFrameCount(s.count)
        for i in 0..<s.count { ch[0][i] = max(-1, min(1, s[i])) }
        buffers[name] = b
    }

    /// A struck gong: partials that are not whole multiples of the lowest (which is what makes
    /// metal sound like metal), each doubled a hair apart so the tail shimmers, the high ones
    /// dying first; the pitch sags just after the blow, and a thump and a crack of noise are the
    /// mallet. Peak is 1.
    private func gong(_ base: Double, dur: Double = 4) -> [Float] {
        // (multiple of the lowest, loudness, how fast it dies)
        let partials: [(Double, Double, Double)] = [
            (1.0, 1.0, 0.65), (1.52, 0.7, 0.8), (2.0, 0.8, 0.95), (2.51, 0.5, 1.3), (2.98, 0.55, 1.6),
            (3.67, 0.4, 2.1), (4.21, 0.35, 2.7), (5.43, 0.28, 3.5), (6.79, 0.2, 4.5), (8.21, 0.14, 6.0)]
        let n = Int(dur * rate)
        var out = [Float](repeating: 0, count: n)
        var phase = [Double](repeating: 0, count: partials.count * 2)
        for i in 0..<n {
            let t = Double(i) / rate
            let sag = 1 + 0.015 * exp(-t * 9)
            let attack = min(1, t / 0.003)
            var v = 0.0
            for (k, (mult, amp, decay)) in partials.enumerated() {
                // The upper partials swell in a moment after the blow, as a gong's do.
                let bloom = k < 4 ? 1 : 1 - 0.5 * exp(-t * 14)
                let e = amp * exp(-t * decay) * bloom * 0.5
                for d in 0..<2 {
                    let j = k * 2 + d
                    phase[j] += base * mult * sag * (d == 0 ? 1 : 1.004) / rate
                    v += sin(phase[j] * 2 * .pi) * e
                }
            }
            out[i] = Float(v * attack)
        }
        out = mix([(0, out), (0, noise(0.08, 6000, 900, decay: 30, vol: 0.6)), (0, sweep(0.3, 110, 50, sine, decay: 12, vol: 0.9))])
        let peak = out.map { abs($0) }.max() ?? 1
        return out.map { $0 / max(peak, 0.001) }
    }

    /// The gong for a gained level, one for each class: the same blow at the class's own pitch
    /// (deep for those in plate, high for the casters), with a short figure of its own over the tail.
    private func levelUp(_ cls: ClassKind) -> [Float] {
        let base: Double
        let figure: [(Double, [Float])]
        switch cls {
        case .warrior:      // two blows on a war drum and the ring of steel
            base = 98
            figure = [(0.16, sweep(0.3, 130, 55, sine, decay: 11, vol: 0.5)), (0.36, sweep(0.35, 130, 50, sine, decay: 9, vol: 0.55)),
                      (0.36, noise(0.2, 9000, 5000, decay: 16, vol: 0.12))]
        case .cleric:       // chapel bells, a fifth apart
            base = 196
            figure = [(0.14, notes([784, 1174.66, 1568], step: 0.16, len: 1.2, sine, decay: 3, vol: 0.2))]
        case .paladin:      // a fanfare, rising
            base = 146.83
            figure = [(0.14, notes([293.66, 369.99, 440, 587.33], step: 0.12, len: 0.6, tri, decay: 4, vol: 0.24))]
        case .ranger:       // a bowstring, then a hunting horn's two notes
            base = 164.81
            figure = [(0.12, sweep(0.18, 520, 240, tri, decay: 22, vol: 0.3)), (0.3, notes([329.63, 493.88], step: 0.2, len: 0.7, tri, decay: 3.5, vol: 0.22))]
        case .shadowKnight: // the deepest gong, and a fall through the devil's interval
            base = 82.41
            figure = [(0.15, notes([329.63, 233.08, 164.81], step: 0.18, len: 0.9, saw, decay: 4, vol: 0.13))]
        case .druid:        // a pipe climbing five notes
            base = 185
            figure = [(0.14, notes([554.37, 622.25, 739.99, 830.61, 932.33], step: 0.1, len: 0.5, sine, decay: 5, vol: 0.2))]
        case .monk:         // a temple block, struck three times
            base = 220
            figure = [0.14, 0.3, 0.4].map { ($0, sweep(0.09, 980, 760, sine, decay: 34, vol: 0.4)) }
        case .bard:         // a chord run up the lute and back
            base = 196
            figure = [(0.12, notes([392, 493.88, 587.33, 783.99, 587.33, 493.88, 783.99], step: 0.075, len: 0.4, tri, decay: 8, vol: 0.24))]
        case .rogue:        // a blade drawn, and two coins
            base = 207.65
            figure = [(0.12, noise(0.3, 5000, 11000, decay: 9, vol: 0.1)), (0.34, notes([2093, 2637], step: 0.07, len: 0.2, sine, decay: 16, vol: 0.16))]
        case .shaman:       // a skin drum: three, quickening
            base = 110
            figure = [0.15, 0.37, 0.52, 0.62].map { ($0, sweep(0.22, 150, 70, sine, decay: 15, vol: 0.5)) }
        case .necromancer:  // two low voices a hair apart, sinking
            base = 92.5
            figure = [(0.14, sweep(1.6, 277.18, 185, sine, decay: 2, vol: 0.16)), (0.14, sweep(1.6, 281, 187, sine, decay: 2, vol: 0.16))]
        case .wizard:       // a bolt climbing, and sparks
            base = 233.08
            figure = [(0.12, sweep(0.4, 300, 2400, sine, decay: 5, vol: 0.18)), (0.12, noise(0.3, 2000, 8000, decay: 10, vol: 0.07)),
                      (0.5, notes([1864.66, 2349.32, 2793.83], step: 0.06, len: 0.3, sine, decay: 11, vol: 0.14))]
        case .magician:     // a rush of air as something arrives, and four notes for the four elements
            base = 174.61
            figure = [(0.12, noise(0.45, 300, 3500, decay: 5, vol: 0.14)), (0.2, notes([349.23, 466.16, 523.25, 698.46], step: 0.11, len: 0.5, tri, decay: 6, vol: 0.2))]
        case .enchanter:    // the shimmer of a charm taking hold
            base = 246.94
            figure = [(0.14, sweep(1.4, 987.77, 987.77, sine, decay: 2.5, vol: 0.14)), (0.14, sweep(1.4, 994, 1000, sine, decay: 2.5, vol: 0.14)),
                      (0.3, sweep(1.1, 1479.98, 1479.98, sine, decay: 3.5, vol: 0.1))]
        }
        var out = mix([(0, gong(base))] + figure)
        // Driven into a soft ceiling: louder than anything else in the game without clipping.
        let fade = Int(0.6 * rate)
        for i in 0..<out.count {
            let tail = min(1, Float(out.count - i) / Float(fade))
            out[i] = Float(tanh(Double(out[i]) * 1.6)) * tail
        }
        return out
    }

    /// `--gongs <folder>`: writes each class's level-up gong as a sound file, to hear them side by
    /// side without gaining fourteen levels. The file is as loud as the game plays it.
    func writeLevelUps(to dir: String) {
        try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
        for cls in ClassKind.allCases {
            let s = levelUp(cls).map { $0 * engine.mainMixerNode.outputVolume }
            guard let b = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(s.count)), let ch = b.floatChannelData else { continue }
            b.frameLength = AVAudioFrameCount(s.count)
            for i in 0..<s.count { ch[0][i] = s[i] }
            let url = URL(fileURLWithPath: dir).appendingPathComponent("levelup-\(cls.rawValue).wav")
            let settings: [String: Any] = [AVFormatIDKey: kAudioFormatLinearPCM, AVSampleRateKey: rate, AVNumberOfChannelsKey: 1,
                                           AVLinearPCMBitDepthKey: 16, AVLinearPCMIsFloatKey: false]
            do { try AVAudioFile(forWriting: url, settings: settings).write(from: b) } catch { print("could not write \(url.path): \(error)") }
        }
    }

    private func build() {
        add("hit", mix([(0, noise(0.09, 3200, 700, decay: 42, vol: 0.5)), (0, sweep(0.1, 150, 60, sine, decay: 30, vol: 0.55))]))
        add("hurt", mix([(0, noise(0.13, 1100, 250, decay: 28, vol: 0.5)), (0, sweep(0.15, 95, 42, sine, decay: 20, vol: 0.8))]))
        add("miss", noise(0.15, 500, 4500, decay: 17, vol: 0.14))
        add("zap", mix([(0, sweep(0.2, 1150, 210, saw, decay: 15, vol: 0.22)), (0, noise(0.12, 6000, 1500, decay: 30, vol: 0.12))]))
        add("heal", mix([(0, sweep(0.38, 660, 660, sine, decay: 8, vol: 0.28)), (0.09, sweep(0.42, 990, 990, sine, decay: 7, vol: 0.26))]))
        add("death", mix([(0, sweep(0.45, 320, 48, saw, decay: 7, vol: 0.24)), (0, noise(0.3, 900, 180, decay: 12, vol: 0.3))]))
        add("partyDeath", mix([(0, sweep(0.95, 220, 55, tri, decay: 3.5, vol: 0.5)), (0.05, sweep(0.9, 165, 41, sine, decay: 3.5, vol: 0.4))]))
        add("ding", notes([523.25, 659.25, 783.99, 1046.5], step: 0.09, len: 0.5, tri, decay: 6, vol: 0.3))
        add("loot", notes([1318.5, 1760], step: 0.07, len: 0.16, sine, decay: 18, vol: 0.22))
        add("questitem", notes([783.99, 1046.5, 1318.5, 1568], step: 0.08, len: 0.45, sine, decay: 7, vol: 0.3))
        add("click", notes([660], step: 0.01, len: 0.06, tri, decay: 30, vol: 0.25))
        add("door", notes([110, 98, 82.4], step: 0.14, len: 0.4, tri, decay: 5, vol: 0.3))
        add("aggro", mix([(0, sweep(0.3, 92, 135, saw, decay: 9, vol: 0.3)), (0, noise(0.25, 400, 900, decay: 10, vol: 0.2))]))
        add("mez", mix([(0, sweep(0.55, 880, 880, sine, decay: 5, vol: 0.2)), (0, sweep(0.55, 887, 893, sine, decay: 5, vol: 0.2)),
                        (0.12, sweep(0.4, 1320, 1320, sine, decay: 7, vol: 0.12))]))
        add("resist", sweep(0.11, 210, 150, square, decay: 24, vol: 0.12))
        add("taunt", sweep(0.16, 190, 430, saw, decay: 13, vol: 0.22))
        add("charmbreak", notes([880, 660, 880, 660, 880], step: 0.08, len: 0.1, square, decay: 20, vol: 0.16))
        add("victory", notes([523.25, 659.25, 783.99, 1046.5, 783.99, 1046.5, 1318.5], step: 0.14, len: 0.7, tri, decay: 4, vol: 0.26))
        add("defeat", notes([392, 329.63, 261.63, 196], step: 0.32, len: 1.1, sine, decay: 2.6, vol: 0.4))
    }
}
