import AppKit
import GameCore
import SwiftUI

/// Pictures in place of words, for everything in a fight that has to be taken in at a glance: what
/// is on a target, what it shrugs off, how hard it is, what it is casting. Each picture is a system
/// glyph on a small tile, tinted by what it means, and says its name when the pointer rests on it.
enum Glance {
    /// A glyph by name, or a plain dot where this system does not have it.
    static func symbol(_ name: String) -> String {
        NSImage(systemSymbolName: name, accessibilityDescription: nil) != nil ? name : "circle.fill"
    }

    static func element(_ e: Element) -> (symbol: String, tint: UInt32) {
        switch e {
        case .fire: return ("flame.fill", 0xFF7A1E)
        case .cold: return ("snowflake", 0x6FC8FF)
        case .magic: return ("sparkles", 0xA070FF)
        case .poison: return ("drop.fill", 0x58D83C)
        case .disease: return ("allergens", 0xB8A03A)
        }
    }

    /// The picture for one kind of effect. A wasting spell takes the picture of its element.
    static func status(_ k: StatusKind, element e: Element? = nil) -> (symbol: String, tint: UInt32) {
        switch k {
        case .mez: return ("moon.zzz.fill", 0xC79BFF)
        case .stun: return ("star.fill", 0xFFE25A)
        case .root: return ("leaf.fill", 0x7BC65A)
        case .snare: return ("tortoise.fill", 0xB08A4A)
        case .fear: return ("exclamationmark.triangle.fill", 0xB0B8C0)
        case .lull: return ("zzz", 0x8FB8E8)
        case .slow: return ("hourglass", 0x8FA8C8)
        case .charm: return ("heart.circle.fill", 0xFF8AC8)
        case .dot: return e.map { element($0) } ?? ("drop.fill", 0xE05050)
        case .vuln: return ("shield.slash.fill", 0xFF6A5A)
        case .haste: return ("hare.fill", 0xFFD84A)
        case .speed: return ("figure.run", 0x9AE0FF)
        case .hpBuff: return ("heart.fill", 0xF06060)
        case .acBuff: return ("shield.fill", 0xC8D0D8)
        case .atk: return ("bolt.fill", 0xFF9A30)
        case .regen: return ("cross.fill", 0x66E088)
        case .manaRegen: return ("drop.circle.fill", 0x5AA0FF)
        case .ds: return ("burst.fill", 0x9AD05A)
        case .rune: return ("hexagon.fill", 0xB48FFF)
        case .mitigate: return ("shield.lefthalf.filled", 0xA8C0D8)
        case .invuln: return ("lock.shield.fill", 0xFFD86A)
        case .str: return ("dumbbell.fill", 0xD8A070)
        case .dex: return ("hand.raised.fill", 0xD8C070)
        case .agi: return ("wind", 0xB8E0D0)
        case .sta: return ("lungs.fill", 0xE09090)
        case .castHaste: return ("wand.and.stars", 0xC0A0FF)
        case .leech: return ("drop.halffull", 0xD04060)
        }
    }

    /// Which effect of a spell gives it its picture when it has several: the one that matters most in a fight.
    static let rank: [StatusKind] = [.mez, .charm, .stun, .fear, .root, .snare, .lull, .slow, .dot, .vuln, .invuln, .rune, .haste, .castHaste,
                                     .regen, .manaRegen, .ds, .mitigate, .hpBuff, .acBuff, .atk, .speed, .leech, .str, .dex, .agi, .sta]
}

/// One thing on someone: a spell's name, its picture, how long is left, and whether it is doing them harm.
struct EffectMark: Identifiable {
    let name: String
    var desc = ""
    var kind: StatusKind
    var element: Element?
    var left: Double
    var bad: Bool
    var casters: [String] = []
    var id: String { name }
}

/// A glyph on a dark tile. `struck` draws a bar across it: this does not work here.
struct GlyphTile: View {
    let symbol: String
    let tint: UInt32
    var size: CGFloat = 20
    var edge: Color = .white.opacity(0.25)
    var struck = false
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.2).fill(Color.black.opacity(0.55))
            Image(systemName: Glance.symbol(symbol)).resizable().scaledToFit()
                .foregroundColor(color(tint)).opacity(struck ? 0.75 : 1)
                .frame(width: size * 0.62, height: size * 0.62)
            if struck {
                Capsule().fill(Color(red: 1, green: 0.3, blue: 0.25)).frame(width: size * 1.05, height: max(1.5, size * 0.11)).rotationEffect(.degrees(-45))
            }
        }
        .frame(width: size, height: size)
        .overlay(RoundedRectangle(cornerRadius: size * 0.2).stroke(edge, lineWidth: 1))
    }
}

/// An effect as a tile with the time left under it. Red-edged if it harms, green if it helps; the
/// time turns orange in its last ten seconds.
struct EffectChip: View {
    let mark: EffectMark
    var size: CGFloat = 22
    /// "Cast by Ana", "Cast by Ana and Bo", "Cast by Ana, Bo and Cy" on a line of its own.
    static func from(_ names: [String]) -> String {
        guard let last = names.last else { return "" }
        let list = names.count == 1 ? last : names.dropLast().joined(separator: ", ") + " and " + last
        return "\nCast by \(list)"
    }
    static func span(_ secs: Double) -> String { secs >= 90 ? "\(Int((secs / 60).rounded()))m" : "\(max(0, Int(secs)))s" }
    var body: some View {
        let look = Glance.status(mark.kind, element: mark.element)
        VStack(spacing: 1) {
            GlyphTile(symbol: look.symbol, tint: look.tint, size: size,
                      edge: mark.bad ? Color(red: 1, green: 0.4, blue: 0.35).opacity(0.85) : Color(red: 0.45, green: 0.85, blue: 0.5).opacity(0.7))
            Text(EffectChip.span(mark.left)).font(.system(size: max(7, size * 0.36), weight: .medium).monospacedDigit())
                .foregroundColor(mark.left < 10 ? .orange : .white.opacity(0.8)).lineLimit(1).fixedSize()
        }
        .frame(width: size + 2)
        .help("\(mark.name), \(EffectChip.span(mark.left)) left" + (mark.desc.isEmpty ? "" : "\n" + mark.desc) + EffectChip.from(mark.casters))
    }
}

/// A word in small grey capitals before a group of tiles: "RESISTS", "WEAK TO".
struct GlanceLabel: View {
    let text: String
    init(_ t: String) { text = t }
    var body: some View { Text(text.uppercased()).font(.system(size: 8, weight: .bold)).kerning(0.5).foregroundColor(.white.opacity(0.55)).fixedSize() }
}

/// How hard a monster is against whoever you are driving, as six steps filled to its consider colour.
struct ConMeter: View {
    let con: Con
    let tint: Color
    var body: some View {
        let n: Int = { switch con { case .green: return 1; case .lightBlue: return 2; case .blue: return 3; case .white: return 4; case .yellow: return 5; case .red: return 6 } }()
        HStack(spacing: 2) {
            ForEach(0..<6, id: \.self) { i in
                RoundedRectangle(cornerRadius: 1).fill(i < n ? tint : Color.white.opacity(0.14)).frame(width: 5, height: 4 + CGFloat(i) * 1.6)
            }
        }
        .frame(height: 13, alignment: .bottom)
        .help(con.phrase)
    }
}

extension HUD {
    /// Everything on a unit, one mark per spell: what helps first, then what harms.
    func marks(_ t: Actor) -> [EffectMark] {
        var order: [String] = [], by: [String: EffectMark] = [:]
        for e in t.effects where e.until > sim.time {
            let name = Abilities.all[e.ability]?.name ?? e.kind.short
            let bad = HUD.harmful.contains(e.kind) && e.src != t.id
            let left = e.until - sim.time
            let caster = e.src == t.id ? "\(t.name) (self)" : sim.actor(e.src)?.name
            if var m = by[name] {
                m.left = max(m.left, left); m.bad = m.bad || bad
                if let c = caster, !m.casters.contains(c) { m.casters.append(c) }
                if (Glance.rank.firstIndex(of: e.kind) ?? 99) < (Glance.rank.firstIndex(of: m.kind) ?? 99) { m.kind = e.kind }
                by[name] = m
            } else {
                order.append(name)
                by[name] = EffectMark(name: name, desc: Abilities.all[e.ability]?.desc ?? "", kind: e.kind, element: Abilities.elements[e.ability], left: left, bad: bad,
                                      casters: caster.map { [$0] } ?? [])
            }
        }
        let all = order.compactMap { by[$0] }
        return all.filter { !$0.bad } + all.filter { $0.bad }
    }

    /// What a monster is, in tiles: what marks it barely, what it shrugs off, what it is weak to and what cannot be done to it.
    @ViewBuilder func traitTiles(_ tm: MobTemplate) -> some View {
        let resists = Element.allCases.filter { (tm.resist[$0] ?? 0) >= 0.2 }
        let weak = Element.allCases.filter { (tm.resist[$0] ?? 0) < 0 }
        let names: [(StatusKind, String)] = [(.mez, "mesmerized"), (.slow, "slowed"), (.root, "rooted"), (.snare, "snared"), (.stun, "stunned"), (.fear, "frightened"), (.charm, "charmed")]
        let immune = names.filter { tm.immune.contains($0.0) }
        let s: CGFloat = 20
        if tm.weapon < 0.75 || tm.magic < 0.75 || tm.mend > 0 || !resists.isEmpty || !weak.isEmpty || !immune.isEmpty {
            HStack(spacing: 8) {
                if tm.weapon < 0.75 || tm.magic < 0.75 || !resists.isEmpty {
                    HStack(spacing: 3) {
                        GlanceLabel("resists")
                        if tm.weapon < 0.75 { GlyphTile(symbol: "hammer.fill", tint: 0xC8D0D8, size: s, struck: true).help("Weapons barely mark it") }
                        if tm.magic < 0.75 { GlyphTile(symbol: "wand.and.stars", tint: 0xC0A0FF, size: s, struck: true).help("Spells slide off it") }
                        ForEach(resists, id: \.self) { e in
                            GlyphTile(symbol: Glance.element(e).symbol, tint: Glance.element(e).tint, size: s, struck: true).help("Shrugs off \(e.label)")
                        }
                    }
                }
                if !weak.isEmpty {
                    HStack(spacing: 3) {
                        GlanceLabel("weak to")
                        ForEach(weak, id: \.self) { e in
                            GlyphTile(symbol: Glance.element(e).symbol, tint: Glance.element(e).tint, size: s, edge: Color.yellow.opacity(0.9)).help("Weak to \(e.label)")
                        }
                    }
                }
                if !immune.isEmpty {
                    HStack(spacing: 3) {
                        GlanceLabel("cannot be")
                        ForEach(immune, id: \.0) { k, word in
                            GlyphTile(symbol: Glance.status(k).symbol, tint: Glance.status(k).tint, size: s, struck: true).help("Cannot be \(word)")
                        }
                    }
                }
                if tm.mend > 0 {
                    HStack(spacing: 3) {
                        GlanceLabel("mends")
                        GlyphTile(symbol: "bandage.fill", tint: 0x66E088, size: s, edge: Color.green.opacity(0.8)).help("Closes its own wounds: hurt it faster than it mends")
                    }
                }
            }
        }
    }
}
