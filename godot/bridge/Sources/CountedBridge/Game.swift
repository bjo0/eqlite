import Foundation
import GameCore
import SwiftGodot

/// A part of a screen whose contents may be taller than it is: drawn in its own layer, cut off at
/// its edges, and moved by the wheel.
final class Pane {
    let box = Control(), layer = Layer()
    var x = 0.0, y = 0.0, w = 0.0, h = 0.0
    var scroll = 0.0, tall = 0.0
    init() {
        box.clipContents = true
        box.mouseFilter = .ignore
        box.addChild(node: layer)
    }
    func place(_ x: Double, _ y: Double, _ w: Double, _ h: Double) {
        self.x = x; self.y = y; self.w = w; self.h = max(0, h)
        box.setPosition(V(x, y)); box.setSize(V(w, max(0, h)))
        scroll = max(0, min(scroll, tall - self.h))
    }
    func holds(_ p: Vec2) -> Bool { box.visible && p.x >= x && p.x < x + w && p.y >= y && p.y < y + h }
}

/// The game outside a battle: the Guild Hall and the choosing of a place and a party. It owns the
/// guild being played and puts a Battle on the screen when the party sets out.
@Godot
class Game: Node2D {
    enum Screen { case hall, adventure, town, recruit, saves, night }
    var guild: Guild!
    var battle: Battle?
    var screen = Screen.hall
    var selected: UUID?
    var size = Vec2(1200, 800), mouse = Vec2.zero, clock = 0.0
    var hits: [(x: Double, y: Double, w: Double, h: Double, act: () -> Void)] = []
    let ui = Layer(), card = Layer(), top = Layer()
    /// A menu dropped from something clicked (Editors.swift), and the hotkey being edited with its fields.
    var popup: (x: Double, y: Double, w: Double, rows: () -> [PopRow])?
    var macroEdit: UUID?, showCommands = false, resetting: UUID?
    let macroName = LineEdit(), macroKey = LineEdit(), macroText = TextEdit()
    /// The card for handing out new gear (Assign.swift): up, and whether Throw away has been clicked once.
    var assigning = false, throwing = false
    var drawOn: CanvasItem?
    let rosterPane = Pane(), detailPane = Pane(), stashPane = Pane(), zonesPane = Pane()
    let journalPane = Pane(), classListPane = Pane(), classPane = Pane(), savesPane = Pane()
    var panes: [Pane] { [rosterPane, detailPane, stashPane, zonesPane, journalPane, classListPane, classPane, savesPane] }
    /// The list of saves (Saves.swift): the one being renamed, and the one whose Delete has been clicked once.
    var renaming: UUID?, deleting: UUID?
    /// This sitting (Evening.swift): Lark keeping quiet, adventures finished, what Edda has said about stopping.
    var hush = false, sittingOutings = 0, sittingBeat = false, sittingGrave = false, ledgerClosed = false
    var sittingSaid: Set<Sitting.Kind> = []
    let saveField = LineEdit()
    /// Talking, reading and the journal (Telling.swift), and the voice that reads them.
    var talk: Conversation?, note: Note?, journal = false, storyScroll = 0.0
    var plainShown: String?, folded: Conversation?
    var storyRect: (x: Double, y: Double, w: Double, h: Double) = (0, 0, 0, 0)
    var voiceQueue: [String] = [], voiceNow: String?, voiceWait = 0.0
    let voicePlayer = AudioStreamPlayer()
    /// Recruiting (Recruit.swift): the class whose page is open, and whether each one speaks as it opens.
    var recruitClass = ClassKind.warrior, autoplay = true
    let nameField = LineEdit()
    /// The adventure screen: the place chosen, who goes, and who walks beside as a helper.
    var scenarioID = "", party: [UUID] = [], helpers: [UUID] = []
    var zoneTops: [String: Double] = [:], showChosen = false
    let music = AudioStreamPlayer()
    var musicSpan: (Double, Double)?, muted = false, assetRoot = ""
    var shot: (path: String, seconds: Double)?, press: [Swift.Character] = [], pressed = 0

    let bronze = rgb(0x9E804C)
    var tallness: [String: Double] = [:]
    /// Slots on the gear panel whose no-better pieces are listed out.
    var openSlots: Set<String> = []
    /// Edda's closing of the ledger, waiting for the card to be free; and her word on the night screen.
    var ledgerDue: Note?, nightWord: Spoken?
    /// The gear panel as the doll and not the list, and the slot open under the doll.
    var gearDoll = false, dollSlot: String?
    var faces: [ClassKind: ImageTexture] = [:]
    /// The stash piece whose cross has been clicked once.
    var discarding: UInt64?

    override func _ready() {
        uiFont = ThemeDB.fallbackFont
        var args: [String] = []
        let raw = OS.getCmdlineUserArgs()
        for i in 0..<Int(raw.size()) { args.append(raw[i]) }
        let scale = DisplayServer.screenGetScale()
        if scale > 1, let w = getWindow() {
            Battle.windowSet = true
            w.contentScaleFactor = scale
            w.size = Vector2i(x: Int32(1200 * scale), y: Int32(800 * scale))
            w.moveToCenter()
        }
        // Asked for a place by name (or only for a picture): the test battle with its stock party, as before.
        if !args.isEmpty && !args.contains("--hall") {
            let b = Battle()
            battle = b
            addChild(node: b)
            return
        }
        var saves: String?
        var i = 0
        while i < args.count {
            switch args[i] {
            case "--saves" where i + 1 < args.count: saves = args[i + 1]; i += 1
            case "--shot" where i + 2 < args.count: shot = (args[i + 1], Double(args[i + 2]) ?? 2); i += 2
            case "--press" where i + 1 < args.count: press = Array(args[i + 1]); i += 1
            case "--mute": muted = true
            default: break
            }
            i += 1
        }
        guild = Guild(path: saves)
        selected = guild.save.roster.first?.id
        ui.textureFilter = .linear
        ui.paint = { [unowned self] in self.paint() }
        addChild(node: ui)
        rosterPane.layer.paint = { [unowned self] in self.paintRoster(self.rosterPane) }
        detailPane.layer.paint = { [unowned self] in self.paintDetail(self.detailPane) }
        stashPane.layer.paint = { [unowned self] in self.paintStash(self.stashPane) }
        zonesPane.layer.paint = { [unowned self] in self.paintZones(self.zonesPane) }
        journalPane.layer.paint = { [unowned self] in self.paintJournalPane(self.journalPane) }
        classListPane.layer.paint = { [unowned self] in self.paintClassList(self.classListPane) }
        classPane.layer.paint = { [unowned self] in self.paintClassPage(self.classPane) }
        savesPane.layer.paint = { [unowned self] in self.paintSaves(self.savesPane) }
        saveField.maxLength = 40; saveField.visible = false
        saveField.textSubmitted.connect { [unowned self] _ in self.commitRename() }
        nameField.maxLength = 18
        nameField.visible = false
        nameField.textSubmitted.connect { [unowned self] _ in self.recruit() }
        addChild(node: nameField)
        for p in panes { p.layer.textureFilter = .linear; addChild(node: p.box) }
        addChild(node: saveField)
        card.textureFilter = .linear
        card.paint = { [unowned self] in if self.screen == .hall { self.paintAssign(); self.paintMacro() }; self.paintTelling(look: self.screen == .town) }
        addChild(node: card)
        macroName.maxLength = 18; macroKey.maxLength = 1
        for f in [macroName, macroKey, macroText] as [Control] { f.visible = false; addChild(node: f) }
        top.textureFilter = .linear
        top.paint = { [unowned self] in self.paintPopup() }
        addChild(node: top)
        addChild(node: music); addChild(node: voicePlayer)
        // The folder above the project's. On Windows the path starts with a drive ("D:/..."), so
        // nothing is put in front of it; elsewhere it starts with "/" and keeps it.
        var above = ProjectSettings.globalizePath("res://")
        while above.hasSuffix("/") { above.removeLast() }
        if let cut = above.lastIndex(of: "/") { above = String(above[..<cut]) }
        assetRoot = above + "/Assets"
        home()
        greet()
    }

    /// Back in the hall, from a battle or at the start.
    func home() {
        if let b = battle { b.queueFree(); battle = nil }
        screen = .hall
        if selected == nil || guild.index(of: selected) == nil { selected = guild.save.roster.first?.id }
        RenderingServer.setDefaultClearColor(Color(r: 0.12, g: 0.11, b: 0.1, a: 1))
        ui.visible = true; card.visible = true; top.visible = true
        // New gear is put in front of the player as they come home.
        assigning = incoming != nil; throwing = false
        startMusic()
    }

    // MARK: Music

    /// The theme at the stage the guild has earned: one piece in six stages of 70 seconds.
    func startMusic() {
        let p = assetRoot + "/Music/theme.mp3"
        guard !muted, FileAccess.fileExists(path: p), let s = AudioStreamMP3.loadFromFile(path: p) else { return }
        let st = max(0, min(5, guild.topLevel / 10))
        music.stream = s
        musicSpan = (Double(st) * 70 + (st == 0 ? 0 : 3), Double(st + 1) * 70 - 3)
        music.volumeLinear = 0
        music.play(fromPosition: musicSpan?.0 ?? 0)
    }

    func tickMusic(_ dt: Double) {
        guard let span = musicSpan, battle == nil else { return }
        var want = muted ? 0 : voiceBusy ? 0.12 : 0.32
        let at = Double(music.getPlaybackPosition())
        if at >= span.1 - 2.5 || !music.playing { want = 0 }
        if (at >= span.1 || !music.playing) && !muted { music.play(fromPosition: span.0) }
        let now = Double(music.volumeLinear), step = dt / 2.5 * 0.32
        music.volumeLinear = now < want ? min(want, now + step) : max(want, now - step)
    }

    // MARK: Each frame

    override func _process(delta: Double) {
        guard battle == nil, guild != nil else { return }
        clock += min(0.1, delta)
        if let vp = getViewport() {
            let r = vp.getVisibleRect().size
            size = Vec2(Double(r.x), Double(r.y))
            let m = vp.getMousePosition()
            mouse = Vec2(Double(m.x), Double(m.y))
        }
        tickMusic(min(0.1, delta))
        tickVoice(min(0.1, delta))
        tryKeys()
        guard battle == nil else { return }      // a key just pressed may have set out
        showLedger()
        if guild.save.asleep != nil, screen != .night { toNight() }      // asleep is asleep: nothing leads back in
        hits = []
        // Where each scrolling part sits on this screen. What is in them is drawn after this, by their own layers.
        let hall = screen == .hall
        rosterPane.box.visible = hall; detailPane.box.visible = hall && guild.index(of: selected) != nil
        stashPane.box.visible = hall; zonesPane.box.visible = screen == .adventure
        journalPane.box.visible = screen == .town
        classListPane.box.visible = screen == .recruit; classPane.box.visible = screen == .recruit
        nameField.visible = screen == .recruit
        savesPane.box.visible = screen == .saves
        if screen == .saves { let w = min(780, size.x - 40); savesPane.place((size.x - w) / 2, 96, w, size.y - 96 - 62) }
        placeSaveField()
        if screen == .town { journalPane.place(size.x - townRight + 8, 48, townRight - 16, size.y - 56) }
        else if screen == .recruit { placeRecruit() }
        else if hall {
            rosterPane.place(8, 64, 194, size.y - 64 - hallFoot)
            detailPane.place(210, 0, size.x - 210 - 270, size.y)
            stashPane.place(size.x - 270, 40, 270, size.y - 48)
        } else if screen == .adventure {
            zonesPane.place(0, 0, size.x - 408, size.y)
            if showChosen, let top = zoneTops[scenarioID] { zonesPane.scroll = max(0, min(top - 120, zonesPane.tall - zonesPane.h)); showChosen = false }
        }
        placeMacro()
        ui.queueRedraw(); card.queueRedraw(); top.queueRedraw()
        for p in panes where p.box.visible { p.layer.queueRedraw() }
    }

    /// Developer aid, as in the battle: `--hall --press a --shot out.png 2`. Here `a` opens the
    /// adventure screen, `e` enters the chosen place, and `w` turns the wheel down a page.
    func tryKeys() {
        while pressed < press.count, clock >= 0.5 + Double(pressed) * 0.4 {
            let ch = press[pressed]
            pressed += 1
            switch ch {
            case "a": openAdventure()
            case "e": enter()
            case "h": screen = .hall
            case "w": for p in panes where p.box.visible && p !== rosterPane { p.scroll += 300 }
            case "g": assigning = incoming != nil
            case "1": if let t = talk, !t.options.isEmpty { say(to: t.npc, t.options[0]) } else { assignKey(.key1) }
            case "2": if let t = talk, t.options.count > 1 { say(to: t.npc, t.options[1]) }
            case "p": openMenu(nil, 300, 200, 300) { [unowned self] in self.buffRows(self.shown?.cls.info.abilities.first { Abilities.all[$0.0]?.isBuff ?? false }?.0 ?? "") }
            case "k":
                if (shown?.macros ?? []).isEmpty { edit { $0.macros = [Macro(name: "Open", key: "g", text: "/assist\n/attack on")] } }
                if let id = shown?.macros?.first?.id { openMacro(id) }
            case "v": screen = .saves
            case "y": if let id = guild.keepWaypoint() { _ = id }
            case "N": beginRename(guild.newSlot())
            case "L": sittingOutings = 3; closeLedger()
            case "S": if let s = dueSong { open(song: s) }
            case "f": openTown()
            case "t": if let n = Story.inTown(quests, level: partyLevel).first { say(to: n.id) }
            case "x": storyKey(.escape)
            case "j": journal = true
            case "G": journalBody().first { $0.text.hasPrefix("Go to") }?.act?()
            case "r": openRecruit()
            case "c": pickClass(1)
            case "R": recruit()
            case "s": assignKey(.s)
            case "W": wakeTown()
            case "D": gearDoll = true; dollSlot = "weapon"      // the gear panel as the doll, the weapon slot open
            case "n": if let i = guild.index(of: selected), i + 1 < guild.save.roster.count { selected = guild.save.roster[i + 1].id }
            default: break
            }
        }
        if let s = shot, clock >= s.seconds, battle == nil {
            let err = getViewport()?.getTexture()?.getImage()?.savePng(path: s.path)
            GD.print("frames a second: \(Engine.getFramesPerSecond())")
            GD.print("shot \(s.path): \(String(describing: err))")
            getTree()?.quit()
        }
    }

    override func _unhandledInput(event: InputEvent) {
        guard battle == nil, guild != nil else { return }
        if let k = event as? InputEventKey {
            guard k.pressed, !k.echo else { return }
            let code = k.physicalKeycode == .none ? k.keycode : k.physicalKeycode
            if code == .m { muted.toggle(); if !muted && !music.playing { startMusic() }; return }
            if popup != nil { if code == .escape { popup = nil }; return }
            if macroEdit != nil { if code == .escape { closeMacro() }; return }
            if storyOpen { storyKey(code); return }
            if assigning && screen == .hall { assignKey(code); return }
            switch (screen, code) {
            case (.hall, .enter), (.hall, .kpEnter): openAdventure()
            case (.hall, .f): openTown()
            case (.hall, .r): openRecruit()
            case (.hall, .j): journal = true; storyScroll = 0
            case (.town, .escape): screen = .hall
            case (.night, .enter), (.night, .kpEnter): guild.persist(); getTree()?.quit()
            case (.saves, .escape): if renaming != nil { renaming = nil } else { screen = .hall }
            case (.recruit, .escape): closeRecruit()
            case (.recruit, .left), (.recruit, .up): pickClass(-1)
            case (.recruit, .right), (.recruit, .down): pickClass(1)
            case (.recruit, .enter), (.recruit, .kpEnter): recruit()
            case (.hall, .down), (.hall, .up):
                let r = guild.save.roster
                if let i = guild.index(of: selected) { selected = r[max(0, min(r.count - 1, i + (code == .down ? 1 : -1)))].id; detailPane.scroll = 0 }
            case (.adventure, .enter), (.adventure, .kpEnter): enter()
            case (.adventure, .escape): screen = .hall
            default:
                // In town a number speaks to that person, counting down the list.
                if screen == .town, let i = [Key.key1, .key2, .key3, .key4, .key5, .key6, .key7, .key8, .key9].firstIndex(of: code) {
                    let here = Story.inTown(quests, level: partyLevel)
                    if i < here.count { say(to: here[i].id) }
                }
            }
            return
        }
        if let m = event as? InputEventMouseButton, m.pressed {
            let p = Vec2(Double(m.position.x), Double(m.position.y))
            switch m.buttonIndex {
            case .wheelUp, .wheelDown:
                popup = nil
                if storyOpen { storyScroll += m.buttonIndex == .wheelUp ? -40 : 40; return }
                if let pane = panes.first(where: { $0.holds(p) }) { pane.scroll = max(0, min(pane.scroll + (m.buttonIndex == .wheelUp ? -50 : 50), pane.tall - pane.h)) }
            case .left:
                nameField.releaseFocus()
                if screen == .saves && renaming != nil && !(p.x >= Double(saveField.getPosition().x) && p.y >= Double(saveField.getPosition().y) && p.x < Double(saveField.getPosition().x + saveField.getSize().x) && p.y < Double(saveField.getPosition().y + saveField.getSize().y)) { commitRename() }
                if let h = hits.last(where: { p.x >= $0.x && p.y >= $0.y && p.x < $0.x + $0.w && p.y < $0.y + $0.h }) { h.act() }
            default: break
            }
            return
        }
        if let g = event as? InputEventPanGesture, storyOpen { storyScroll += Double(g.delta.y) * 14; return }
        if let g = event as? InputEventPanGesture, let pane = panes.first(where: { $0.holds(mouse) }) {
            pane.scroll = max(0, min(pane.scroll + Double(g.delta.y) * 14, pane.tall - pane.h))
        }
    }

    // MARK: Drawing, shared

    func canvas(_ p: Pane?) -> CanvasItem { p?.layer ?? drawOn ?? ui }

    /// Whether the mouse is over this rectangle, given in the pane's own measure (or the screen's).
    func over(_ p: Pane?, _ x: Double, _ y: Double, _ w: Double, _ h: Double) -> Bool {
        guard let p = p else { return mouse.x >= x && mouse.x < x + w && mouse.y >= y && mouse.y < y + h }
        // Nothing in a pane lights up under the mouse while a card or a menu is over it.
        if storyOpen || popup != nil || macroEdit != nil || (assigning && screen == .hall) { return false }
        return p.holds(mouse) && mouse.x >= p.x + x && mouse.x < p.x + x + w && mouse.y >= p.y + y && mouse.y < p.y + y + h
    }

    /// Something to click. Inside a pane, only the part of it that shows takes the click.
    func hit(_ p: Pane?, _ x: Double, _ y: Double, _ w: Double, _ h: Double, _ act: @escaping () -> Void) {
        guard let p = p else { hits.append((x, y, w, h, act)); return }
        let top = max(p.y, p.y + y), bottom = min(p.y + p.h, p.y + y + h)
        if bottom > top { hits.append((p.x + x, top, w, bottom - top, act)) }
    }

    /// Words wrapped to a width, with their top at y. Returns how tall they came out.
    @discardableResult
    func para(_ p: Pane?, _ s: String, _ x: Double, _ y: Double, _ w: Double, _ size: Int, _ c: Color, draw: Bool = true, align: HorizontalAlignment = .left) -> Double {
        guard let f = uiFont, !s.isEmpty else { return 0 }
        // Measuring is the dear part, and the same words are measured every frame: remembered by size and width.
        let key = "\(size)|\(Int(w))|\(s)"
        let h: Double
        if let known = tallness[key] { h = known } else {
            h = Double(f.getMultilineStringSize(text: s, alignment: align, width: w, fontSize: Int32(size)).y)
            if tallness.count > 6000 { tallness = [:] }
            tallness[key] = h
        }
        if draw { canvas(p).drawMultilineString(font: f, pos: V(x, y + Double(size)), text: s, alignment: align, width: w, fontSize: Int32(size), modulate: c) }
        return h
    }

    func button(_ p: Pane?, _ words: String, _ x: Double, _ y: Double, _ w: Double, _ h: Double = 34, primary: Bool = false, on: Bool = true, size: Int = 13, _ act: @escaping () -> Void) {
        let l = canvas(p)
        let hot = on && over(p, x, y, w, h)
        l.box(x, y, w, h, primary ? Color(r: 0.62, g: 0.45, b: 0.12, a: on ? (hot ? 1 : 0.88) : 0.3) : grey(1, on ? (hot ? 0.22 : 0.11) : 0.05))
        l.edge(x, y, w, h, primary ? rgb(0xFFD24A, on ? 1 : 0.35) : grey(1, on ? 0.35 : 0.15))
        l.text(words, x + w / 2, y + h / 2 + Double(size) * 0.36, size, grey(1, on ? 1 : 0.4), .center, width: w - 8)
        if on { hit(p, x, y, w, h, act) }
    }

    /// A framed block with a heading. Its contents are laid out twice: once to learn how tall they
    /// are, once to draw them. `body` is handed the left edge, the top and the width, and returns the height.
    func panel(_ p: Pane?, _ title: String, _ x: Double, _ y: Double, _ w: Double, _ body: (Bool, Double, Double, Double) -> Double) -> Double {
        let l = canvas(p)
        let h = body(false, x + 10, y + 28, w - 20) + 38
        // Not worth drawing when it is wholly out of sight.
        if let p = p, y > p.h || y + h < 0 { return h }
        l.box(x, y, w, h, Color(r: 0.09, g: 0.08, b: 0.065, a: 0.9)); l.edge(x, y, w, h, bronze.faded(0.5))
        l.text(title.uppercased(), x + 10, y + 19, 10, bronze)
        _ = body(true, x + 10, y + 28, w - 20)
        return h
    }

    func scrollMark(_ p: Pane) {
        guard p.tall > p.h, p.h > 0 else { return }
        let th = max(24, p.h * p.h / p.tall)
        p.layer.box(p.w - 5, (p.h - th) * p.scroll / (p.tall - p.h), 3, th, grey(1, 0.3))
    }

    func rarity(_ r: Int) -> Color { r >= 2 ? orange : r == 1 ? Color(r: 0.45, g: 0.7, b: 1, a: 1) : grey(1, 0.95) }

    func paint() {
        ui.box(0, 0, size.x, size.y, Color(r: 0.12, g: 0.11, b: 0.1, a: 1))
        switch screen {
        case .hall: paintHall()
        case .adventure: paintAdventure()
        case .town: paintTown()
        case .recruit: paintRecruit()
        case .saves: paintSavesScreen()
        case .night: paintNight()
        }
    }
}
