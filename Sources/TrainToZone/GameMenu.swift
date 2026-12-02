import AppKit
import SwiftUI

// The game's own menus. A menu is described where its button is, and drawn by the window's root
// view on top of everything else, so it is never clipped or covered, it stays open while the
// fight redraws underneath, and a click anywhere else closes it.

struct OpenMenu {
    let bounds: Anchor<CGRect>
    let content: AnyView
    let close: () -> Void
}

struct MenuKey: PreferenceKey {
    static var defaultValue: [OpenMenu] = []
    static func reduce(value: inout [OpenMenu], nextValue: () -> [OpenMenu]) { value += nextValue() }
}

extension View {
    /// Attach a menu to this view. It opens below the view, or above when there is no room below.
    func gameMenu<C: View>(isOpen: Binding<Bool>, @ViewBuilder content: @escaping (_ close: @escaping () -> Void) -> C) -> some View {
        let close = { isOpen.wrappedValue = false }
        return anchorPreference(key: MenuKey.self, value: .bounds) {
            isOpen.wrappedValue ? [OpenMenu(bounds: $0, content: AnyView(content(close)), close: close)] : []
        }
    }

    /// Put on the window's root view: draws whichever menus are open.
    func gameMenus() -> some View {
        overlayPreferenceValue(MenuKey.self) { items in
            GeometryReader { geo in
                ZStack(alignment: .topLeading) {
                    if !items.isEmpty {
                        Color.black.opacity(0.001).contentShape(Rectangle()).onTapGesture { items.forEach { $0.close() } }
                    }
                    ForEach(items.indices, id: \.self) { i in
                        let r = geo[items[i].bounds]
                        items[i].content
                            .fixedSize()
                            .environment(\.colorScheme, .dark)
                            .alignmentGuide(.leading) { d in -max(8, min(r.minX, geo.size.width - d.width - 8)) }
                            .alignmentGuide(.top) { d in
                                let below = r.maxY + 4
                                return -(below + d.height <= geo.size.height - 8 ? below : max(8, r.minY - d.height - 4))
                            }
                    }
                }
                .frame(width: geo.size.width, height: geo.size.height, alignment: .topLeading)
            }
        }
    }

    func onRightClick(_ action: @escaping () -> Void) -> some View { overlay(RightClick(action: action)) }
}

/// Sees right-clicks over the view it covers and lets every other click through.
struct RightClick: NSViewRepresentable {
    let action: () -> Void
    func makeNSView(context: Context) -> Catcher { let v = Catcher(); v.action = action; return v }
    func updateNSView(_ v: Catcher, context: Context) { v.action = action }

    final class Catcher: NSView {
        var action: (() -> Void)?
        private var monitor: Any?
        override func hitTest(_ point: NSPoint) -> NSView? { nil }
        override func viewDidMoveToWindow() {
            if let m = monitor { NSEvent.removeMonitor(m); monitor = nil }
            guard window != nil else { return }
            monitor = NSEvent.addLocalMonitorForEvents(matching: .rightMouseDown) { [weak self] e in
                guard let self, e.window === self.window, self.bounds.contains(self.convert(e.locationInWindow, from: nil)) else { return e }
                self.action?()
                return nil
            }
        }
        deinit { if let m = monitor { NSEvent.removeMonitor(m) } }
    }
}

/// The frame of a menu. A long one scrolls.
struct MenuPanel<C: View>: View {
    var width: CGFloat = 260
    var rows = 0
    @ViewBuilder let content: C

    var body: some View {
        Group {
            if rows > 17 {
                ScrollView { list }.frame(height: 400)
            } else { list }
        }
        .frame(width: width)
        .foregroundColor(.white)
        .background(Color(white: 0.05).opacity(0.96))
        .overlay(RoundedRectangle(cornerRadius: 6).stroke(Color.yellow.opacity(0.7)))
        .cornerRadius(6)
    }

    var list: some View {
        VStack(alignment: .leading, spacing: 1) { content }.padding(.vertical, 6).padding(.horizontal, 4)
    }
}

/// One line of a menu: lights up under the pointer, with a tick when switched on.
struct MenuRow: View {
    let text: String
    var on = false
    let action: () -> Void
    @State private var hot = false

    var body: some View {
        HStack(spacing: 4) {
            Text(on ? "✓" : " ").font(.system(size: 10, weight: .bold)).foregroundColor(.green).frame(width: 10)
            Text(text).font(.system(size: 11)).lineLimit(1)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 6).frame(height: 22)
        .background(hot ? Color.yellow.opacity(0.25) : Color.clear)
        .cornerRadius(3)
        .contentShape(Rectangle())
        .onHover { hot = $0 }
        .onTapGesture(perform: action)
    }
}

struct MenuNote: View {
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View {
        Text(text).font(.system(size: 10)).foregroundColor(.secondary)
            .fixedSize(horizontal: false, vertical: true).padding(.horizontal, 6).padding(.vertical, 2)
    }
}

struct MenuLine: View {
    var body: some View { Rectangle().fill(Color.white.opacity(0.15)).frame(height: 1).padding(.vertical, 3).padding(.horizontal, 6) }
}

/// A button that shows its current choice and opens a menu.
struct GameMenuButton<C: View>: View {
    let title: String
    var color: Color = .yellow
    @ViewBuilder let content: (_ close: @escaping () -> Void) -> C
    @State private var open = false

    var body: some View {
        Button { open.toggle() } label: {
            HStack(spacing: 3) {
                Text(title).lineLimit(1)
                Text(open ? "▴" : "▾").font(.system(size: 8))
            }
            .font(.system(size: 11, weight: .semibold)).foregroundColor(color)
            .padding(.horizontal, 7).frame(height: 20)
            .background(Color.black.opacity(0.7))
            .overlay(RoundedRectangle(cornerRadius: 4).stroke(color.opacity(0.6)))
            .cornerRadius(4)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .gameMenu(isOpen: $open, content: content)
    }
}
