import Foundation
import GameCore
import SwiftGodot

/// Keys and the mouse. The keys are the Mac game's, read by where they sit on the keyboard.
extension Battle {
    var controlled: Actor? { sim.actor(sim.controlled) }

    func actorAt(_ v: Vec2, alive: Bool = true) -> Actor? {
        sim.actors.filter { $0.alive == alive && sim.inSight($0) && $0.pos.dist(v) <= $0.radius + 0.35 }
            .min { $0.pos.dist(v) < $1.pos.dist(v) }
    }
    func hoverActor() -> Actor? { let v = tile(mouse); return actorAt(v) ?? actorAt(v, alive: false) }
    func propAt(_ v: Vec2) -> Prop? {
        sim.props.filter { !($0.kind == .door && $0.on) && $0.pos.dist(v) <= ($0.kind == .door ? 1.3 : 0.65) && known($0) }
            .min { $0.pos.dist(v) < $1.pos.dist(v) }
    }

    func input(_ e: InputEvent) {
        if let k = e as? InputEventKey { key(k); return }
        if let m = e as? InputEventMouseButton, m.pressed {
            let p = Vec2(Double(m.position.x), Double(m.position.y))
            switch m.buttonIndex {
            case .wheelUp, .wheelDown:
                let up = m.buttonIndex == .wheelUp
                // Over a story card the wheel moves its text.
                if storyOpen { storyScroll += up ? -40 : 40; return }
                // Over the open spell list the wheel moves the list, not the view.
                if spellsOpen && p.x >= spellRect.x && p.x < spellRect.x + spellRect.w && p.y >= spellRect.y && p.y < spellRect.y + spellRect.h { spellScroll += up ? -1 : 1 }
                else { zoomBy(up ? 1.08 : 1 / 1.08) }
            case .left:
                if let h = hits.last(where: { p.x >= $0.x && p.y >= $0.y && p.x < $0.x + $0.w && p.y < $0.y + $0.h }) { h.act(); return }
                if m.ctrlPressed { rightDown(p) } else { leftDown(p, shift: m.shiftPressed) }
            case .right:
                if victory || summary != nil || storyOpen { return }
                // A bar button: its menu. Anywhere else with a menu open: just close it.
                if let b = barRects.first(where: { p.x >= $0.x && p.y >= $0.y && p.x < $0.x + $0.w && p.y < $0.y + $0.h }) {
                    let same = barMenu == b.id
                    closeMenus(); barMenu = same ? nil : b.id
                } else if let f = partyRects.first(where: { p.x >= $0.x && p.y >= $0.y && p.x < $0.x + $0.w && p.y < $0.y + $0.h }) {
                    let same = partyMenu == f.id
                    closeMenus(); partyMenu = same ? nil : f.id
                } else if menuOpen { closeMenus() } else { rightDown(p) }
            default: break
            }
            return
        }
        // A trackpad: two fingers slid up or down, or pinched.
        if let g = e as? InputEventPanGesture { zoomBy(1 - Double(g.delta.y) * 0.03) }
        if let g = e as? InputEventMagnifyGesture { zoomBy(Double(g.factor)) }
    }

    func zoomBy(_ f: Double) { zoom = max(0.4, min(2.5, zoom * f)) }

    func leftDown(_ p: Vec2, shift: Bool) {
        let v = tile(p)
        guard let a = actorAt(v) else {
            if let pr = propAt(v), let c = controlled { sim.enqueue(.use(c.id, pr.id)) }
            return
        }
        if let id = armed, let c = controlled, c.alive, sim.hostile(c, a) {
            armed = nil
            sim.enqueue(.target(c.id, a.id))
            sim.enqueue(.cast(c.id, id, a.id))
            return
        }
        // Shift-click a party member to target them (for heals and buffs) instead of driving them.
        if shift, let c = controlled { sim.enqueue(.target(c.id, a.id)); return }
        if a.isCharacter { armed = nil; sim.enqueue(.control(a.id)) }
        else if let c = controlled { sim.enqueue(.target(c.id, a.id)) }
    }

    func rightDown(_ p: Vec2) {
        guard let c = controlled, c.alive else { return }
        armed = nil
        let v = tile(p)
        if let a = actorAt(v), sim.hostile(c, a) {
            sim.enqueue(.target(c.id, a.id))      // targets only: attacking is the A key
        } else if let pr = propAt(v) {
            sim.enqueue(.use(c.id, pr.id))
        } else {
            sim.enqueue(.move(c.id, v))
            moveMark = (pt(v), 0)
        }
    }

    func sendSteer() {
        guard let a = controlled else { return }
        var d = Vec2.zero
        if arrows.contains(0) { d.x -= 1 }
        if arrows.contains(1) { d.x += 1 }
        if arrows.contains(2) { d.y -= 1 }      // up the screen
        if arrows.contains(3) { d.y += 1 }
        sim.enqueue(.steer(a.id, d.length > 0 ? d : nil))
    }

    func cast(_ index: Int) {
        guard let a = controlled, index < a.bar.count else { return }
        cast(id: a.bar[index])
    }

    /// Cast by ability: from the bar, or from the spell menu (where there is no pointer to aim with).
    func cast(id: String, on explicit: ActorID? = nil) {
        guard let a = controlled, let ab = Abilities.all[id] else { return }
        if let t = explicit { armed = nil; sim.enqueue(.cast(a.id, id, t)); return }
        if ab.target == .enemy || ab.target == .targetAE {
            // Monster under the cursor, else the current target, else wait for a click.
            let pick = [hoverActor(), sim.actor(a.target)].compactMap { $0 }.first { $0.alive && sim.hostile(a, $0) }
            if let t = pick { armed = nil; sim.enqueue(.cast(a.id, id, t.id)) } else { armed = (armed == id ? nil : id) }
            return
        }
        armed = nil
        sim.enqueue(.cast(a.id, id, hoverActor()?.id))
    }

    func cycleControl(_ dir: Int) {
        let chars = sim.characters.filter { $0.alive }
        guard !chars.isEmpty else { return }
        let i = chars.firstIndex { $0.id == sim.controlled } ?? 0
        sim.enqueue(.control(chars[(i + dir + chars.count) % chars.count].id))
    }

    /// Always the closest living monster in sight, unlike Tab, which steps outward through them.
    func targetNearest() {
        guard let a = controlled else { return }
        let foe = sim.actors.filter { $0.alive && sim.hostile(a, $0) && $0.pos.dist(a.pos) < 25 && sim.map.sees(a.pos, $0.pos) }
            .min { $0.pos.dist(a.pos) < $1.pos.dist(a.pos) }
        if let f = foe { sim.enqueue(.target(a.id, f.id)) }
    }

    /// Steps through living party members and pets, for aiming heals and buffs from the keyboard.
    func nextFriendly() {
        guard let a = controlled else { return }
        let friends = sim.actors.filter { $0.alive && !sim.hostile(a, $0) }
        guard !friends.isEmpty else { return }
        let i = friends.firstIndex { $0.id == a.target }.map { ($0 + 1) % friends.count } ?? 0
        sim.enqueue(.target(a.id, friends[i].id))
    }

    /// Steps through the monsters in the fight, or with no fight on through nearby ones, closest
    /// first. A fresh run of presses starts from the closest monster that is not already the target,
    /// and each press then takes the closest one not yet visited.
    func nextTarget() {
        guard let a = controlled else { return }
        let fighting = sim.engaged.filter { $0.alive && sim.hostile(a, $0) && sim.inSight($0) }
        let foes = sim.partyInCombat ? fighting : sim.actors.filter { $0.alive && sim.hostile(a, $0) && $0.pos.dist(a.pos) < 18 && sim.inSight($0) }
        guard !foes.isEmpty else { return }
        if a.target != cycledLast || clock - cycledAt > 4 { cycled = [] }
        if let t = a.target { cycled.insert(t) }
        var left = foes.filter { !cycled.contains($0.id) }
        if left.isEmpty {
            cycled = a.target.map { [$0] } ?? []
            left = foes.filter { !cycled.contains($0.id) }
            if left.isEmpty { left = foes }
        }
        // Monsters in sight come before ones behind a wall, then by distance.
        func rank(_ m: Actor) -> Double { m.pos.dist(a.pos) + (sim.map.sees(a.pos, m.pos) ? 0 : 100) }
        guard let pick = left.min(by: { rank($0) < rank($1) }) else { return }
        cycled.insert(pick.id)
        cycledLast = pick.id
        cycledAt = clock
        sim.enqueue(.target(a.id, pick.id))
    }

    func useNearest() {
        guard let a = controlled else { return }
        let near = sim.props.filter { !($0.kind == .door && $0.on) && $0.kind != .plate && $0.pos.dist(a.pos) < 6 && known($0) }
            .min { $0.pos.dist(a.pos) < $1.pos.dist(a.pos) }
        if let p = near { sim.enqueue(.use(a.id, p.id)) }
    }

    func key(_ k: InputEventKey) {
        let code = k.physicalKeycode
        let arrow: Int? = code == .left ? 0 : code == .right ? 1 : code == .up ? 2 : code == .down ? 3 : nil
        if let a = arrow {
            // Held arrows walk the character.
            if k.pressed { if !k.echo { arrows.insert(a); sendSteer() } } else { arrows.remove(a); sendSteer() }
            return
        }
        guard k.pressed, !k.echo else { return }
        let raw = Int(code.rawValue)
        let slot: Int? = (48...57).contains(raw) ? (raw - 49 + 10) % 10 : nil
        if k.metaPressed || k.ctrlPressed {
            // Command (or Control) and a number drives that party member, in the order of the party list (0 is the tenth).
            let chars = sim.characters
            if let s = slot, note == nil, s < chars.count, chars[s].alive { sim.enqueue(.control(chars[s].id)) }
            return
        }
        if arranging { if code == .escape || code == .enter { arranging = false }; return }
        // Sound can be turned off whatever card is up, a conversation included.
        if storyOpen && raw == 77 { muted.toggle(); return }
        // A card that ends the battle: Return takes its first button, Esc stays on after a win, and nothing else gets through.
        if summary != nil { if code == .enter || code == .kpEnter { leave() }; return }
        if victory { if code == .enter || code == .kpEnter { finish() } else if code == .escape { stayOn() }; return }
        // Reading: Esc, Return or Space puts it down, and nothing reaches the battle.
        if note != nil {
            if code == .escape || code == .enter || code == .space { closeNote() }
            return
        }
        // Talking: a number asks about that thing, Esc says farewell.
        if let t = talk {
            if code == .escape { endTalk() }
            else if let s = slot, s < min(9, t.options.count) { say(to: t.npc, t.options[s]) }
            return
        }
        if journal {
            if code == .escape || raw == 74 { journal = false; stopVoice() }
            return
        }
        switch code {
        case .space: paused.toggle(); return
        case .tab: nextTarget(); return
        case .f8: targetNearest(); return
        case .escape:       // cancel a pending ability first, else drop target
            if menuOpen { closeMenus() } else if armed != nil { armed = nil } else if let a = controlled { sim.enqueue(.target(a.id, nil)) }
            return
        default: break
        }
        // The player's own hotkeys win over the built-in ones, which is also how you rebind a key.
        if let a = controlled, k.unicode > 0, let u = Unicode.Scalar(UInt32(k.unicode)),
           let m = a.character?.macros?.first(where: { !$0.key.isEmpty && $0.key.lowercased() == String(u).lowercased() }) {
            sim.enqueue(.macro(a.id, m.text))
            return
        }
        if let s = slot {
            if k.shiftPressed {
                if let a = controlled, s < a.bar.count { sim.enqueue(.autoUse(a.id, a.bar[s])) }
            } else { cast(s) }
            return
        }
        guard (32...126).contains(raw), let u = Unicode.Scalar(raw) else { return }
        switch Swift.Character(u).lowercased() {
        case "f": sim.enqueue(.mode(.follow))
        case "h": sim.enqueue(.mode(.hold))
        case "z": sim.enqueue(.run(!sim.running))
        case "l": if onZoneLine { leaveZone() }
        case "g": if let a = controlled, let t = a.target { sim.enqueue(.assist(t)) }
        case "s": if let a = controlled { sim.enqueue(.stop(a.id)) }
        case "x": if let a = controlled { sim.enqueue(.stand(a.id)) }
        case ",": if let a = controlled { sim.enqueue(.sit(a.id)) }
        case "d": if let a = controlled { sim.enqueue(.duck(a.id)) }
        case "[": cycleControl(-1)
        case "]": cycleControl(1)
        case "a": if let a = controlled { sim.enqueue(.autoAttack(a.id)) }
        case "t": targetNearest()
        case "y": nextTarget()
        case "u": nextFriendly()
        case "e": useNearest()
        case "r": sim.enqueue(.control(nil))
        case "j": closeMenus(); journal = true; storyScroll = 0
        case "m": muted.toggle()
        case "/": showKeys.toggle()
        case "=": speed = min(4, speed * 2)
        case "-": speed = max(0.5, speed / 2)
        default: break
        }
    }
}
