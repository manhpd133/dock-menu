import AppKit
import SwiftUI

/// Kéo tiện ích từ bảng chọn vào dock, đổi chỗ trên dock, kéo ra ngoài để bỏ.
@Observable final class Arranger {
    static let shared = Arranger()
    var editing = false { didSet { if editing != oldValue { AppDelegate.shared.syncDocks() } } }   // bảng chọn đang mở
    var kind: WidgetKind?
    var over = false
    private(set) var fromDock = false
    @ObservationIgnored private var before: [WidgetKind] = []
    @ObservationIgnored private var ghost: NSPanel?
    @ObservationIgnored private var keys: Any?
    private static let box = NSSize(width: 340, height: 150)

    func begin(_ k: WidgetKind, _ p: NSPoint, fromDock d: Bool) {
        guard kind == nil else { return }
        Popup.shared.close()
        kind = k; before = Store.shared.ws.widgets; fromDock = d || before.contains(k); over = d
        let g = NSPanel(contentRect: NSRect(origin: .zero, size: Self.box), styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        g.isOpaque = false; g.backgroundColor = .clear; g.hasShadow = false; g.level = .popUpMenu; g.ignoresMouseEvents = true; g.isReleasedWhenClosed = false
        g.collectionBehavior = [.canJoinAllSpaces, .ignoresCycle]; g.hidesOnDeactivate = false; g.animationBehavior = .none; g.title = "Kéo tiện ích"
        g.contentView = NSHostingView(rootView: GhostTile(kind: k)); ghost = g
        keys = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] e in if e.keyCode == 53 { self?.cancel(); return nil }; return e }
        AppDelegate.shared.syncDocks(); move(p); g.orderFrontRegardless()
    }
    func move(_ p: NSPoint) {
        guard let k = kind else { return }
        ghost?.setFrameOrigin(NSPoint(x: p.x - Self.box.width / 2, y: p.y - Self.box.height / 2))
        let c = AppDelegate.shared.dock(at: p), st = Store.shared
        let o = c != nil
        if o != over { over = o }
        var l = st.ws.widgets
        l.removeAll { $0 == k }
        if let c { l.insert(k, at: min(l.count, c.widgetIndex(p.x - c.panel.frame.minX, without: k))) }
        if l != st.ws.widgets { st.ws.widgets = l }
    }
    func end(_ p: NSPoint) { guard kind != nil else { return }; move(p); finish() }
    func cancel() { guard kind != nil else { return }; Store.shared.ws.widgets = before; finish() }
    private func finish() {
        kind = nil; over = false; ghost?.orderOut(nil); ghost?.close(); ghost = nil
        if let keys { NSEvent.removeMonitor(keys) }; keys = nil
        AppDelegate.shared.syncDocks()
    }
}

struct GhostTile: Seen {
    var kind: WidgetKind
    var seen: some View {
        let a = Arranger.shared, th = Store.shared.theme, k = AppDelegate.shared.tileScale, n = Store.shared.ws.span(kind)
        VStack(spacing: 8) {
            Label1(text: a.over ? kind.title : a.fromDock ? "Thả để bỏ khỏi Dock" : "Kéo xuống Dock để thêm").fixedSize()
            WidgetTile(kind: kind, theme: th, k: k, span: n).frame(width: WidgetKind.width(n) * k, height: 53 * k)
                .background(th.id == .ben ? River.colors(River.hour).bottom : th.panel ?? Color(white: th.scheme == .dark ? 0.16 : 0.93), in: RoundedRectangle(cornerRadius: th.tileRadius * k, style: .continuous))
                .shadow(color: .black.opacity(0.35), radius: 12, y: 7).scaleEffect(1.06).opacity(!a.over && a.fromDock ? 0.6 : 1)
        }.padding(.bottom, 27).frame(maxWidth: .infinity, maxHeight: .infinity)
            .environment(\.colorScheme, th.scheme ?? (NSApp.effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? .dark : .light))
    }
}

/// Phủ lên thẻ trong bảng chọn để bắt thao tác kéo, kể cả khi chuột đã ra khỏi cửa sổ.
struct DragSource: NSViewRepresentable {
    var kind: WidgetKind
    func makeNSView(context: Context) -> Handle { let v = Handle(); v.kind = kind; return v }
    func updateNSView(_ v: Handle, context: Context) { v.kind = kind }
    final class Handle: NSView {
        var kind = WidgetKind.music
        private var start: NSPoint?
        override var mouseDownCanMoveWindow: Bool { false }
        override func acceptsFirstMouse(for e: NSEvent?) -> Bool { true }
        override func resetCursorRects() { addCursorRect(bounds, cursor: .openHand) }
        private func at(_ e: NSEvent) -> NSPoint { window?.convertPoint(toScreen: e.locationInWindow) ?? NSEvent.mouseLocation }
        override func mouseDown(with e: NSEvent) { start = at(e) }
        override func mouseDragged(with e: NSEvent) {
            let p = at(e)
            if let s = start { guard hypot(p.x - s.x, p.y - s.y) > 4 else { return }; start = nil; Arranger.shared.begin(kind, p, fromDock: false) }
            Arranger.shared.move(p)
        }
        override func mouseUp(with e: NSEvent) { start = nil; Arranger.shared.end(at(e)) }
    }
}

// MARK: - Bảng chọn

/// Một đoạn dock theo theme, làm nền xem trước.
struct DockStrip: Seen {
    var id: ThemeID; var W: Double; var H: Double; var k: Double
    private static let water = Water()
    var seen: some View {
        switch id {
        case .ben: ZStack(alignment: .bottomLeading) { Shore(w: W, k: k, hour: River.hour).frame(width: W, height: 50).offset(y: 2 - H); RiverSurface(water: Self.water, frame: 0, hour: River.hour, radius: 20, k: k).frame(width: W, height: H + 10) }
        case .kinh, .kinhtrong: RoundedRectangle(cornerRadius: 22, style: .continuous).fill(.white.opacity(id == .kinh ? 0.45 : 0.14)).overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(.white.opacity(0.7))).frame(width: W, height: H)
        case .suong: RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Color(hex: 0xF1F6F8, 0.9)).frame(width: W, height: H)
        default: Scene(theme: Theme.all[id]!, w: W, h: H, k: k, t: id == .tau ? 56 : 62, cursor: 0.4, pull: 0.6, playing: true, cars: 2, groups: [10...(W - 10)])
        }
    }
}

struct SizePicker: Seen {
    var kind: WidgetKind
    var seen: some View {
        let n = Store.shared.ws.span(kind)
        HStack(spacing: 5) { ForEach(Array(kind.sizes), id: \.self) { i in
            Button { Store.shared.ws.setSpan(kind, i) } label: {
                VStack(spacing: 4) {
                    HStack(spacing: 2) { ForEach(0..<i, id: \.self) { _ in RoundedRectangle(cornerRadius: 2).fill(n == i ? Color.accentColor : .secondary.opacity(0.55)).frame(width: 9, height: 9) } }
                    Text("\(i)×1").font(.system(size: 11, weight: n == i ? .semibold : .regular)).monospacedDigit().foregroundStyle(n == i ? .primary : .secondary)
                }.padding(.horizontal, 7).frame(minWidth: 38, minHeight: 36)
                    .background(n == i ? Color.accentColor.opacity(0.14) : .primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 8, style: .continuous)).contentShape(Rectangle())
            }.buttonStyle(.plain).accessibilityLabel("\(kind.title) cỡ \(i)×1, \(kind.note(i))").accessibilityAddTraits(n == i ? .isSelected : []).help(kind.note(i))
        } }
    }
}

struct WidgetCard: Seen {
    var kind: WidgetKind
    var seen: some View {
        let s = Store.shared, th = s.theme, n = s.ws.span(kind), on = s.ws.widgets.contains(kind), k = 0.98
        VStack(alignment: .leading, spacing: 10) {
            GeometryReader { g in
                ZStack(alignment: .bottom) {
                    LinearGradient(colors: [Color(hex: 0xC3D0D6), Color(hex: 0x8FA3AD)], startPoint: .top, endPoint: .bottom)
                    ZStack(alignment: .bottom) {
                        DockStrip(id: th.id, W: g.size.width - 16, H: 66, k: k).frame(width: g.size.width - 16, alignment: .leading)
                        WidgetTile(kind: kind, theme: th, k: k, span: n).frame(width: WidgetKind.width(n) * k, height: 53 * k).padding(.bottom, 6.5)
                            .environment(\.colorScheme, th.scheme ?? .light).animation(.snappy(duration: 0.25), value: n)
                    }.padding(.bottom, 10)
                }.frame(width: g.size.width, height: g.size.height, alignment: .bottom).overlay(DragSource(kind: kind))
            }.frame(height: 128).clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(alignment: .topTrailing) { if on { Label("Đang dùng", systemImage: "checkmark.circle.fill").font(.system(size: 11, weight: .medium)).foregroundStyle(.white).padding(.horizontal, 8).padding(.vertical, 4).background(Color(hex: 0x17181B, 0.88), in: Capsule()).padding(8).allowsHitTesting(false) } }
                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(.primary.opacity(0.1)).allowsHitTesting(false))
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 1) { Label(kind.title, systemImage: kind.symbol).font(.system(size: 13, weight: .semibold)); Text(kind.note(n)).font(.system(size: 11.5)).foregroundStyle(.secondary) }.lineLimit(1)
                Spacer(minLength: 4)
                Button(on ? "Bỏ" : "Thêm") { if on { s.ws.widgets.removeAll { $0 == kind } } else { s.ws.widgets.append(kind) } }.controlSize(.small).accessibilityLabel("\(on ? "Bỏ" : "Thêm") \(kind.title)")
            }
            SizePicker(kind: kind)
        }
    }
}

struct WidgetTab: Seen {
    @Bindable var s = Store.shared
    var seen: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack(alignment: .top, spacing: 16) {
                    Text("Kéo một thẻ xuống dock để thêm. Trên dock, kéo sang hai bên để đổi chỗ, kéo ra ngoài để bỏ, bấm vào thẻ để đổi cỡ.").font(.system(size: 13)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true).frame(maxWidth: .infinity, alignment: .leading)
                    if s.config.workspaces.count > 1 { SwiftUI.Picker("Không gian", selection: $s.config.current) { ForEach(s.config.workspaces) { Label($0.name, systemImage: $0.symbol).tag($0.id) } }.labelsHidden().fixedSize() }
                }
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 254), spacing: 18, alignment: .top)], alignment: .leading, spacing: 24) { ForEach(WidgetKind.allCases) { WidgetCard(kind: $0) } }
            }.padding(20)
        }
        .onAppear { Arranger.shared.editing = true }.onDisappear { Arranger.shared.editing = false }
    }
}

/// Tờ xem thử mọi tiện ích ở mọi cỡ: --tile-sheet out.png theme
@MainActor enum TileSheet {
    static func write(_ path: String, _ id: ThemeID) {
        Store.shared.config.theme = id; let w = Weather.shared, st = SystemStats.shared, t = Theme.all[id]!
        w.temp = 19.4; w.code = 3; w.hours = (0..<6).map { .init(id: $0, label: "\(14 + $0)h", temp: 20 - Double($0), code: [3, 2, 0, 61, 3, 0][$0], night: $0 > 3) }; w.days = [.init(id: 0, label: "", lo: 14, hi: 22, code: 3, rain: 0)]
        st.cpu = 0.33; st.memUsed = st.memTotal * 0.88; st.diskFree = 40; st.diskTotal = 100; st.history = (0..<40).map { 0.3 + 0.2 * sin(Double($0) * 0.5) + 0.1 * Ben.hash($0) }
        Music.shared.title = "Chuyện đôi ta"; Music.shared.artist = "Emcee L, Muộii"; Music.shared.playing = true; Clipboard.shared.clips = [.init(text: "Gửi báo giá cho khách trước 5 giờ chiều thứ sáu nhé")]
        Quota.shared.sample()
        let v = VStack(alignment: .leading, spacing: 8) { ForEach(WidgetKind.allCases) { k in HStack(spacing: 6) { ForEach(Array(k.sizes), id: \.self) { n in WidgetTile(kind: k, theme: t, k: 1, span: n).frame(width: WidgetKind.width(n), height: 53) } } } }
            .padding(16).background(id == .ben ? River.colors(River.hour).bottom : t.panel ?? (t.scheme == .light ? Color(white: 0.9) : Color(hex: 0x55626A))).environment(\.colorScheme, t.scheme ?? .light)
        let r = Snap(v, 2); if let c = r.cgImage { try? NSBitmapImageRep(cgImage: c).representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path)) }
    }
}
