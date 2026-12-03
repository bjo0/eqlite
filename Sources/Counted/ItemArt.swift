import AppKit
import GameCore
import SwiftUI

/// Icons for equipment, drawn the same way as the sprites and the objects: a 16 by 16 text grid
/// for each kind of thing, tinted. Armour takes the colour of what it is made of; weapons and
/// jewellery take the colour of their rarity on the hilt or the stone.
enum ItemArt {
    static let blade = [
        "..............mm", ".............mmm", "............mmm.", "...........mmm..", "..........mmm...", ".........mmm....",
        "........mmm.....", ".......mmm......", "..c...mmm.......", "..cc.mmm........", "...ccmm.........", "....ccc.........",
        "...bbccc........", "..bb...cc.......", ".cb.............", ".c..............",
    ]
    static let pierce = [
        "", "", "...........m....", "..........mm....", ".........mmn....", "........mmn.....", ".......mmn......", "......mmn.......",
        "...c.mmn........", "....cmn.........", "....ccc.........", "...bb.c.........", "..bb............", ".cc.............",
    ]
    static let blunt = [
        "", "..........nmn...", ".........mmmmm..", "........nmmmmmn.", ".........mmmmm..", "........bnmmn...", ".......bb.n.....",
        "......bb........", ".....bb.........", "....bb..........", "...bb...........", "..cb............", ".cc.............",
    ]
    static let great = [
        ".......mm.......", "......mmmm......", "......mmnm......", "......mmnm......", "......mmnm......", "......mmnm......",
        "......mmnm......", "......mmnm......", "......mmnm......", "......mmnm......", "...cccccccccc...", "...cddddddddc...",
        "......bbbb......", "......bbbb......", "......bbbb......", ".......cc.......",
    ]
    static let staff = [
        "...........ccc..", "..........cchc..", "..........ccc...", ".........bb.....", "........bb......", ".......bb.......",
        "......bb........", ".....bb.........", "....bb..........", "...bb...........", "..bb............", ".bb.............",
    ]
    static let fist = [
        "", "..m..m..m..m....", "..m..m..m..m....", "..m..m..m..m....", "..n..n..n..n....", ".cccccccccccc...", ".chhhhhhhhhdc...",
        ".cccccccccccc...", ".cddddddddddc...", "..cccccccccc....", "....bbbbbb......", "....bbbbbb......",
    ]
    static let shield = [
        "", "..nnnnnnnnnnnn..", "..ncccccccccdn..", "..nchccccccddn..", "..ncccyyyccddn..", "..ncccyyyccddn..", "..ncccyyyccddn..",
        "..nccccccccddn..", "...nccccccddn...", "...nccccccddn...", "....nccccddn....", ".....nccddn.....", "......nddn......", ".......nn.......",
    ]
    static let orb = [
        "", "......cccc......", "....cchhcccc....", "...cchhccccdc...", "...chhcccccdd...", "..cchccccccddc..", "..ccccccccdddc..",
        "..cccccccdddcc..", "...cccccddddc...", "...ccddddddcc...", "....ccddddcc....", "......cccc......", "....yyyyyyyy....", "...yy.yyyy.yy...",
    ]
    static let bow = [
        "......bbb.......", "....bbw.........", "...bb.w.........", "..bb..w.........", "..b...w.........", ".bb...w.........",
        ".b....w.........", ".bc...wmmmmmmmn.", ".b....w.........", ".bb...w.........", "..b...w.........", "..bb..w.........",
        "...bb.w.........", "....bbw.........", "......bbb.......",
    ]
    static let head = [
        "", ".....cccccc.....", "...cchhhhcccc...", "..cchhccccccdc..", "..chccccccccdc..", "..ccccccccccdc..", "..ccccccccccdc..",
        "..cckkkkkkkkdc..", "..cck.kcck.kdc..", "..cccccccccddc..", "..ccc.cccc.ddc..", "..cc..cccc..dc..", "..cc...cc...dc..",
    ]
    static let face = [
        "", "", "..cccccccccccc..", ".cchhccccccccdc.", ".chkkkccckkkcdc.", ".cckkkccckkkcdc.", ".cccccccccccddc.", "..cccccddccccd..",
        "...ccccccccdd...", "....cckkkkcd....", ".....cccccd.....", "......cddd......",
    ]
    static let ear = [
        "", "......yyyy......", ".....yy..yy.....", ".....y....y.....", ".....yy..yy.....", "......yyyy......", ".......yy.......",
        "......cccc......", ".....chhccd.....", ".....chcccd.....", ".....cccddd.....", "......cddd......", ".......dd.......",
    ]
    static let neck = [
        "...yy......yy...", "..yy........yy..", "..y..........y..", "..y..........y..", "..yy........yy..", "...yy......yy...",
        "....yy....yy....", ".....yy..yy.....", "......yyyy......", ".....cccccc.....", "....cchhcccd....", "....chccccdd....",
        "....ccccdddd....", ".....cddddd.....", "......cddd......", ".......dd.......",
    ]
    static let shoulders = [
        "", "", "....ccccc.......", "..cchhhccccc....", ".cchhcccccccdc..", ".chcccccccccddc.", ".cccccccccccddc.", ".ccdddccccccddc.",
        ".cddnnddccccddc.", "..nn..nddddddd..", "........nnnnn...",
    ]
    static let back = [
        "....yccccccy....", "...cchhccccdc...", "...chccccccdc...", "..cchccccccddc..", "..cccccccccddc..", "..ccccdcccdddc..",
        "..ccccdcccdddc..", ".cccccdccccdddc.", ".ccccdccccdcddc.", ".ccccdccccdcddc.", ".ccccdccccdcddc.", ".cccdcccccdcddc.",
        ".cc.dccc.cdc.dc.", ".c...cc...c..d..",
    ]
    static let chest = [
        "", "..ccc......ccc..", ".cchcc....ccdcc.", ".chcccccccccddc.", ".cccchhccccdddc.", "..ccchccccdddc..", "...cccccccddc...",
        "...cccyyccddc...", "...cccyyccddc...", "...cccccccddc...", "...cccccccddc...", "...ccccccdddc...", "...cdddddddcc...", "....cccccccc....",
    ]
    static let arms = [
        "", "...ccccc........", "..cchhccc.......", "..chcccccc......", "..ccccccccc.....", "...cccccccdc....", "....ccccccddc...",
        ".....cccccddc...", "......ccccdddc..", ".......cccdddc..", "........ccdddc..", "........nnnnnn..", "........ccdddc..", ".........cccc...",
    ]
    static let wrist = [
        "", "", "....cccccccc....", "...cchhhhccdc...", "...ynnnnnnnny...", "...chccccccdc...", "...cccyyccddc...", "...cccyyccddc...",
        "...cccccccddc...", "...ynnnnnnnny...", "...ccccccdddc...", "....cddddddc....",
    ]
    static let hands = [
        "", "....c.c.c.......", "...cchchcc.c....", "...cchchcchc....", "...cchchcccc....", "...cccccccdc.c..", "...cccccccdcchc.",
        "...ccccccccdccc.", "...cccccccccdc..", "....cccccccdc...", "....ccccccddc...", ".....nnnnnnn....", ".....ccccddc....", ".....ccccddc....",
    ]
    static let waist = [
        "", "", "", "", "", ".cccccyyyyccccc.", ".chhhcy..ycdddc.", ".cccccy..ycdddc.", ".cdddcyyyycdddc.", ".......yy.......",
    ]
    static let legs = [
        "", "...cccccccccc...", "...ynnnnnnnny...", "...chccccccdc...", "...chccccccdc...", "...chcccccddc...", "...chcc..cddc...",
        "...chcc..cddc...", "...chcc..cddc...", "...chcc..cddc...", "...chcc..cddc...", "...cccc..cddc...", "...cddc..cddc...", "...cccc..cccc...",
    ]
    static let feet = [
        "", ".....ccccc......", ".....chccd......", ".....chccd......", ".....chccd......", ".....chccd......", ".....chccdd.....",
        ".....chcccdcc...", ".....chccccccc..", "....cchcccccddc.", "....cccccccdddc.", "....nnnnnnnnnnn.", "....nn..nnnnnnn.",
    ]
    static let ring = [
        "", "......hccd......", ".....cchcdd.....", "......cddd......", ".....yyyyyy.....", "....yyy..yyy....", "...yy......yy...",
        "...yy......yy...", "...yy......yy...", "...yy......yy...", "....yyy..yyy....", ".....yyyyyy.....",
    ]

    /// The colour rarity gives: a hilt, a stone, the edge of the tile.
    static func accent(_ rarity: Int) -> UInt32 { rarity >= 2 ? 0xF09030 : rarity == 1 ? 0x5AA0F0 : 0x9A8A6A }
    static func material(_ a: ArmorType) -> UInt32 { [0x7C6BB8, 0x9A6A3A, 0x8894A4, 0xBCC6D2][a.rawValue] }

    static func rows(_ it: Item) -> [String] {
        switch it.slot {
        case .weapon:
            switch it.weapon ?? .blade {
            case .blade: return blade
            case .blunt: return blunt
            case .pierce: return pierce
            case .great: return great
            case .staff: return staff
            case .fist: return fist
            }
        case .offhand: return it.casterOffhand ? orb : shield
        case .ranged: return bow
        case .head: return head
        case .face: return face
        case .ear: return ear
        case .neck: return neck
        case .shoulders: return shoulders
        case .back: return back
        case .chest: return chest
        case .arms: return arms
        case .wrist: return wrist
        case .hands: return hands
        case .waist: return waist
        case .legs: return legs
        case .feet: return feet
        case .ring: return ring
        }
    }

    static func tint(_ it: Item) -> UInt32 {
        switch it.slot {
        case .weapon, .ranged, .ear, .neck, .ring: return accent(it.rarity)
        case .offhand: return it.casterOffhand ? accent(max(1, it.rarity)) : 0x8894A4
        default: return it.armor.map(material) ?? accent(it.rarity)
        }
    }

    private static var cache: [String: CGImage] = [:]

    static func image(_ it: Item) -> CGImage {
        let key = "\(it.slot.rawValue)-\(it.weapon?.rawValue ?? "")-\(it.casterOffhand)-\(tint(it))"
        if let c = cache[key] { return c }
        let cg = Sprites.image(Sprites.grid(rows(it)), color: tint(it), skin: 0xE8B88A)
        cache[key] = cg
        return cg
    }

    /// One of everything, for the sprite sheet.
    static var samples: [(String, Item)] {
        var out: [(String, Item)] = []
        func item(_ slot: Slot, rarity: Int = 0, armor: ArmorType? = nil, weapon: WeaponKind? = nil, caster: Bool = false) -> Item {
            var it = Item(id: 0, name: "", slot: slot, level: 1, rarity: rarity)
            it.armor = armor; it.weapon = weapon; it.casterOffhand = caster
            return it
        }
        for (i, w) in WeaponKind.allCases.enumerated() { out.append((w.rawValue, item(.weapon, rarity: i % 3, weapon: w))) }
        out.append(("shield", item(.offhand))); out.append(("orb", item(.offhand, rarity: 1, caster: true))); out.append(("bow", item(.ranged)))
        let mats: [ArmorType] = [.cloth, .leather, .chain, .plate]
        for (i, s) in [Slot.head, .shoulders, .back, .chest, .arms, .wrist, .hands, .waist, .legs, .feet].enumerated() {
            out.append(("\(s.rawValue) \(mats[i % 4].label.lowercased())", item(s, armor: mats[i % 4])))
        }
        out.append(("face", item(.face, armor: .leather)))
        for (i, s) in [Slot.ear, .neck, .ring].enumerated() { out.append((s.rawValue, item(s, rarity: i))) }
        return out
    }
}

/// An item's icon on a dark tile edged in the colour of its rarity.
struct ItemIcon: View {
    let item: Item
    var size: CGFloat = 26
    var body: some View {
        Image(decorative: ItemArt.image(item), scale: 1)
            .interpolation(.none).resizable()
            .frame(width: size * 0.82, height: size * 0.82)
            .frame(width: size, height: size)
            .background(Color.black.opacity(0.45))
            .overlay(RoundedRectangle(cornerRadius: size * 0.16).stroke(color(ItemArt.accent(item.rarity)).opacity(item.rarity > 0 ? 0.9 : 0.35), lineWidth: 1))
            .cornerRadius(size * 0.16)
    }
}
