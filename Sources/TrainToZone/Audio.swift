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
    private var rng = RNG(seed: 4242)

    private init() {
        for _ in 0..<12 {
            let p = AVAudioPlayerNode()
            engine.attach(p)
            engine.connect(p, to: engine.mainMixerNode, format: format)
            players.append(p)
        }
        engine.mainMixerNode.outputVolume = 0.55
        build()
        do { try engine.start() } catch { print("audio unavailable: \(error)") }
        if engine.isRunning { players.forEach { $0.play() } }
    }

    /// Plays a cue. The same cue will not retrigger within `gap` seconds, which keeps
    /// twelve people hitting one dragon from turning into noise.
    func play(_ name: String, volume: Float = 1, gap: TimeInterval = 0.07) {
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
