import GameCore
import SwiftUI

struct GuildView: View {
    @EnvironmentObject var model: AppModel
    @State var recruiting = false
    @State var confirmNew = false

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            // Roster
            VStack(alignment: .leading, spacing: 8) {
                Text("Train to Zone").font(.title2).bold()
                Text("Guild Hall").foregroundColor(.secondary)
                ScrollView {
                    VStack(spacing: 2) {
                        ForEach(model.save.roster) { c in
                            Button { model.selected = c.id } label: {
                                HStack {
                                    Circle().fill(color(c.cls.info.color)).frame(width: 10, height: 10)
                                    VStack(alignment: .leading) {
                                        Text(c.name).bold()
                                        Text("\(c.level) \(c.race.info.name) \(c.cls.info.name)").font(.caption).foregroundColor(.secondary)
                                    }
                                    Spacer()
                                    if c.unspent > 0 { Text("+\(c.unspent)").font(.caption).foregroundColor(.yellow) }
                                }
                                .padding(6)
                                .background(model.selected == c.id ? Color.accentColor.opacity(0.3) : Color.clear)
                                .cornerRadius(5)
                                .contentShape(Rectangle())
                            }.buttonStyle(.plain)
                        }
                    }
                }
                Text(groupLine).font(.caption).foregroundColor(.secondary).fixedSize(horizontal: false, vertical: true)
                Button("Recruit…") { recruiting = true }
                Button("Adventure") { model.screen = .adventure }
                    .keyboardShortcut(.defaultAction)
                    .disabled(model.save.roster.isEmpty)
                Button("New game…") { confirmNew = true }.buttonStyle(.borderless).font(.caption)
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
                    Text("Create yours. You set out alone; companions join as you grow: a second at level 3, a third at 6, and a full group of six by level 15.")
                        .foregroundColor(.secondary).multilineTextAlignment(.center).frame(maxWidth: 420)
                    Button("Create your first adventurer") { recruiting = true }.keyboardShortcut(.defaultAction)
                    Spacer()
                }.frame(maxWidth: .infinity)
            }

            StashView()
                .frame(width: 270)
                .background(Color.black.opacity(0.25))
        }
        .sheet(isPresented: $recruiting) { RecruitSheet(open: $recruiting) }
        .confirmationDialog("Start a new game? Every character and item will be deleted.", isPresented: $confirmNew) {
            Button("Delete everything and start over", role: .destructive) { model.newGame() }
        }
    }

    var groupLine: String {
        guard !model.save.roster.isEmpty else { return "" }
        let top = model.topLevel
        let now = GroupRules.maxGroup(level: top)
        let next = GroupRules.nextTier(after: top).map { " Group of \($0.size) at level \($0.level)." } ?? ""
        return "Highest level \(top): you can adventure with \(now == 1 ? "one character" : "a group of \(now)").\(next)"
    }
}

struct RecruitSheet: View {
    @EnvironmentObject var model: AppModel
    @Binding var open: Bool
    @State var name = ""
    @State var race: Race = .human
    @State var cls: ClassKind = .warrior

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Recruit an adventurer").font(.title3).bold()
            TextField("Name", text: $name).textFieldStyle(.roundedBorder)
            Picker("Race", selection: $race) { ForEach(Race.allCases) { Text($0.info.name).tag($0) } }
                .onChange(of: race) { r in if !r.info.classes.contains(cls) { cls = r.info.classes[0] } }
            Text(race.info.blurb).font(.caption).foregroundColor(.secondary)
            HStack(spacing: 10) {
                ForEach(Stat.allCases) { s in Text("\(s.label) \(race.info.stats[s] + cls.info.bonus[s])").font(.caption).monospacedDigit() }
            }
            Picker("Class", selection: $cls) { ForEach(race.info.classes) { Text($0.info.name).tag($0) } }
            Text(cls.info.blurb).font(.caption).foregroundColor(.secondary).fixedSize(horizontal: false, vertical: true)
            Text(model.save.roster.isEmpty ? "Starts at level 1." :
                 "Joins at level 1. To bring them up quickly, send them out with a veteran who buffs and heals (thorns, regeneration, run speed) but lets the recruit do the killing: experience is judged against the highest-level character who damaged the monster.")
                .font(.caption).fixedSize(horizontal: false, vertical: true)
            HStack {
                Button("Cancel") { open = false }
                Spacer()
                Button("Recruit") {
                    let c = Character(name: name.trimmingCharacters(in: .whitespaces), race: race, cls: cls)
                    model.save.roster.append(c)
                    model.selected = c.id
                    model.persist()
                    open = false
                }
                .keyboardShortcut(.defaultAction)
                .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
        .padding(18)
        .frame(width: 520)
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
                    Text("Level \(c.level) \(c.race.info.name) \(c.cls.info.name)").foregroundColor(.secondary)
                    Spacer()
                    Picker("", selection: $c.stance) {
                        Text("Fights in melee").tag(Stance.melee)
                        Text("Stays at range").tag(Stance.ranged)
                    }.frame(width: 170).onChange(of: c.stance) { _ in model.persist() }
                }
                Text(c.cls.info.blurb).font(.callout).foregroundColor(.secondary)
                HStack { Text("XP").font(.caption); Bar(value: c.xp / c.xpToNext, color: .purple) }

                HStack(alignment: .top, spacing: 12) {
                    Panel(title: "Stats — \(c.unspent) points to spend") {
                        ForEach(Stat.allCases) { s in
                            HStack {
                                Text(s.label).font(.system(.body, design: .monospaced)).frame(width: 40, alignment: .leading)
                                Text("\(c.stats[s])").monospacedDigit().frame(width: 34, alignment: .trailing)
                                Button("+") { c.base[s] += 1; c.unspent -= 1; model.persist() }.disabled(c.unspent <= 0)
                                Button("+5") { c.base[s] += 5; c.unspent -= 5; model.persist() }.disabled(c.unspent < 5)
                                Text(s.help).font(.caption).foregroundColor(.secondary)
                            }
                        }
                        Divider()
                        Text("HP \(Int(c.maxHP))   Mana \(Int(c.maxMana))   AC \(Int(c.ac))   Weapon \(Int(c.weapon.dmg)) / \(String(format: "%.1f", c.weapon.delay))s")
                            .font(.callout).monospacedDigit()
                    }
                    Panel(title: "Equipment") {
                        ForEach(Slot.allCases) { s in
                            HStack(alignment: .top) {
                                Text(s.label).font(.caption).foregroundColor(.secondary).frame(width: 56, alignment: .leading)
                                if let it = c[s] {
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
                    ForEach(c.cls.info.abilities, id: \.0) { id, lv in
                        if let ab = Abilities.all[id] {
                            HStack(alignment: .top) {
                                Text("\(lv)").monospacedDigit().frame(width: 22, alignment: .trailing).foregroundColor(.secondary)
                                VStack(alignment: .leading, spacing: 0) {
                                    Text(ab.name).bold().foregroundColor(lv <= c.level ? .primary : .secondary)
                                    Text(ab.desc).font(.caption).foregroundColor(.secondary).fixedSize(horizontal: false, vertical: true)
                                }
                                Spacer()
                                Text(abilityStats(ab)).font(.caption2).foregroundColor(.secondary).monospacedDigit()
                            }
                            .opacity(lv <= c.level ? 1 : 0.55)
                        }
                    }
                }

                RulesEditor(c: $c)
            }
            .padding(14)
        }
        .frame(minWidth: 0, maxWidth: .infinity)
    }

    func abilityStats(_ ab: Ability) -> String {
        var p: [String] = []
        let cost = ab.cost(level: c.level)
        if cost > 0 { p.append("\(Int(cost)) mana") }
        if ab.cast > 0 { p.append("\(String(format: "%.1f", ab.cast))s cast") }
        if ab.cd > 0 { p.append("\(Int(ab.cd))s cd") }
        return p.joined(separator: " · ")
    }

    func equipBest() {
        for s in Slot.allCases {
            let cur = c[s]?.score(for: c.cls) ?? -1
            guard let best = model.save.stash.filter({ $0.slot == s && $0.usable(by: c.cls) && $0.level <= c.level + 5 })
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

    var actions: [String] { c.cls.info.abilities.map { $0.0 } + [Special.pull, Special.stand] }

    var body: some View {
        Panel(title: "Script — what \(c.name) does when you are not driving") {
            Text("Checked top to bottom several times a second; the first rule that applies and is ready fires. With no rule firing, melee characters attack the party's target and everyone else holds formation. Rules for abilities not yet learned are skipped.")
                .font(.caption).foregroundColor(.secondary).fixedSize(horizontal: false, vertical: true)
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
    }
}

struct StashView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("STASH — \(model.save.stash.count) items").font(.caption).bold().foregroundColor(.secondary)
            ScrollView {
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(model.save.stash.sorted { ($0.slot.rawValue, -$0.level) < ($1.slot.rawValue, -$1.level) }) { it in
                        let sel = model.index(of: model.selected)
                        let ok = sel.map { it.usable(by: model.save.roster[$0].cls) } ?? false
                        HStack(alignment: .top) {
                            VStack(alignment: .leading, spacing: 0) {
                                Text(it.name).foregroundColor(rarityColor(it.rarity))
                                Text("\(it.slot.label) · lv \(it.level) · \(it.summary)").font(.caption2).foregroundColor(.secondary)
                            }
                            Spacer()
                            Button("Equip") {
                                guard let i = sel else { return }
                                model.save.stash.removeAll { $0.id == it.id }
                                if let old = model.save.roster[i].equip(it) { model.save.stash.append(old) }
                                model.persist()
                            }.disabled(!ok)
                            Button("×") { model.save.stash.removeAll { $0.id == it.id }; model.persist() }
                        }
                        .buttonStyle(.borderless)
                        .opacity(ok ? 1 : 0.5)
                    }
                }
            }
        }
        .padding(12)
    }
}
