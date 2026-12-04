import GameCore
import SwiftUI

struct GuildView: View {
    @EnvironmentObject var model: AppModel
    @State var recruiting = false
    @State private var keeping = false
    @State private var waypoint = ""
    @State private var keptAs: String?

    func keep() {
        guard keptAs == nil, let id = model.keepWaypoint(named: waypoint) else { return }
        keptAs = model.slots.first { $0.id == id }?.name
    }

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            // Roster
            VStack(alignment: .leading, spacing: 8) {
                Text("Counted").font(.title2).bold()
                Text(model.slotName).foregroundColor(.secondary).lineLimit(1)
                ScrollView {
                    VStack(spacing: 2) {
                        ForEach(model.save.roster) { c in
                            Button { model.selected = c.id } label: {
                                HStack {
                                    Circle().fill(color(c.cls.info.color)).frame(width: 10, height: 10)
                                    VStack(alignment: .leading) {
                                        Text(c.name).bold()
                                        Text("\(c.level) \(c.cls.info.name)").font(.caption).foregroundColor(.secondary)
                                    }
                                    Spacer()
                                    if !(c.unread ?? []).isEmpty {
                                        Text("new").font(.caption2).bold().foregroundColor(.black)
                                            .padding(.horizontal, 5).padding(.vertical, 1).background(Capsule().fill(Color.yellow))
                                            .help("Learned something new while out: it is marked under Abilities on their card.")
                                    }
                                }
                                .padding(6)
                                .background(model.selected == c.id ? Color.accentColor.opacity(0.3) : Color.clear)
                                .cornerRadius(5)
                                .contentShape(Rectangle())
                            }.buttonStyle(.plain)
                        }
                    }
                }
                if !model.save.roster.isEmpty { groupSize }
                if model.capped > 0 {
                    Text("Experience ×\(String(format: "%.2f", model.xpBoost)): \(model.capped) adventurer\(model.capped == 1 ? "" : "s") at level \(Character.levelCap)" + (model.capped < 7 ? ", and each one more makes everyone learn faster, up to double at seven." : ", the most there is."))
                        .font(.caption).foregroundColor(Color(red: 0.8, green: 0.6, blue: 1)).fixedSize(horizontal: false, vertical: true)
                }
                if model.ledgerClosed {
                    VStack(alignment: .leading, spacing: 4) {
                        Label("Edda has closed the ledger for tonight", systemImage: "moon.fill").font(.caption).bold()
                        Text("A good place to stop. It will all be here tomorrow.").font(.caption).foregroundColor(.secondary).fixedSize(horizontal: false, vertical: true)
                        Button("Stop for tonight") { model.stopForTonight() }.font(.caption)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                if let s = model.dueSong, model.note == nil {
                    Button { model.open(song: s) } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Label("Lark has a song", systemImage: "music.note")
                            Text(s.title).font(.caption).bold().lineLimit(2)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .buttonStyle(MajorButton(primary: true))
                    .help("Lark has something ready to sing. Until it is recorded, the words are put up to read, and kept in the journal.")
                }
                if let r = model.readyTrials.first {
                    Button {
                        model.goTo = r.trial.id; model.goParty = r.party.map { $0.id }; model.screen = .adventure
                    } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Label(r.trial.solo ? "Trial ready" : r.trial.seats.count == 2 ? "Duo ready" : "Trio ready", systemImage: "star.fill")
                            Text(r.trial.name).font(.caption).bold().lineLimit(2)
                            Text(r.party.map { $0.name }.joined(separator: " + ")).font(.caption2).lineLimit(1)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .buttonStyle(MajorButton(primary: true))
                    .help("Take these adventurers to \(r.trial.name). Trials are short, teach what a full group never will, and each must be won before rising past its top level."
                          + (model.readyTrials.count > 1 ? " \(model.readyTrials.count - 1) more trial\(model.readyTrials.count == 2 ? "" : "s") ready on the adventure screen." : ""))
                }
                Button { model.screen = .adventure } label: { Label("Adventure", systemImage: "map.fill") }
                    .buttonStyle(MajorButton(primary: true))
                    .keyboardShortcut(.defaultAction)
                    .disabled(model.save.roster.isEmpty)
                Button { model.screen = .town } label: { Label("Fordwatch", systemImage: "building.2.fill") }
                    .buttonStyle(MajorButton())
                    .overlay(alignment: .trailing) {
                        // Someone in town has work, or is waiting to hear how it went.
                        if let m = townMark {
                            // Drawn as a symbol, not as text: a typed "+" sits on the text baseline, off the circle's middle.
                            Image(systemName: m == "+" ? "plus" : m == "?" ? "questionmark" : "exclamationmark")
                                .font(.system(size: 11, weight: .heavy)).foregroundColor(.black)
                                .frame(width: 20, height: 20).background(Circle().fill(m == "+" ? Color.green : Color.yellow))
                                .padding(.trailing, 8).allowsHitTesting(false)
                        }
                    }
                    .help(townMark == "?" ? "Someone in Fordwatch is waiting to hear how it went."
                          : townMark == "!" ? "Someone in Fordwatch has work for the guild."
                          : townMark == "+" ? "Someone new has come to Fordwatch."
                          : "The town: people to talk to, work for the guild, and the journal.")
                    .disabled(model.save.roster.isEmpty)
                Button { recruiting = true } label: { Label("Recruit", systemImage: "person.badge.plus") }
                    .buttonStyle(MajorButton())
                    .overlay(alignment: .trailing) {
                        // A place in the group that nobody in the guild can fill (to-do 91).
                        if emptyPlaces > 0 {
                            Image(systemName: "plus").font(.system(size: 11, weight: .heavy)).foregroundColor(.black)
                                .frame(width: 20, height: 20).background(Circle().fill(Color.yellow))
                                .padding(.trailing, 8).allowsHitTesting(false)
                        }
                    }
                    .help(emptyPlaces > 0 ? emptyLine : "Bring a new adventurer into the guild: one of each class.")
                Button { model.screen = .saves } label: { Label("Saves", systemImage: "tray.full.fill") }
                    .buttonStyle(MajorButton())
                    .help("Switch to another save, start a new one, or copy this one.")
                Button { waypoint = model.waypointName; keptAs = nil; keeping = true } label: { Label("Keep a waypoint", systemImage: "bookmark.fill") }
                    .buttonStyle(MajorButton())
                    .disabled(model.save.roster.isEmpty)
                    .help("Set aside a copy of the guild as it stands now, to start again from later. You keep playing this one.")
                    .popover(isPresented: $keeping, arrowEdge: .trailing) {
                        VStack(alignment: .leading, spacing: 10) {
                            if let k = keptAs {
                                Text("Kept as \u{201C}\(k)\u{201D}").font(.headline)
                                Text("It is on the Saves screen, marked as a waypoint. Play from it there whenever you want to start again from here.")
                                    .font(.callout).foregroundColor(.secondary).fixedSize(horizontal: false, vertical: true)
                                HStack { Spacer(); Button("Done") { keeping = false }.keyboardShortcut(.defaultAction) }
                            } else {
                                Text("Keep a waypoint").font(.headline)
                                Text("A copy of the guild as it stands now. You keep playing this save; the copy waits on the Saves screen.")
                                    .font(.callout).foregroundColor(.secondary).fixedSize(horizontal: false, vertical: true)
                                TextField("Name, such as \u{201C}before the Roost\u{201D}", text: $waypoint).textFieldStyle(.roundedBorder)
                                    .onSubmit(keep)
                                HStack {
                                    Spacer()
                                    Button("Cancel") { keeping = false }.keyboardShortcut(.cancelAction)
                                    Button("Keep", action: keep).keyboardShortcut(.defaultAction)
                                }
                            }
                        }
                        .padding(14).frame(width: 300)
                    }
            }
            .padding(14)
            .frame(width: 210)
            .background(Color.black.opacity(0.25))

            if let i = model.index(of: model.selected) {
                CharacterDetail(c: $model.save.roster[i])
                    .id(model.save.roster[i].id)
            } else {
                VStack(spacing: 12) {
                    Spacer()
                    Text("Every guild starts with one adventurer.").font(.title2).bold()
                    Text("Create yours. You set out alone; companions join as you grow: a second at level 6, a third at 11, and a full group of six by level 40. One of each class.")
                        .foregroundColor(.secondary).multilineTextAlignment(.center).frame(maxWidth: 420)
                    Button { recruiting = true } label: { Label("Create your first adventurer", systemImage: "person.badge.plus") }
                        .buttonStyle(MajorButton(primary: true)).frame(width: 300).keyboardShortcut(.defaultAction)
                    Spacer()
                }.frame(maxWidth: .infinity)
            }

            StashView()
                .frame(width: 270)
                .background(Color.black.opacity(0.25))
        }
        .overlay {
            // Narration in the hall: Edda's greeting at the start of a new game.
            if let t = model.talk, t.npc == "scene" {
                ZStack { Color.black.opacity(0.45); StoryCard { DialogueView(talk: t).id(t.id) } }
            }
            // A song sheet, or anything else being read in the hall.
            else if let n = model.note { ZStack { Color.black.opacity(0.5); StoryCard(tall: n.id.hasPrefix("song.") ? 700 : 520) { NoteView(note: n) } } }
        }
        .sheet(isPresented: $recruiting) { RecruitSheet(open: $recruiting) }
        .onAppear { model.nudgeTrials() }
    }

    /// "?" when someone is waiting for a report, "!" when someone has new work, nil when the town is quiet.
    var townMark: String? {
        let marks = Story.business(model.quests, level: model.topLevel).values
        return marks.contains("?") ? "?" : marks.contains("!") ? "!" : marks.contains("+") ? "+" : nil
    }

    /// The group you can take out now as filled figures out of six, and the level at which it next grows.
    var groupSize: some View {
        let top = model.topLevel
        let now = GroupRules.maxGroup(level: top)
        let next = GroupRules.nextTier(after: top)
        let have = model.save.roster.count
        return VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 2) {
                // A place the guild may take out but has nobody for is drawn in yellow.
                ForEach(0..<6, id: \.self) { i in
                    Image(systemName: i < now ? "person.fill" : "person")
                        .foregroundColor(i < now ? (i < have ? .white : .yellow) : i == now && next != nil ? .yellow.opacity(0.8) : .secondary.opacity(0.5))
                }
                Spacer()
                if let n = next { Text("+1 at level \(n.level)").foregroundColor(.yellow.opacity(0.8)) }
            }
            if emptyPlaces > 0 {
                Text(emptyLine).foregroundColor(.yellow).fixedSize(horizontal: false, vertical: true)
            }
        }
        .font(.caption)
        .help("Your highest character is level \(top): a group of \(now)." + (next.map { " A group of \($0.size) at level \($0.level)." } ?? ""))
    }

    /// Places in the group that nobody in the guild can fill yet.
    var emptyPlaces: Int { GroupRules.emptyPlaces(roster: model.save.roster) }
    /// What to do about them, and which job the guild has nobody for.
    var emptyLine: String {
        let now = GroupRules.maxGroup(level: model.topLevel)
        return "A group of \(now) may go out, and the guild has \(model.save.roster.count): recruit someone new."
            + (GroupRules.lacking(roster: model.save.roster).map { " " + GroupRules.want($0) } ?? "")
            + " " + GroupRules.newcomerNote(roster: model.save.roster, size: now)
    }
}

struct CharacterDetail: View {
    @EnvironmentObject var model: AppModel
    @Binding var c: Character

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .firstTextBaseline) {
                    Text(c.name).font(.title).bold()
                    Text("Level \(c.level) \(c.cls.info.name)").foregroundColor(.secondary)
                    Spacer()
                    Picker("", selection: $c.stance) {
                        Text("Fights in melee").tag(Stance.melee)
                        Text("Stays at range").tag(Stance.ranged)
                    }.frame(width: 170).onChange(of: c.stance) { _ in model.persist() }
                }
                Text(c.cls.info.blurb).font(.callout).foregroundColor(.secondary)
                HStack {
                    Text("XP").font(.caption)
                    Bar(value: c.xp / c.xpToNext, color: .purple)
                    Text(c.level >= Character.levelCap ? "level cap" :
                         "\(Int(c.xp)) / \(Int(c.xpToNext)) · \(Int(max(0, c.xpToNext - c.xp))) to level \(c.level + 1)")
                        .font(.caption).monospacedDigit().foregroundColor(.secondary).fixedSize()
                }

                HStack(alignment: .top, spacing: 12) {
                    Panel(title: "Stats") {
                        ForEach(Stat.allCases) { s in
                            HStack {
                                Text(s.label).font(.system(.body, design: .monospaced)).frame(width: 40, alignment: .leading)
                                Text("\(c.stats[s])").monospacedDigit().frame(width: 34, alignment: .trailing)
                                Text(s.help).font(.caption).foregroundColor(.secondary)
                            }
                        }
                        Divider()
                        Text("HP \(Int(c.maxHP))   Mana \(Int(c.maxMana))   AC \(Int(c.ac))   Weapon \(Int(c.weapon.dmg)) / \(String(format: "%.1f", c.weapon.delay))s")
                            .font(.callout).monospacedDigit()
                        let worn = Element.allCases.filter { c.resist($0) > 0 }
                        if !worn.isEmpty {
                            Text("Resists: " + worn.map { "\($0.label) \(c.resist($0)) (\(Int((Character.resistShare(c.resist($0)) * 100).rounded()))% turned aside)" }.joined(separator: "   "))
                                .font(.caption).monospacedDigit().foregroundColor(.secondary).fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    Panel(title: "Equipment") {
                        ForEach(Slot.allCases) { s in
                            HStack(alignment: .top) {
                                Text(s.label).font(.caption).foregroundColor(.secondary).frame(width: 56, alignment: .leading)
                                if let it = c[s] {
                                    ItemIcon(item: it, size: 24)
                                    VStack(alignment: .leading, spacing: 0) {
                                        Text(it.name).foregroundColor(rarityColor(it.rarity))
                                        Text(it.summary).font(.caption2).foregroundColor(.secondary)
                                    }
                                    Spacer()
                                    Button("×") { c.gear[s.rawValue] = nil; model.save.stash.append(it); model.persist() }.buttonStyle(.borderless)
                                } else { Text("—").foregroundColor(.secondary) }
                            }
                        }
                        Button("Equip best from stash") { equipBest() }
                    }
                }

                Panel(title: "Skills — improve with use, capped at \(Int(c.skillCap)) for level \(c.level)") {
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], alignment: .leading, spacing: 5) {
                        ForEach(Skills.relevant(c), id: \.self) { id in
                            HStack(spacing: 6) {
                                Text(Skills.name(id)).frame(width: 110, alignment: .leading)
                                Bar(value: c.skill(id) / c.skillCap, color: c.skill(id) / c.skillCap >= Skills.par ? .green : .orange, height: 6)
                                Text("\(Int(c.skill(id)))").monospacedDigit().frame(width: 30, alignment: .trailing)
                            }
                            .font(.callout)
                            .help(Skills.help(id))
                        }
                    }
                    Text("Green is at or above par (70% of cap) and gives a bonus; orange is below par and costs you. Hover a skill for what it does.")
                        .font(.caption).foregroundColor(.secondary)
                }

                Panel(title: "Abilities") {
                    Text("Everything you know is ready in a zone. Ticked abilities sit on the numbered bar (the first ten get a key); the rest are in the Spells menu beside it.")
                        .font(.caption).foregroundColor(.secondary)
                    if !(c.unread ?? []).isEmpty {
                        HStack {
                            Text("New since you last looked: " + (c.unread ?? []).compactMap { Abilities.all[$0]?.name }.joined(separator: ", "))
                                .font(.callout).bold().foregroundColor(.yellow).fixedSize(horizontal: false, vertical: true)
                            Spacer()
                            Button("Got it") { c.unread = nil; model.persist() }
                        }
                    }
                    ForEach(c.itemAbilities, id: \.self) { id in
                        if let ab = Abilities.all[id] {
                            VStack(alignment: .leading, spacing: 1) {
                                Text("\(ab.name) · from gear").bold().foregroundColor(.yellow)
                                Text(ab.desc).font(.caption).foregroundColor(.secondary).fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }
                    if let pr = c[.weapon]?.proc {
                        VStack(alignment: .leading, spacing: 1) {
                            Text("\(pr.name) · weapon proc" + (c.proc == nil ? " (needs level \(c[.weapon]?.procLevel ?? 1))" : "")).bold().foregroundColor(.yellow)
                            Text(pr.desc).font(.caption).foregroundColor(.secondary).fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    ForEach(c.cls.info.abilities, id: \.0) { id, lv in
                        if let ab = Abilities.all[id] {
                            HStack(alignment: .top) {
                                if lv <= c.level {
                                    Toggle("", isOn: Binding(get: { c.onBar(id) }, set: { on in
                                        var pins = c.barPins ?? [:]; pins[id] = on; c.barPins = pins; model.persist()
                                    }))
                                        .toggleStyle(.checkbox).labelsHidden()
                                        .help(c.onBar(id) ? "On the numbered bar. Untick to move it to the Spells menu." : "In the Spells menu. Tick to put it on the numbered bar.")
                                }
                                Text("\(lv)").monospacedDigit().frame(width: 22, alignment: .trailing).foregroundColor(.secondary)
                                VStack(alignment: .leading, spacing: 0) {
                                    let isNew = (c.unread ?? []).contains(id)
                                    Text(ab.name + (isNew ? "  · new" : "")).bold().foregroundColor(isNew ? .yellow : lv <= c.level ? .primary : .secondary)
                                    Text(ab.desc).font(.caption).foregroundColor(.secondary).fixedSize(horizontal: false, vertical: true)
                                    // Newly learned: where it has gone, how to use it and why, until "Got it".
                                    if isNew, let l = c.learned(since: lv - 1).first(where: { $0.id == id }) {
                                        Text([l.place, l.how, l.why].filter { !$0.isEmpty }.joined(separator: " "))
                                            .font(.caption).foregroundColor(.yellow.opacity(0.9)).fixedSize(horizontal: false, vertical: true)
                                    }
                                }
                                Spacer()
                                VStack(alignment: .trailing, spacing: 1) {
                                    Text(abilityStats(ab)).font(.caption2).foregroundColor(.secondary).monospacedDigit()
                                    if lv <= c.level && ab.isBuff {
                                        let plan = c.buffPlan?[id] ?? []
                                        GameMenuButton(title: plan.isEmpty ? "auto-buff: off" : plan.contains("*") ? "auto-buff: everyone" : "auto-buff: " + plan.joined(separator: ", "),
                                                       color: plan.isEmpty ? .gray : .green) { close in
                                            MenuPanel(width: 230, rows: model.save.roster.count + 2) {
                                                MenuRow(text: "Off", on: plan.isEmpty) { setPlan(id, []); close() }
                                                MenuRow(text: "Everyone who comes along", on: plan.contains("*")) { setPlan(id, ["*"]); close() }
                                                MenuLine()
                                                ForEach(model.save.roster) { m in
                                                    MenuRow(text: m.name, on: plan.contains(m.name)) {
                                                        var p = plan.filter { $0 != "*" }
                                                        if let i = p.firstIndex(of: m.name) { p.remove(at: i) } else { p.append(m.name) }
                                                        setPlan(id, p)
                                                    }
                                                }
                                            }
                                        }
                                    }
                                    if lv <= c.level, let note = c.buffPairNote(id) {
                                        Text(note).font(.caption2).foregroundColor(.green)
                                            .multilineTextAlignment(.trailing).fixedSize(horizontal: false, vertical: true).frame(maxWidth: 230, alignment: .trailing)
                                    }
                                    if lv < c.level && (ab.spell || ab.mpl > 0) {
                                        Stepper(c.castLevel(id) < c.level ? "cast as level \(c.castLevel(id))" : "full power",
                                                value: Binding(get: { c.castLevel(id) }, set: { c.setRank(id, $0); model.persist() }),
                                                in: lv...c.level)
                                            .font(.caption2)
                                            .foregroundColor(c.castLevel(id) < c.level ? .yellow : .secondary)
                                    }
                                }
                            }
                            .opacity(lv <= c.level ? 1 : 0.55)
                        }
                    }
                }

                MacrosEditor(c: $c)

                RulesEditor(c: $c)
            }
            .padding(14)
        }
        .frame(minWidth: 0, maxWidth: .infinity)
    }

    func setPlan(_ id: String, _ names: [String]) {
        var plan = c.buffPlan ?? [:]
        plan[id] = names.isEmpty ? nil : names
        c.buffPlan = plan
        model.persist()
    }

    func abilityStats(_ line: Ability) -> String {
        var p: [String] = []
        let ab = line.resolved(level: c.castLevel(line.id), cls: c.cls)
        let cost = ab.cost(level: c.castLevel(ab.id))
        let n = line.ranks(for: c.cls).count
        if n > 1 { p.append("rank \((line.ranks(for: c.cls).lastIndex { ($0.levels[c.cls] ?? 1) <= c.castLevel(line.id) } ?? 0) + 1) of \(n)") }
        if cost > 0 { p.append("\(Int(cost)) mana") }
        if ab.cast > 0 { p.append("\(String(format: "%.1f", ab.cast))s cast") }
        if ab.cd > 0 { p.append("\(Int(ab.cd))s cd") }
        return p.joined(separator: " · ")
    }

    func equipBest() {
        for s in Slot.allCases {
            let cur = c[s]?.score(for: c.cls) ?? -1
            guard let best = model.save.stash.filter({ $0.slot == s && $0.canEquip(c) })
                .max(by: { $0.score(for: c.cls) < $1.score(for: c.cls) }), best.score(for: c.cls) > cur else { continue }
            model.save.stash.removeAll { $0.id == best.id }
            if let old = c.equip(best) { model.save.stash.append(old) }
        }
        model.persist()
    }
}

func rarityColor(_ r: Int) -> Color { r >= 2 ? .orange : r == 1 ? Color(red: 0.45, green: 0.7, blue: 1) : .primary }

struct RulesEditor: View {
    @EnvironmentObject var model: AppModel
    @Binding var c: Character

    var actions: [String] { c.cls.info.abilities.map { $0.0 } + c.itemAbilities + [Special.pull, Special.stand, Special.heal, Special.tap, Special.dots, Special.root] }

    var body: some View {
        Panel(title: "Script — what \(c.name) does when you are not driving") {
            Text("Checked top to bottom several times a second; the first rule that applies and is ready fires. With no rule firing, melee characters attack the party's target and everyone else holds formation. Rules for abilities not yet learned are skipped.")
                .font(.caption).foregroundColor(.secondary).fixedSize(horizontal: false, vertical: true)
            HStack {
                Text("By themselves they:").font(.caption)
                Picker("", selection: $c.tactics) {
                    Text("Usual: full script in the group, support only as a helper").tag(Tactics?.none)
                    ForEach(Tactics.allCases) { t in Text("\(t.label): \(t.help)").tag(Tactics?.some(t)) }
                }.labelsHidden().frame(maxWidth: 460)
            }
            if let off = c.scriptOff, !off.isEmpty {
                HStack {
                    Text("Never cast by the script: " + off.map { Abilities.all[$0]?.name ?? $0 }.joined(separator: ", ")).font(.caption).foregroundColor(.orange)
                    Button("Clear") { c.scriptOff = nil; model.persist() }
                }
            }
            HStack {
                let mine = c.scriptBackup ?? []
                Text(mine.isEmpty ? "Back-up only for: nothing" : "Back-up only for: " + mine.map { Abilities.all[$0]?.name ?? $0 }.joined(separator: ", "))
                    .font(.caption).foregroundColor(mine.isEmpty ? .secondary : .orange)
                let known = c.cls.info.abilities.filter { $0.1 <= c.level }
                GameMenuButton(title: "Change") { _ in
                    MenuPanel(width: 240, rows: known.count) {
                        ForEach(known, id: \.0) { id, _ in
                            MenuRow(text: Abilities.all[id]?.name ?? id, on: mine.contains(id)) {
                                var list = mine
                                if let i = list.firstIndex(of: id) { list.remove(at: i) } else { list.append(id); c.scriptOff?.removeAll { $0 == id } }
                                c.scriptBackup = list.isEmpty ? nil : list
                                model.persist()
                            }
                        }
                    }
                }
                Text("Left to another member who has the same spell and can cast it; yours when nobody can.").font(.caption).foregroundColor(.secondary)
            }
            ForEach(Array(c.rules.enumerated()), id: \.element.id) { i, r in
                HStack(spacing: 6) {
                    Text("\(i + 1)").monospacedDigit().foregroundColor(.secondary).frame(width: 18)
                    Picker("", selection: $c.rules[i].cond) { ForEach(CondKind.allCases) { Text($0.label).tag($0) } }
                        .labelsHidden().frame(width: 230)
                    if r.cond.usesValue {
                        Stepper("\(r.value)\(r.cond.isPercent ? "%" : "")", value: $c.rules[i].value, in: 0...100, step: r.cond.isPercent ? 5 : 1)
                            .frame(width: 84).monospacedDigit()
                    } else { Spacer().frame(width: 84) }
                    Text("→")
                    Picker("", selection: $c.rules[i].action) { ForEach(actions, id: \.self) { Text(Special.name($0)).tag($0) } }
                        .labelsHidden().frame(width: 160)
                    Button("↑") { c.rules.swapAt(i, i - 1); model.persist() }.disabled(i == 0)
                    Button("↓") { c.rules.swapAt(i, i + 1); model.persist() }.disabled(i == c.rules.count - 1)
                    Button("×") { c.rules.remove(at: i); model.persist() }
                }
                .buttonStyle(.borderless)
            }
            HStack {
                Button("Add rule") { c.rules.append(Rule(.always, 0, actions[0])); model.persist() }
                Button("Reset to class default") { c.rules = defaultRules(c.cls); model.persist() }
            }
        }
        .onChange(of: c.rules) { _ in model.persist() }
        .onChange(of: c.tactics) { _ in model.persist() }
    }
}

struct MacrosEditor: View {
    @EnvironmentObject var model: AppModel
    @Binding var c: Character
    @State var showHelp = false

    var body: some View {
        Panel(title: "Hotkeys — your own commands for when you are driving \(c.name)") {
            Text("Each hotkey runs a list of slash commands in order. Give it a key, a trigger, or both. A hotkey's key overrides the built-in use of that key.")
                .font(.caption).foregroundColor(.secondary).fixedSize(horizontal: false, vertical: true)
            ForEach(Array((c.macros ?? []).enumerated()), id: \.element.id) { i, _ in
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        TextField("Name", text: bind(i).name).frame(width: 130)
                        TextField("Key", text: bind(i).key).frame(width: 44)
                            .onChange(of: c.macros?[i].key ?? "") { v in if v.count > 1 { c.macros?[i].key = String(v.suffix(1)) } }
                        Picker("", selection: bind(i).trigger) { ForEach(MacroTrigger.allCases) { Text($0.label).tag($0) } }
                            .labelsHidden().frame(width: 240)
                        Spacer()
                        Button("×") { c.macros?.remove(at: i); model.persist() }.buttonStyle(.borderless)
                    }
                    TextEditor(text: bind(i).text)
                        .font(.system(.callout, design: .monospaced))
                        .frame(height: 58)
                        .overlay(RoundedRectangle(cornerRadius: 4).stroke(Color.white.opacity(0.15)))
                }
                .textFieldStyle(.roundedBorder)
                .padding(.vertical, 2)
            }
            HStack {
                Button("Add hotkey") {
                    c.macros = (c.macros ?? []) + [Macro(name: "Open", text: "/assist\n/attack on")]
                    model.persist()
                }
                Button(showHelp ? "Hide commands" : "Show commands") { showHelp.toggle() }
            }
            if showHelp {
                Text(Macro.help).font(.system(size: 11, design: .monospaced)).foregroundColor(.secondary)
                    .fixedSize(horizontal: false, vertical: true).textSelection(.enabled)
            }
        }
        .onChange(of: c.macros) { _ in model.persist() }
    }

    func bind(_ i: Int) -> Binding<Macro> {
        Binding(get: { (c.macros ?? [])[safe: i] ?? Macro(name: "", text: "") },
                set: { if i < (c.macros?.count ?? 0) { c.macros?[i] = $0 } })
    }
}

extension Array {
    subscript(safe i: Int) -> Element? { indices.contains(i) ? self[i] : nil }
}

struct StashView: View {
    @EnvironmentObject var model: AppModel
    @State var search = ""
    @State var slot: Slot?
    // The quality filter, the two checkboxes and the sort order are remembered between sessions.
    @AppStorage("stashRarity") var rarity = -1              // -1 any, else minimum rarity
    @AppStorage("stashOnlyUsable") var onlyUsable = false
    @AppStorage("stashOnlyUpgrades") var onlyUpgrades = false
    @AppStorage("stashSort") var sort = "level"
    @State var onlyTrash = false
    @State var confirmDiscard = false
    /// The names whose copies are listed out below their line.
    @State var open: Set<String> = []

    var who: Character? { model.index(of: model.selected).map { model.save.roster[$0] } }

    /// How much better (or worse) an item is than what the selected character is wearing in that slot.
    func gain(_ it: Item, _ c: Character) -> Double { it.score(for: c.cls) - (c[it.slot]?.score(for: c.cls) ?? 0) }

    var shown: [Item] {
        let c = who
        let q = search.lowercased()
        var items = model.save.stash.filter { it in
            if let s = slot, it.slot != s { return false }
            if it.rarity < rarity { return false }
            if !q.isEmpty && !(it.name.lowercased().contains(q) || it.summary.lowercased().contains(q)) { return false }
            if let c = c {
                if onlyTrash && !isTrash(it) { return false }
                if onlyUsable && !it.canEquip(c) { return false }
                if onlyUpgrades && !(it.canEquip(c) && gain(it, c) > 0) { return false }
            }
            return true
        }
        switch sort {
        case "slot": items.sort { ($0.slot.rawValue, -$0.level) < ($1.slot.rawValue, -$1.level) }
        case "rarity": items.sort { ($0.rarity, $0.level) > ($1.rarity, $1.level) }
        case "best": if let c = c { items.sort { gain($0, c) > gain($1, c) } }
        default: items.sort { ($0.level, $0.rarity) > ($1.level, $1.rarity) }
        }
        return items
    }

    var body: some View {
        let all = shown
        let groups = grouped(all, for: who)
        VStack(alignment: .leading, spacing: 6) {
            Text("STASH — \(all.count) of \(model.save.stash.count) items").font(.caption).bold().foregroundColor(.secondary)
            TextField("Search name or stat (e.g. WIS, plate, CLR)", text: $search).textFieldStyle(.roundedBorder)
            HStack(spacing: 4) {
                Picker("", selection: $slot) {
                    Text("Any slot").tag(Slot?.none)
                    ForEach(Slot.allCases) { Text($0.label).tag(Slot?.some($0)) }
                }.labelsHidden()
                Picker("", selection: $rarity) {
                    Text("Any quality").tag(-1); Text("Magic +").tag(1); Text("Rare").tag(2)
                }.labelsHidden()
            }
            if let c = who {
                Toggle("\(c.name) can equip", isOn: $onlyUsable).font(.caption)
                Toggle("Upgrades for \(c.name) only", isOn: $onlyUpgrades).font(.caption)
            }
            Toggle("Trash only: no upgrade for anyone on the roster", isOn: $onlyTrash).font(.caption)
            Picker("Sort", selection: $sort) {
                Text("Level").tag("level"); Text("Slot").tag("slot"); Text("Quality").tag("rarity")
                if who != nil { Text("Best for me").tag("best") }
            }.pickerStyle(.segmented).labelsHidden()
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 5) {
                    ForEach(groups) { g in
                        row(g.best, count: g.count, group: g)
                        if g.mixed && open.contains(g.name) {
                            ForEach(g.kinds, id: \.item.id) { k in row(k.item, count: k.count, group: nil).padding(.leading, 18) }
                        }
                    }
                }
            }
            Button("Throw away all \(all.count) shown…") { confirmDiscard = true }
                .disabled(all.isEmpty)
                .help("Discards every item the filters above are showing.")
                .confirmationDialog("Throw away \(all.count) item\(all.count == 1 ? "" : "s")?", isPresented: $confirmDiscard) {
                    Button("Throw away \(all.count)", role: .destructive) {
                        let ids = Set(all.map { $0.id })
                        model.save.stash.removeAll { ids.contains($0.id) }
                        model.persist()
                    }
                    Button("Keep them", role: .cancel) {}
                } message: {
                    Text("Everything in the list right now goes: \(all.filter { $0.rarity >= 2 }.count) rare, \(all.filter { $0.rarity == 1 }.count) magic, \(all.filter { $0.rarity <= 0 }.count) plain. This cannot be undone.")
                }
        }
        .padding(12)
    }

    func discard(_ ids: [UInt64]) {
        let gone = Set(ids)
        model.save.stash.removeAll { gone.contains($0.id) }
        model.persist()
    }

    /// One line of the list. With a group it stands for every copy of the name and shows the best
    /// of them; when the copies differ, the count opens the list of them, one line to a kind, and
    /// those lines (no group) are where a single copy is equipped or thrown away.
    @ViewBuilder func row(_ it: Item, count: Int, group: ItemGroup?) -> some View {
        let c = who
        let ok = c.map { it.canEquip($0) } ?? false
        let tooLow = c.map { it.usable(by: $0.cls) && $0.level < it.requiredLevel } ?? false
        let g = c.map { gain(it, $0) } ?? 0
        let mixed = group?.mixed ?? false
        HStack(alignment: .top) {
            ItemIcon(item: it, size: group == nil ? 20 : 28)
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 4) {
                    if group != nil { Text(it.name).foregroundColor(rarityColor(it.rarity)) }
                    if mixed, let grp = group {
                        Button {
                            if open.contains(grp.name) { open.remove(grp.name) } else { open.insert(grp.name) }
                        } label: {
                            Text("×\(count) \(open.contains(grp.name) ? "▾" : "▸")").font(.caption).bold().foregroundColor(.secondary)
                        }.help("\(count) of these, not all alike. This is the best\(c.map { " for " + $0.name } ?? ""). Click to see the others.")
                    } else if count > 1 {
                        Text("×\(count)").font(.caption).bold().foregroundColor(.secondary)
                    }
                    if ok && g > 0.5 { Text("▲").font(.caption2).foregroundColor(.green) }
                    if ok && g < -0.5 { Text("▼").font(.caption2).foregroundColor(.red) }
                }
                Text("\(it.slot.label) · lv \(it.level) · \(it.summary)").font(.caption2).foregroundColor(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                if tooLow { Text("needs level \(it.requiredLevel)").font(.caption2).foregroundColor(.orange) }
            }
            Spacer()
            Button("Equip") {
                guard let i = model.index(of: model.selected) else { return }
                model.save.stash.removeAll { $0.id == it.id }
                if let old = model.save.roster[i].equip(it) { model.save.stash.append(old) }
                model.persist()
            }.disabled(!ok).help(mixed ? "Equip this one, the best of the \(count)" : "")
            // A line that stands for copies that differ has no button to throw one away: which one would go is not plain.
            if !mixed {
                Button("×") { discard([it.id]) }.help(count > 1 ? "Throw one away" : "Throw away")
            }
            if count > 1 {
                Button("all") {
                    if let grp = group { discard(grp.items.map { $0.id }) } else {
                        var plain = it
                        plain.id = 0
                        discard(shown.filter { var o = $0; o.id = 0; return o == plain }.map { $0.id })
                    }
                }.font(.caption2).help("Throw away all \(count)")
            }
        }
        .buttonStyle(.borderless)
        .opacity(ok || c == nil ? 1 : 0.5)
    }

    /// Nobody on the roster whose class can use it would gain from wearing it, now or at a higher level.
    func isTrash(_ it: Item) -> Bool {
        !model.save.roster.contains { it.usable(by: $0.cls) && gain(it, $0) > 0 }
    }
}
