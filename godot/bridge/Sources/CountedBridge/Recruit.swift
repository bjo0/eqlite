import Foundation
import GameCore
import SwiftGodot

/// Choosing a class for a new adventurer. The list on the left is grouped by job; the page on the
/// right explains the class: where it excels, why you might want one and what it costs. Each class
/// has one person who speaks for it: with autoplay on they explain themselves aloud as their page
/// opens, and theirs is the name offered for the recruit.
extension Game {
    var recruitOrder: [ClassKind] { ClassKind.offered(first: guild.save.roster.isEmpty).flatMap { $0.1 } }
    /// One of each class in a guild.
    var held: Bool { guild.save.roster.contains { $0.cls == recruitClass } }
    var recruitName: String { nameField.text.trimmingCharacters(in: .whitespaces) }
    var pitchID: String { recruitClass.guide.pitchLine.id }

    func openRecruit() {
        screen = .recruit
        // Start on a class that is on offer and that the guild does not have yet.
        let order = recruitOrder
        if held || !order.contains(recruitClass), let k = order.first(where: { k in !guild.save.roster.contains { $0.cls == k } }) { recruitClass = k }
        nameField.text = recruitClass.guide.name
        classPane.scroll = 0
        if autoplay { speak([pitchID]) }
    }

    func closeRecruit() {
        stopVoice()
        nameField.releaseFocus()
        screen = .hall
    }

    func pick(_ k: ClassKind) {
        guard k != recruitClass else { return }
        // The name follows the class until the player has typed one of their own.
        if recruitName.isEmpty || recruitName == recruitClass.guide.name { nameField.text = k.guide.name }
        recruitClass = k
        classPane.scroll = 0
        if autoplay { speak([pitchID]) } else { stopVoice() }
    }

    func pickClass(_ d: Int) {
        let order = recruitOrder
        let i = order.firstIndex(of: recruitClass) ?? 0
        pick(order[(i + d + order.count) % order.count])
    }

    func recruit() {
        guard screen == .recruit, !held, !recruitName.isEmpty else { return }
        let c = Hero(name: recruitName, cls: recruitClass)
        guild.save.roster.append(c)
        selected = c.id
        guild.persist()
        detailPane.scroll = 0
        closeRecruit()
    }

    /// How far through their pitch the speaker is, while it is being read.
    var pitchHeard: Double? {
        guard let now = voiceNow, now.hasSuffix("/" + pitchID + ".mp3"), let s = voicePlayer.stream else { return nil }
        let long = s.getLength()
        return long > 0 ? min(1, Double(voicePlayer.getPlaybackPosition()) / long) : nil
    }

    func placeRecruit() {
        classListPane.place(0, 70, 240, size.y - 70 - 58)
        classPane.place(241, 73, size.x - 241, size.y - 73 - 58)
        nameField.setPosition(V(18, size.y - 44)); nameField.setSize(V(200, 30))
        nameField.placeholderText = "Name your \(recruitClass.info.name.lowercased())"
    }

    func paintRecruit() {
        let l = ui
        let tint = rgb(recruitClass.info.color)
        l.text(guild.save.roster.isEmpty ? "Choose your first adventurer" : "Recruit an adventurer", 18, 32, 20, grey(1), width: 500)
        l.text("Fourteen classes, five jobs. Every class can reach the end; what differs is how it gets there.", 18, 54, 12, dim, width: 700)
        // Along the top right: back and forward, the voice, and whether it starts by itself.
        var x = size.x - 18
        x -= 130; button(nil, autoplay ? "Autoplay: on" : "Autoplay: off", x, 20, 130, 30, size: 12) { [unowned self] in
            self.autoplay.toggle()
            if self.autoplay { self.speak([self.pitchID]) } else { self.stopVoice() }
        }
        x -= 138; button(nil, voiceBusy ? "Stop the voice" : "Hear \(recruitClass.guide.name)", x, 20, 130, 30, on: !muted && (voiceBusy || hasVoice(pitchID)), size: 12) { [unowned self] in
            if self.voiceBusy { self.stopVoice() } else { self.speak([self.pitchID]) }
        }
        x -= 42; button(nil, "›", x, 20, 34, 30, size: 16) { [unowned self] in self.pickClass(1) }
        x -= 38; button(nil, "‹", x, 20, 34, 30, size: 16) { [unowned self] in self.pickClass(-1) }

        l.box(0, 69, size.x, 1, grey(1, 0.12))
        l.box(0, 70, 240, size.y - 128, grey(0, 0.2))
        l.box(240, 70, 1, size.y - 128, grey(1, 0.12))
        // How much of the pitch has been heard, across the top of the page.
        if let part = pitchHeard {
            l.box(241, 70, size.x - 241, 3, grey(1, 0.06)); l.box(241, 70, (size.x - 241) * part, 3, tint)
        }
        l.box(0, size.y - 58, size.x, 1, grey(1, 0.12))

        // The foot: the name, what joining means, and the two ways out.
        let fy = size.y - 44
        let words = held ? "You already have a \(recruitClass.info.name.lowercased()). The guild takes one of each class."
            : guild.save.roster.isEmpty ? "Starts at level 1, alone. A second companion joins at level 6."
            : "Joins at level 1. Take a veteran along as a helper to buff and heal them while they catch up."
        let room = size.x - 232 - 380
        let wh = para(nil, words, 232, fy, room, 11, dim, draw: false)
        para(nil, words, 232, fy + (30 - wh) / 2 - 2, room, 11, held ? yellow : dim)
        button(nil, "Recruit \(recruitClass.info.name)  (Return)", size.x - 18 - 250, fy - 2, 250, primary: true, on: !held && !recruitName.isEmpty) { [unowned self] in self.recruit() }
        button(nil, "Cancel  (Esc)", size.x - 18 - 250 - 108, fy - 2, 100) { [unowned self] in self.closeRecruit() }
    }

    func paintClassList(_ p: Pane) {
        let l = p.layer
        var y = 10 - p.scroll
        for (role, kinds) in ClassKind.offered(first: guild.save.roster.isEmpty) {
            l.text(role.rawValue.uppercased(), 16, y + 11, 9, dim)
            y += 18
            for k in kinds {
                let on = k == recruitClass, c = rgb(k.info.color)
                if on { l.box(8, y, p.w - 16, 34, c.faded(0.28)); l.edge(8, y, p.w - 16, 34, c.faded(0.7)) }
                else if over(p, 8, y, p.w - 16, 34) { l.box(8, y, p.w - 16, 34, grey(1, 0.06)) }
                l.box(14, y + 4, 6, 26, c)
                l.text(k.info.name, 28, y + 15, 13, grey(1))
                l.text("\(k.info.armor.label) · \(k.info.mpl > 0 ? "caster" : "no mana")", 28, y + 28, 10, dim)
                if guild.save.roster.contains(where: { $0.cls == k }) { l.text("in the guild", p.w - 14, y + 21, 9, dim, .right, width: 80) }
                hit(p, 8, y, p.w - 16, 34) { [unowned self] in self.pick(k) }
                y += 36
            }
            y += 8
        }
        // The first adventurer fights alone, so only those who can are put forward.
        if guild.save.roster.isEmpty {
            y += para(p, "The first adventurer fights alone until level 6, so only the classes that do well alone are offered. The others can join after.", 16, y, p.w - 32, 10, dim) + 10
        }
        p.tall = y + p.scroll
        scrollMark(p)
    }

    /// Where a number sits among every class's: highest, high, average, low or lowest.
    func rate(_ v: Double, _ all: [Double]) -> String {
        let xs = all.filter { $0 > 0 }
        guard let lo = xs.min(), let hi = xs.max(), hi > lo else { return "Average" }
        if v >= hi { return "Highest" }
        if v <= lo { return "Lowest" }
        let f = (v - lo) / (hi - lo)
        return f > 0.6 ? "High" : f > 0.3 ? "Average" : "Low"
    }

    /// One class explained.
    func paintClassPage(_ p: Pane) {
        let l = p.layer
        let cls = recruitClass, info = cls.info, guide = cls.guide
        let tint = rgb(info.color)
        let pad = 22.0, w = p.w - pad * 2 - 6
        l.box(0, 0, p.w, 90, tint.faded(0.08)); l.box(0, 0, p.w, 40, tint.faded(0.05))
        var y = 14 - p.scroll

        // The class, and its job.
        l.text(info.name, pad, y + 28, 28, tint, width: 400)
        let nameW = Double(uiFont?.getStringSize(text: info.name, alignment: .left, width: -1, fontSize: 28).x ?? 150)
        l.text(info.short, pad + nameW + 10, y + 28, 10, dim)
        let role = guide.role.rawValue
        let rw = Double(uiFont?.getStringSize(text: role, alignment: .left, width: -1, fontSize: 12).x ?? 80) + 22
        l.box(pad + w - rw, y + 8, rw, 24, tint.faded(0.25)); l.text(role, pad + w - rw / 2, y + 25, 12, grey(1), .center, width: rw)
        y += 50

        // Who speaks for it, and what they say.
        let top = y
        l.text(guide.name, pad + 14, y + 13, 14, tint)
        let gw = Double(uiFont?.getStringSize(text: guide.name, alignment: .left, width: -1, fontSize: 14).x ?? 60)
        y += max(18, para(p, guide.about, pad + 22 + gw, y + 1, w - 22 - gw, 12, dim)) + 6
        y += para(p, "\u{201C}\(guide.pitch)\u{201D}", pad + 14, y, w - 14, 15, grey(1, 0.95)) + 4
        l.box(pad, top, 3, y - top, tint.faded(0.7))
        y += 18

        func head(_ s: String, _ x: Double, _ y: Double) -> Double { l.text(s.uppercased(), x, y + 10, 10, dim); return 18 }

        // Two columns: the case for the class, and the facts of it.
        let rightW = 250.0, gap = 24.0, leftW = w - rightW - gap
        var ly = y
        ly += head("Where they excel", pad, ly)
        for e in guide.excels {
            l.text("✓", pad, ly + 13, 13, tint)
            ly += para(p, e, pad + 18, ly, leftW - 18, 13, grey(1, 0.95)) + 4
        }
        ly += 12
        ly += head("Why play one", pad, ly)
        ly += para(p, guide.why, pad, ly, leftW, 13, grey(1, 0.95)) + 16
        ly += head("The catch", pad, ly)
        l.text("!", pad + 3, ly + 13, 14, orange)
        ly += para(p, guide.careful, pad + 18, ly, leftW - 18, 13, grey(1, 0.95)) + 16

        let rx = pad + leftW + gap
        var ry = y
        ry += head("At a glance", rx, ry)
        for (label, n) in [("Alone, early on", guide.solo), ("In a full group", guide.group), ("Easy to play", guide.ease)] {
            l.text(label, rx, ry + 13, 12, grey(1, 0.95))
            for i in 0..<5 { l.oval(rx + rightW - 54 + Double(i) * 12, ry + 9, 4.5, 4.5, fill: i < n ? tint : grey(1, 0.15)) }
            ry += 22
        }
        ry += 12
        ry += head("Kit", rx, ry)
        let facts: [(String, String)] = [
            ("Armor", info.armor.label + (info.shield ? " and shield" : "")),
            ("Hit points", rate(info.hpl, ClassKind.allCases.map { $0.info.hpl })),
            ("Mana", info.mpl > 0 ? "\(rate(info.mpl, ClassKind.allCases.map { $0.info.mpl })), \(info.castStat?.label ?? "")" : "None"),
            ("Fights", info.stance == .melee ? "Up close" : "From range"),
            ("Weapons", info.weapons.map { $0.rawValue.capitalized }.joined(separator: ", ")),
        ]
        for (k, v) in facts {
            l.text(k, rx, ry + 12, 12, dim)
            ry += max(16, para(p, v, rx + 78, ry, rightW - 78, 12, grey(1, 0.95))) + 4
        }
        ry += 6
        for (i, s) in Stat.allCases.enumerated() {
            let cx = rx + 16 + Double(i) * (rightW - 20) / Double(Stat.allCases.count)
            l.text("\(cls.start[s])", cx, ry + 12, 11, grey(1), .center, width: 40)
            l.text(s.label, cx, ry + 23, 8, dim, .center, width: 40)
        }
        ry += 34
        y = max(ly, ry) + 4

        // Everything the class learns, in the order it learns it, in as many columns as fit.
        y += head("Abilities by level", pad, y)
        let cols = max(1, Int(w / 176)), colW = w / Double(cols)
        let known = info.abilities.filter { Abilities.all[$0.0] != nil }
        for (i, a) in known.enumerated() {
            let cx = pad + Double(i % cols) * colW, cy = y + Double(i / cols) * 19
            l.text("\(a.1)", cx + 20, cy + 13, 10, dim, .right, width: 24)
            l.text(Abilities.all[a.0]!.resolved(level: a.1, cls: cls).name, cx + 28, cy + 13, 12, grey(1, 0.95), clip: colW - 34)
        }
        y += Double((known.count + cols - 1) / cols) * 19 + 20
        p.tall = y + p.scroll
        scrollMark(p)
    }
}
