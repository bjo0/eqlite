import GameCore
import SwiftUI

/// A reward put in your hands: what it is, what it does, and who in the guild it is for.
struct RewardCard: View {
    @EnvironmentObject var model: AppModel
    let found: Found
    let item: Item

    /// Everyone on the roster whose class can use it, with whether it betters what they wear.
    var takers: [(c: Character, better: Bool, tooLow: Bool)] {
        model.save.roster.filter { item.usable(by: $0.cls) }.map { c in
            (c, item.score(for: c.cls) > (c[item.slot]?.score(for: c.cls) ?? 0), c.level < item.requiredLevel)
        }
    }

    var body: some View {
        let gold = Color(red: 0.85, green: 0.7, blue: 0.4)
        let classes = ClassKind.allCases.filter { item.usable(by: $0) }
        VStack(spacing: 10) {
            Text(found.detail.isEmpty ? "REWARD" : "QUEST REWARD").font(.caption).bold().foregroundColor(gold)
            if !found.detail.isEmpty { Text(found.detail).font(.callout).foregroundColor(.secondary) }
            ItemIcon(item: item, size: 72)
            Text(item.name).font(.title).bold().foregroundColor(rarityColor(item.rarity)).multilineTextAlignment(.center)
            Text(([item.slot.label] + (item.rarity >= 2 ? ["Rare"] : item.rarity == 1 ? ["Magic"] : []) + ["Level \(item.level)"]).joined(separator: " · "))
                .font(.callout).foregroundColor(.secondary)
            Divider()
            VStack(alignment: .leading, spacing: 3) {
                ForEach(item.properties.filter { !$0.hasPrefix("requires level") }, id: \.self) { p in
                    Text(p.prefix(1).uppercased() + p.dropFirst()).font(.system(size: 15, weight: .semibold))
                }
                if item.requiredLevel > 1 { Text("Requires level \(item.requiredLevel)").font(.callout).foregroundColor(.orange) }
                Text(classes.count == ClassKind.allCases.count ? "Anyone can use it" : "For: " + classes.map { $0.info.name }.joined(separator: ", "))
                    .font(.callout).foregroundColor(.secondary).fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Divider()
            VStack(alignment: .leading, spacing: 3) {
                if takers.isEmpty {
                    Text("Nobody in the guild can use it yet.").font(.callout).foregroundColor(.secondary)
                } else {
                    Text("In your guild").font(.caption).foregroundColor(.secondary)
                    ForEach(takers, id: \.c.id) { t in
                        HStack(spacing: 6) {
                            Circle().fill(color(t.c.cls.info.color)).frame(width: 8, height: 8)
                            Text(t.c.name).bold()
                            Text(t.tooLow ? "at level \(item.requiredLevel)" : t.better ? "better than what they wear" : "no better than what they wear")
                                .foregroundColor(t.tooLow ? .orange : t.better ? .green : .secondary)
                        }.font(.callout)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Text("It is in the guild stash.").font(.caption).foregroundColor(.secondary)
            Button { model.found.removeAll { $0.id == found.id } } label: { Label("Take it", systemImage: "checkmark") }
                .buttonStyle(MajorButton(primary: true)).frame(width: 240).keyboardShortcut(.defaultAction)
        }
        .padding(22)
        .frame(width: 420)
        .background(Color(red: 0.11, green: 0.10, blue: 0.09).opacity(0.98))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(gold.opacity(0.8), lineWidth: 1.5))
        .cornerRadius(10)
        .shadow(color: gold.opacity(0.4), radius: 24)
    }
}
