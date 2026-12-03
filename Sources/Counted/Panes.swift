import SwiftUI

/// Where a pane of the battle screen sits: which of the nine anchor points of the window it hangs
/// from (corners, edges, centre), how far from it, and how big it is drawn. Hanging a pane from the
/// nearest anchor is what keeps it where it was put when the window, or the pane itself, changes size.
struct PaneSpot: Equatable {
    var h = 0, v = 0            // 0 leading or top, 1 centre, 2 trailing or bottom
    var x = 0.0, y = 0.0
    var scale = 1.0

    init(_ h: Int, _ v: Int) { self.h = h; self.v = v }

    init?(raw: String) {
        let p = raw.split(separator: ",").compactMap { Double($0) }
        guard p.count == 5, (0...2).contains(Int(p[0])), (0...2).contains(Int(p[1])) else { return nil }
        h = Int(p[0]); v = Int(p[1]); x = p[2]; y = p[3]; scale = min(2, max(0.6, p[4]))
    }

    var raw: String { "\(h),\(v),\(x),\(y),\(scale)" }
    var alignment: Alignment {
        Alignment(horizontal: [.leading, .center, .trailing][h], vertical: [.top, .center, .bottom][v])
    }
    var unit: UnitPoint { UnitPoint(x: Double(h) / 2, y: Double(v) / 2) }
}

/// What a pane hands its content so the content can offer its own handle (a title bar to drag).
struct PaneGrip {
    let move: AnyGesture<Void>
    let moved: Bool
    let reset: () -> Void
}

private struct PaneSize: PreferenceKey {
    static var defaultValue = CGSize.zero
    static func reduce(value: inout CGSize, nextValue: () -> CGSize) { let n = nextValue(); if n != .zero { value = n } }
}

/// A pane that can be moved and resized, and remembers both. While `arranging`, the whole pane is
/// a handle: drag it to move it, drag the corner mark to resize it.
struct Pane<Content: View>: View {
    let name: String
    let home: PaneSpot
    let arranging: Bool
    let bounds: CGSize
    let content: (PaneGrip) -> Content
    @AppStorage var raw: String
    @GestureState private var drag = CGSize.zero
    @GestureState private var grow = 0.0
    @State private var size = CGSize.zero

    init(_ id: String, name: String, home: PaneSpot, arranging: Bool, bounds: CGSize, @ViewBuilder content: @escaping (PaneGrip) -> Content) {
        self.name = name; self.home = home; self.arranging = arranging; self.bounds = bounds; self.content = content
        _raw = AppStorage(wrappedValue: "", "pane." + id)
    }

    var spot: PaneSpot { PaneSpot(raw: raw) ?? home }

    /// The pane's top-left corner in the window, for a spot.
    func origin(_ s: PaneSpot, scale: Double) -> CGPoint {
        let w = size.width * scale, h = size.height * scale
        return CGPoint(x: [0, bounds.width / 2, bounds.width][s.h] - [0, w / 2, w][s.h] + s.x,
                       y: [0, bounds.height / 2, bounds.height][s.v] - [0, h / 2, h][s.v] + s.y)
    }

    /// Never off the edge of the window, so a pane cannot be lost.
    func clamped(_ p: CGPoint, scale: Double) -> CGPoint {
        let w = size.width * scale, h = size.height * scale
        return CGPoint(x: min(max(0, bounds.width - w), max(0, p.x)), y: min(max(0, bounds.height - h), max(0, p.y)))
    }

    /// The spot for a pane whose corner is at `p`: it hangs from whichever anchor its middle is nearest.
    func spot(at p: CGPoint, scale: Double) -> PaneSpot {
        let w = size.width * scale, h = size.height * scale
        let cx = p.x + w / 2, cy = p.y + h / 2
        var s = PaneSpot(cx < bounds.width / 3 ? 0 : cx > bounds.width * 2 / 3 ? 2 : 1,
                         cy < bounds.height / 3 ? 0 : cy > bounds.height * 2 / 3 ? 2 : 1)
        s.scale = scale
        let o = origin(s, scale: scale)
        s.x = (p.x - o.x).rounded(); s.y = (p.y - o.y).rounded()
        return s
    }

    /// Which way is "bigger" for the resize mark: away from the anchor the pane hangs from.
    var outward: CGSize { CGSize(width: spot.h == 2 ? -1 : 1, height: spot.v == 2 ? -1 : 1) }

    func scaled(by t: CGSize) -> Double {
        let d = (t.width * outward.width + t.height * outward.height) / max(60, size.width + size.height)
        return min(2, max(0.6, spot.scale + d))
    }

    var body: some View {
        let s = spot
        let scale = min(2, max(0.6, s.scale + grow))
        let measured = size != .zero && bounds.width > 0
        // Where it is drawn: where it was left, plus the drag in hand, kept inside the window.
        let at = origin(s, scale: scale)
        let want = CGPoint(x: at.x + drag.width, y: at.y + drag.height)
        let shown = measured ? clamped(want, scale: scale) : want
        let move = DragGesture(minimumDistance: 3, coordinateSpace: .global)
            .updating($drag) { v, st, _ in st = v.translation }
            .onEnded { v in
                guard measured else { return }
                let o = origin(spot, scale: spot.scale)
                raw = spot(at: clamped(CGPoint(x: o.x + v.translation.width, y: o.y + v.translation.height), scale: spot.scale), scale: spot.scale).raw
            }
        let resize = DragGesture(minimumDistance: 1, coordinateSpace: .global)
            .updating($grow) { v, st, _ in st = scaled(by: v.translation) - spot.scale }
            .onEnded { v in var n = spot; n.scale = scaled(by: v.translation); raw = n.raw }
        let grip = PaneGrip(move: AnyGesture(move.map { _ in () }), moved: !raw.isEmpty, reset: { raw = "" })

        content(grip)
            .background(GeometryReader { g in Color.clear.preference(key: PaneSize.self, value: g.size) })
            .onPreferenceChange(PaneSize.self) { size = $0 }
            .overlay {
                if arranging {
                    ZStack {
                        RoundedRectangle(cornerRadius: 6).fill(Color.yellow.opacity(0.16))
                        RoundedRectangle(cornerRadius: 6).stroke(Color.yellow, lineWidth: 1.5)
                        VStack(spacing: 2) {
                            Text(name).font(.caption).bold()
                            Text("drag to move").font(.caption2)
                            if !raw.isEmpty { Button("Put back") { raw = "" }.font(.caption2) }
                        }
                        .padding(4).background(Color.black.opacity(0.75)).cornerRadius(5)
                    }
                    .contentShape(Rectangle())
                    .gesture(move)
                    .overlay(alignment: Alignment(horizontal: s.h == 2 ? .leading : .trailing, vertical: s.v == 2 ? .top : .bottom)) {
                        Image(systemName: "arrow.up.left.and.arrow.down.right")
                            .font(.system(size: 11, weight: .bold)).foregroundColor(.black)
                            .frame(width: 20, height: 20).background(Color.yellow).cornerRadius(4)
                            .contentShape(Rectangle())
                            .gesture(resize)
                            .help("Drag to resize")
                    }
                }
            }
            .scaleEffect(scale, anchor: s.unit)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: s.alignment)
            .offset(x: s.x + (shown.x - at.x), y: s.y + (shown.y - at.y))
    }
}
