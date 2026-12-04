import GameCore
import SpriteKit
import SwiftUI

/// A song being sung: the scene, and where in the song it has got to.
final class SongShow: ObservableObject {
    let scene: SongScene
    @Published var pos = 0
    /// The line being sung, and the furthest one reached in this stanza.
    @Published var line: Int? = 0
    @Published var reached = 0
    @Published var done = false
    @Published var holding = false { didSet { scene.holding = holding } }

    init(song: Song, stanzas: [Int], roster: [ClassKind]) {
        scene = SongScene(song: song, stanzas: stanzas, roster: roster)
        scene.onChange = { [weak self] p, l, d in
            DispatchQueue.main.async {
                guard let self = self else { return }
                if p != self.pos { self.reached = 0 }
                self.pos = p; self.line = l; self.done = d
                if let l = l { self.reached = max(self.reached, l) }
            }
        }
    }
    func go(to p: Int) { reached = 0; holding = false; scene.jump(to: p) }
}

/// What is watched while Lark sings (to-do 76): the hall and the picture of the tale, and under
/// them the stanza she has got to, the line she is on picked out. Until there are recordings
/// (to-do 68) it runs in silence at the pace the tune is described with.
struct SongStage: View {
    let song: Song
    @StateObject private var show: SongShow
    private let gold = Color(red: 0.85, green: 0.7, blue: 0.4)

    init(song: Song, stanzas: [Int], roster: [ClassKind]) {
        self.song = song
        _show = StateObject(wrappedValue: SongShow(song: song, stanzas: stanzas, roster: roster))
    }

    var body: some View {
        let stanzas = show.scene.stanzas, at = stanzas[show.pos], lines = song.sung(at), inside = song.theTune.shape.id == "lamp"
        let before = song.said(before: at), after = song.said(after: at)
        // She talks before the first line is reached, and again once the refrain is over.
        let talking = !show.done && show.line == nil && show.reached == 0
        let over = show.done || (show.line == nil && show.reached == lines.count - 1)
        VStack(alignment: .leading, spacing: 10) {
            SpriteView(scene: show.scene)
                .frame(width: SongScene.stage.width, height: SongScene.stage.height)
                .cornerRadius(6)
            VStack(alignment: .leading, spacing: 4) {
                if !before.isEmpty {
                    Text("\u{201C}" + before + "\u{201D}").font(.system(size: 13)).foregroundColor(.secondary)
                        .opacity(talking ? 1 : 0.55).padding(.bottom, 4).fixedSize(horizontal: false, vertical: true)
                }
                ForEach(Array(lines.enumerated()), id: \.offset) { i, text in
                    let refrain = i == lines.count - 1
                    let now = !show.done && show.line == i, sung = show.done || i <= show.reached
                    Text(text)
                        .font(.system(size: 15, design: .serif)).italic(refrain)
                        .foregroundColor(refrain && sung ? gold : .primary)
                        .opacity(now ? 1 : sung ? 0.7 : 0.3)
                        .padding(.leading, refrain && !inside ? 18 : 0)
                    if refrain, song.joined {
                        // The guild's part: with her, or, when she has changed the words, the old ones over hers.
                        Text(song.over(at).map { "The guild, over her:  " + $0 } ?? "All together")
                            .font(.system(size: song.over(at) == nil ? 11 : 15, design: .serif)).italic()
                            .foregroundColor(sung ? gold : .secondary).opacity(now ? 1 : sung ? 0.7 : 0.3).padding(.leading, 18)
                    }
                }
                if !after.isEmpty {
                    Text("\u{201C}" + after + "\u{201D}").font(.system(size: 13)).foregroundColor(.secondary)
                        .opacity(over ? 1 : 0).padding(.top, 4)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .animation(.easeInOut(duration: 0.25), value: show.line)
            HStack(spacing: 16) {
                if !show.done {
                    Button { show.holding.toggle() } label: { Label(show.holding ? "Go on" : "Wait", systemImage: show.holding ? "play.fill" : "pause.fill") }
                }
                if show.pos < stanzas.count - 1 {
                    Button { show.go(to: show.pos + 1) } label: { Label("Next verse", systemImage: "forward.end.fill") }
                }
                if show.done || show.pos > 0 {
                    Button { show.go(to: 0) } label: { Label("From the top", systemImage: "arrow.counterclockwise") }
                }
                Spacer()
                if stanzas.count > 1 { Text("Verse \(show.pos + 1) of \(stanzas.count)").foregroundColor(.secondary) }
            }
            .buttonStyle(.plain).font(.caption).foregroundColor(gold)
        }
    }
}

extension SongStage {
    /// Developer aid: `Counted --songcard <song id> out.png` writes the card a song is watched on,
    /// a few seconds in, and exits. Nothing is marked as sung.
    static func writeShot(_ id: String, to path: String) {
        guard let s = Songbook.song[id] else { print("No song \(id)"); return }
        let model = AppModel()
        model.songNew = (s.id, Array(s.verses.indices))
        let size = CGSize(width: 1180, height: 760)
        let card = StoryCard(tall: 700) { NoteView(note: Songbook.sheet(s, verses: Array(s.verses.indices))) }
        let host = NSHostingView(rootView: ZStack { Color(white: 0.12); card }
            .frame(width: size.width, height: size.height).environmentObject(model).preferredColorScheme(.dark))
        host.frame = CGRect(origin: .zero, size: size)
        let win = NSWindow(contentRect: host.frame, styleMask: [.borderless], backing: .buffered, defer: false)
        win.contentView = host
        win.orderFrontRegardless()
        host.layoutSubtreeIfNeeded()
        RunLoop.main.run(until: Date().addingTimeInterval(4))
        // The scene is drawn by the graphics card, which a view's own picture of itself leaves out: take the window's.
        if let cg = CGWindowListCreateImage(.null, .optionIncludingWindow, CGWindowID(win.windowNumber), [.boundsIgnoreFraming]) {
            try? NSBitmapImageRep(cgImage: cg).representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path))
        } else { print("Could not render") }
    }
}
