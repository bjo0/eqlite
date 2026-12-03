import Foundation
import GameCore

/// `simcheck groups`: items of one name are gathered into one group whatever their level, and the
/// best copy comes first: the best the adventurer can wear now if one is named, else the highest
/// level, then the rarer.
func groupCheck() {
    var rng = RNG(seed: 7)
    var failures: [String] = []
    func check(_ ok: Bool, _ what: String) { if !ok { failures.append(what) } }
    func plate(_ level: Int, _ rarity: Int = 0, id: UInt64) -> Item {
        var it = Item.make(slot: .chest, level: level, rarity: rarity, armor: .plate, rng: &rng)
        it.name = "Test Breastplate"; it.id = id
        return it
    }
    let low = plate(8, id: 1), high = plate(30, id: 2), mid = plate(14, 2, id: 3)
    var twin = low; twin.id = 4
    var ring = Item.make(slot: .ring, level: 5, rarity: 1, rng: &rng); ring.name = "Test Ring"; ring.id = 5
    let items = [low, ring, high, mid, twin]

    let g = grouped(items)
    check(g.map { $0.name } == ["Test Breastplate", "Test Ring"], "two names make two groups, in the order first seen")
    check(g[0].count == 4 && g[1].count == 1, "every copy is counted: \(g.map { $0.count })")
    check(g[0].best.id == 2, "with nobody in mind the highest level is best (got level \(g[0].best.level))")
    check(g[0].mixed && !g[1].mixed, "a group of differing copies is mixed, a single item is not")
    check(g[0].kinds.count == 3 && g[0].kinds.last?.count == 2, "identical copies are one kind with a count: \(g[0].kinds.map { $0.count })")

    // A level 12 warrior cannot wear the level 30 piece (it needs 26), so the best for them is the level 14 one.
    let young = Character(name: "Young", cls: .warrior, level: 12)
    check(grouped(items, for: young)[0].best.id == 3, "for a level 12 warrior the best is the best they can wear now")
    let old = Character(name: "Old", cls: .warrior, level: 40)
    check(grouped(items, for: old)[0].best.id == 2, "for a level 40 warrior the best is the level 30 piece")
    // A wizard can wear none of the plate: the group still shows, highest level first.
    let wiz = Character(name: "Wiz", cls: .wizard, level: 40)
    check(grouped(items, for: wiz)[0].best.id == 2, "for someone who can wear none of them the highest level is shown")

    // Same level and rarity, different rolls: the one that scores higher for the class wins.
    var a = plate(20, 1, id: 10), b = a
    b.id = 11; a.ac += 5
    check(grouped([b, a], for: old)[0].best.id == 10 && grouped([b, a])[0].best.id == 10, "of two at one level the one with more on it is best")

    print("item groups: \(failures.isEmpty ? "all checks pass" : "\(failures.count) FAILED")")
    for f in failures { print("  FAIL: \(f)") }
    if !failures.isEmpty { exit(1) }
}
