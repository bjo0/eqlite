import Foundation

public struct Vec2: Codable, Hashable {
    public var x: Double, y: Double
    public init(_ x: Double, _ y: Double) { self.x = x; self.y = y }
    public static let zero = Vec2(0, 0)
    public static func + (a: Vec2, b: Vec2) -> Vec2 { Vec2(a.x + b.x, a.y + b.y) }
    public static func - (a: Vec2, b: Vec2) -> Vec2 { Vec2(a.x - b.x, a.y - b.y) }
    public static func * (a: Vec2, s: Double) -> Vec2 { Vec2(a.x * s, a.y * s) }
    public var length: Double { (x * x + y * y).squareRoot() }
    public func dist(_ o: Vec2) -> Double { (self - o).length }
    public var norm: Vec2 { let l = length; return l < 1e-9 ? .zero : Vec2(x / l, y / l) }
}

/// SplitMix64. All simulation randomness goes through one of these so a run is
/// reproducible from (seed, command stream) — the basis for lockstep multiplayer later.
public struct RNG: Codable {
    public var state: UInt64
    public init(seed: UInt64) { state = seed &+ 0x9E3779B97F4A7C15 }
    public mutating func next() -> UInt64 {
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }
    public mutating func unit() -> Double { Double(next() >> 11) / Double(1 << 53) }
    public mutating func range(_ a: Double, _ b: Double) -> Double { a + (b - a) * unit() }
    public mutating func chance(_ p: Double) -> Bool { unit() < p }
    public mutating func int(_ n: Int) -> Int { n <= 0 ? 0 : Int(next() % UInt64(n)) }
    public mutating func pick<T>(_ a: [T]) -> T { a[int(a.count)] }
}

public enum Stat: Int, CaseIterable, Codable, Identifiable {
    case str, sta, agi, dex, wis, int, cha
    public var id: Int { rawValue }
    public var label: String { ["STR", "STA", "AGI", "DEX", "WIS", "INT", "CHA"][rawValue] }
    public var help: String {
        ["melee damage", "hit points", "armor class, dodging", "accuracy", "priest mana",
         "arcane mana", "charm, mesmerize and lull land more often"][rawValue]
    }
}

public struct Stats: Codable, Equatable {
    public var v: [Int]
    public init(_ v: [Int] = [0, 0, 0, 0, 0, 0, 0]) { self.v = v }
    public subscript(s: Stat) -> Int {
        get { v[s.rawValue] }
        set { v[s.rawValue] = newValue }
    }
    public static func + (a: Stats, b: Stats) -> Stats { Stats(zip(a.v, b.v).map(+)) }
    public var total: Int { v.reduce(0, +) }
}

func clamp(_ x: Double, _ lo: Double, _ hi: Double) -> Double { min(hi, max(lo, x)) }
