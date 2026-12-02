import GameCore
import SwiftUI

struct BattleView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        ZStack {
            if let scene = model.scene { SceneView(scene: scene).ignoresSafeArea() }
            if let sim = model.sim {
                HUD(sim: sim, tick: model.battleTick)
            }
            if let s = model.summary { SummaryView(s: s) }
        }
    }
}

struct HUD: View {
    @EnvironmentObject var model: AppModel
    let sim: Simulation
    let tick: Int

    var ctrl: Actor? { sim.actor(sim.controlled) }

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .top) {
                partyFrames
                Spacer()
                targetFrame
                Spacer()
                controls
            }
            Spacer()
            HStack(alignment: .bottom) {
                Spacer().frame(width: 200)
                Spacer()
                abilityBar
                Spacer()
                logView
            }
        }
        .padding(10)
    }

    var partyFrames: some View {
        VStack(alignment: .leading, spacing: 3) {
            ForEach(sim.characters, id: \.id) { a in
                Button { sim.enqueue(.control(a.id)) } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 4) {
                            Circle().fill(color(a.color)).frame(width: 8, height: 8)
                            Text(a.name).font(.caption).bold().lineLimit(1)
                            Spacer()
                            Text("\(a.character?.cls.info.short ?? "") \(a.level)").font(.caption2).foregroundColor(.secondary)
                        }
                        Bar(value: a.alive ? a.hp / max(1, a.effMaxHP) : 0, color: a.alive ? .green : .gray, height: 7)
                        if a.maxMana > 0 { Bar(value: a.mana / a.maxMana, color: .blue, height: 4) }
                        Text(line(a)).font(.system(size: 9)).foregroundColor(.cyan).lineLimit(1)
                    }
                    .padding(5)
                    .frame(width: 180)
                    .background(Color.black.opacity(0.65))
                    .overlay(RoundedRectangle(cornerRadius: 5).stroke(a.id == sim.controlled ? Color.white : Color.clear, lineWidth: 1.5))
                    .cornerRadius(5)
                    .contentShape(Rectangle())
                }.buttonStyle(.plain)
            }
        }
    }

    func line(_ a: Actor) -> String {
        if !a.alive { return "DEAD" }
        if a.feigned { return "feigning death" }
        if a.sitting { return "sitting" }
        if let c = a.cast { return "casting \(c.ability.name)" }
        var s = a.effects.filter { [.mez, .stun, .root, .snare, .fear, .slow, .dot].contains($0.kind) }.map { $0.kind.short }
        switch a.pull { case .going: s.append("pulling"); case .returning: s.append("bringing it back"); case .none: break }
        return s.isEmpty ? " " : s.joined(separator: " ")
    }

    var targetFrame: some View {
        Group {
            if let t = sim.actor(ctrl?.target) ?? sim.assist, t.alive {
                VStack(spacing: 3) {
                    HStack {
                        Text(t.name).bold().foregroundColor(con(t))
                        Text("level \(t.level)").font(.caption).foregroundColor(.secondary)
                        if let c = t.cast { Text("casting \(c.ability.name)").font(.caption).foregroundColor(.orange) }
                    }
                    Bar(value: t.hp / max(1, t.effMaxHP), color: sim.team(t) == .party ? .green : .red, height: 10)
                    Text(effects(t)).font(.caption2).foregroundColor(.cyan)
                }
                .padding(8).frame(width: 300)
                .background(Color.black.opacity(0.65)).cornerRadius(6)
            }
        }
    }

    func con(_ t: Actor) -> Color {
        guard sim.team(t) == .enemy, let me = ctrl ?? sim.mainAssist else { return .white }
        let d = t.level - me.level
        return d >= 3 ? .red : d >= 1 ? .yellow : d == 0 ? .white : d >= -4 ? Color(red: 0.4, green: 0.6, blue: 1) : .green
    }

    func effects(_ t: Actor) -> String {
        var s = t.effects.map { "\($0.kind.short) \(Int($0.until - sim.time))s" }
        if t.ai == .fleeing { s.append("FLEEING") }
        if sim.isEnemyMob(t) && t.ai == .idle { s.append("unaware") }
        return s.isEmpty ? " " : s.joined(separator: "  ")
    }

    var controls: some View {
        VStack(alignment: .trailing, spacing: 5) {
            HStack {
                Button(model.paused ? "▶ Resume" : "❚❚ Pause") { model.paused.toggle() }
                Picker("", selection: $model.speed) {
                    Text("½×").tag(0.5); Text("1×").tag(1.0); Text("2×").tag(2.0); Text("4×").tag(4.0)
                }.pickerStyle(.segmented).frame(width: 150)
            }
            HStack {
                Button("Follow (F)") { sim.enqueue(.mode(.follow)) }.foregroundColor(sim.mode == .follow ? .accentColor : .primary)
                Button("Camp here (H)") { sim.enqueue(.mode(.hold)) }.foregroundColor(sim.mode == .hold ? .accentColor : .primary)
                Button(sim.controlled == nil ? "All scripted" : "Release (A)") { sim.enqueue(.control(nil)) }
            }
            HStack {
                Button(model.muted ? "Sound off (M)" : "Sound on (M)") { model.muted.toggle() }
                Button("Leave zone") { model.finishBattle() }.disabled(sim.partyInCombat)
            }
            Text("""
                Click a party member to drive them · Q/E cycle
                Right-click ground: move · right-click monster: attack
                Click monster or Tab: target · 1–9: abilities
                No target? Press the ability, then click a monster
                Out of range? Your character runs in and fires
                Heals and buffs land on whoever is under the cursor
                Comma: sit to recover mana and health (monsters go for sitters)
                G: everyone on my target · S: stop · X: stand up
                Space: pause · − / =: speed · scroll: zoom
                """)
                .font(.system(size: 10)).foregroundColor(.secondary).multilineTextAlignment(.trailing)
            Text("Objective: slay \(sim.scenario.objectiveName)").font(.caption).foregroundColor(.yellow)
        }
        .padding(8)
        .background(Color.black.opacity(0.65)).cornerRadius(6)
    }

    var abilityBar: some View {
        HStack(spacing: 4) {
            if let a = ctrl, a.alive {
                ForEach(Array(a.abilities.prefix(10).enumerated()), id: \.offset) { i, id in
                    if let ab = Abilities.all[id] {
                        let cd = sim.cooldownLeft(a, ab)
                        let cost = sim.cost(a, ab)
                        let far = tooFar(a, ab)
                        let ok = cd <= 0 && a.mana >= cost
                        let pending = model.armed == id || a.queued?.ability == id
                        Button { model.cast(i) } label: {
                            VStack(spacing: 1) {
                                Text("\((i + 1) % 10)").font(.system(size: 9)).foregroundColor(.secondary)
                                Text(ab.name).font(.system(size: 10, weight: .semibold)).multilineTextAlignment(.center).lineLimit(2)
                                Text(model.armed == id ? "click target" : a.queued?.ability == id ? "moving…" : cd > 0 ? "\(Int(cd.rounded(.up)))s" : far ? "will run in" : cost > 0 ? "\(Int(cost))" : " ")
                                    .font(.system(size: 9)).foregroundColor(pending ? .green : cd > 0 ? .orange : far ? .yellow : .blue)
                            }
                            .frame(width: 74, height: 52)
                            .background(Color.black.opacity(0.7))
                            .overlay(RoundedRectangle(cornerRadius: 5).stroke(pending ? Color.green : Color.white.opacity(ok ? 0.5 : 0.15), lineWidth: pending ? 2 : 1))
                            .cornerRadius(5)
                            .opacity(ok ? 1 : 0.5)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .help(ab.desc)
                    }
                }
            } else {
                Text(sim.controlled == nil ? "Everyone is following their script. Click a party member to take over." : "Dead. Click another party member.")
                    .font(.caption).padding(8).background(Color.black.opacity(0.65)).cornerRadius(6)
            }
        }
    }

    /// Enemy-targeted ability whose current target is out of reach.
    func tooFar(_ a: Actor, _ ab: Ability) -> Bool {
        guard ab.target == .enemy || ab.target == .targetAE, let t = sim.actor(a.target), t.alive, sim.hostile(a, t) else { return false }
        return a.pos.dist(t.pos) > ab.range + (ab.spell ? 0 : a.radius + t.radius - 0.7)
    }

    var logView: some View {
        VStack(alignment: .leading, spacing: 1) {
            ForEach(Array(sim.log.suffix(9).enumerated()), id: \.offset) { _, l in
                Text(l).font(.system(size: 10)).foregroundColor(logColor(l)).lineLimit(1)
            }
        }
        .padding(6)
        .frame(width: 330, alignment: .leading)
        .background(Color.black.opacity(0.65)).cornerRadius(6)
    }

    func logColor(_ l: String) -> Color {
        if l.hasPrefix("DING") || l.hasPrefix("Victory") { return .yellow }
        if l.hasPrefix("Loot") { return .orange }
        if l.contains("slain") { return Color(red: 1, green: 0.6, blue: 0.6) }
        return .white.opacity(0.85)
    }
}

struct SummaryView: View {
    @EnvironmentObject var model: AppModel
    let s: BattleSummary

    var body: some View {
        VStack(spacing: 10) {
            Text(s.outcome == .victory ? "Victory" : s.outcome == .defeat ? "Wiped out" : "You leave \(s.scenario)")
                .font(.largeTitle).bold()
                .foregroundColor(s.outcome == .defeat ? .red : .yellow)
            Text("\(s.kills) monsters slain")
            if s.outcome == .defeat {
                Text("Everyone loses a little experience, and the loot stays with the corpses.").font(.callout).foregroundColor(.secondary)
            }
            ForEach(s.levels, id: \.self) { Text($0).foregroundColor(.green) }
            if !s.loot.isEmpty {
                Text("Loot sent to the stash").font(.caption).foregroundColor(.secondary)
                ForEach(s.loot) { it in
                    Text("\(it.name) — \(it.summary)").font(.callout).foregroundColor(rarityColor(it.rarity))
                }
            }
            Button("Return to the Guild Hall") { model.leaveBattle() }.keyboardShortcut(.defaultAction)
        }
        .padding(26)
        .background(Color.black.opacity(0.88))
        .cornerRadius(12)
    }
}
