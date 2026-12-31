import AppKit
import SwiftUI

enum PopKind: Equatable { case widget(WidgetKind), folder(String), workspaces }

final class KeyPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override func cancelOperation(_ s: Any?) { Popup.shared.close() }
}

/// Bảng tự bật lên không giành bàn phím, nên cú bấm đầu tiên phải ăn ngay.
final class FirstClickView<V: View>: NSHostingView<V> { override func acceptsFirstMouse(for e: NSEvent?) -> Bool { true } }

final class Popup {
    static let shared = Popup()
    private(set) weak var owner: DockController?
    private var kind: PopKind?
    private var panel: KeyPanel?
    private var anchor = 0.0
    var isOpen: Bool { panel != nil }

    func toggle(_ k: PopKind, _ c: DockController, _ s: Slot) {
        if kind == k && owner === c { close(); return }
        show(k, c, s)
    }
    func show(_ k: PopKind, _ c: DockController, _ s: Slot, key: Bool = true) {
        close()
        kind = k; owner = c; anchor = c.panel.frame.minX + s.x + s.w / 2
        let p = KeyPanel(contentRect: NSRect(x: 0, y: 0, width: 300, height: 200), styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        p.isOpaque = false; p.backgroundColor = .clear; p.hasShadow = false; p.level = .popUpMenu; p.isReleasedWhenClosed = false
        p.collectionBehavior = [.canJoinAllSpaces, .ignoresCycle]; p.hidesOnDeactivate = false; p.animationBehavior = .none
        p.title = "Dock Studio"
        let h = FirstClickView(rootView: PopFrame(kind: k, theme: Store.shared.theme) { [weak self] size in self?.fit(size) })
        h.loose(); p.contentView = h; panel = p
        fit(h.fittingSize)
        if key { p.makeKeyAndOrderFront(nil) } else { p.orderFrontRegardless() }; c.sync()
    }
    private func fit(_ s: CGSize) {
        guard let p = panel, let o = owner, s.width > 10 else { return }
        let f = o.screen.frame
        let x = (anchor - s.width / 2).clamped(f.minX + 4, f.maxX - s.width - 4)
        p.setFrame(NSRect(x: x, y: o.panel.frame.minY + DockController.margin + o.state.height + 2, width: s.width, height: s.height), display: true)
    }
    func close() {
        guard let p = panel else { return }
        let o = owner; panel = nil; owner = nil; kind = nil
        p.orderOut(nil); p.close(); o?.sync(); o?.pointer(NSEvent.mouseLocation)
    }
    /// Bấm ra ngoài thì đóng; bấm vào dock để dock tự xử lý.
    func outsideClick(_ w: NSWindow?) { if let p = panel, w !== p, !(w is DockPanel) { close() } }
}

struct PopFrame: Seen {
    var kind: PopKind; var theme: Theme; var onSize: (CGSize) -> Void
    @State private var up = false
    var seen: some View {
        Group {
            switch kind {
            case .widget(.music): MusicPanel()
            case .widget(.calendar): CalendarPanel()
            case .widget(.clock): ClockPanel()
            case .widget(.weather): WeatherPanel()
            case .widget(.system): SystemPanel()
            case .widget(.focus): FocusPanel()
            case .widget(.clipboard): ClipPanel()
            case .widget(.voice): VoicePanel()
            case .widget(.capture): CapturePanel()
            case .widget(.pet): PetPanel()
            case .widget(.quota): QuotaPanel()
            case .folder(let p): FolderPanel(path: p)
            case .workspaces: WorkspacePanel()
            }
        }
        .padding(18)
        .tint(theme.tint)
        .background { if let b = backing { RoundedRectangle(cornerRadius: 24, style: .continuous).fill(b) } }
        .glass(24)
        .scaleEffect(up ? 1 : 0.94, anchor: .bottom).opacity(up ? 1 : 0)
        .padding(12)
        .fixedSize()
        .sized { onSize($0) }
        .environment(\.colorScheme, theme.scheme ?? (NSApp.effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? .dark : .light))
        .onAppear { withAnimation(.spring(duration: 0.24, bounce: 0.12)) { up = true } }
    }
    private var backing: Color? {
        theme.id == .ben ? River.colors(River.hour).bottom.opacity(0.8) : theme.panel
    }
}

struct Ghost: ButtonStyle {
    var pad = 6.0
    @State private var over = false
    func makeBody(configuration c: Configuration) -> some View {
        c.label.padding(pad).contentShape(Rectangle())
            .background(.primary.opacity(c.isPressed ? 0.18 : over ? 0.1 : 0), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
            .onHover { over = $0 }
    }
}

struct MusicPanel: Seen {
    @State private var showLyrics = false
    @State private var scrub: Double?
    var seen: some View {
        let m = Music.shared
        VStack(spacing: 14) {
            HStack(spacing: 14) {
                ArtView(size: 84, radius: 12)
                VStack(alignment: .leading, spacing: 3) {
                    Text(m.hasTrack ? m.title : "Chưa phát nhạc").font(.system(size: 16, weight: .semibold)).lineLimit(2)
                    Text(m.hasTrack ? m.artist : "Mở Spotify, YouTube, SoundCloud… rồi phát một bài.").font(.system(size: 13)).foregroundStyle(Theme.dim).lineLimit(2)
                    if m.hasTrack, let s = m.source, s.name != m.artist { Text(s.name).font(.system(size: 11)).foregroundStyle(Theme.dim).padding(.top, 2) }
                }.frame(maxWidth: .infinity, alignment: .leading)
            }
            if m.hasTrack && m.duration > 0 {
                TimelineView(.periodic(from: .now, by: 0.5)) { _ in
                    let t = scrub ?? m.now
                    VStack(spacing: 4) {
                        GeometryReader { g in
                            ZStack(alignment: .leading) {
                                Capsule().fill(.primary.opacity(0.15)); Capsule().fill(.tint).frame(width: g.size.width * (t / m.duration).clamped(0, 1))
                            }.frame(height: 6).frame(maxHeight: .infinity).contentShape(Rectangle())
                                .gesture(DragGesture(minimumDistance: 0).onChanged { scrub = ($0.location.x / g.size.width).clamped(0, 1) * m.duration }
                                    .onEnded { _ in if let s = scrub { m.seek(s) }; scrub = nil })
                        }.frame(height: 14)
                        HStack { Text(VN.clock(t)); Spacer(); Text(VN.clock(m.duration)) }.font(.system(size: 11)).monospacedDigit().foregroundStyle(Theme.dim)
                    }
                }
            }
            HStack(spacing: 10) {
                btn("backward.end.fill", 16, "Bài trước") { m.command("previous track") }
                btn(m.playing ? "pause.fill" : "play.fill", 24, m.playing ? "Tạm dừng" : "Phát") { m.command("playpause") }
                btn("forward.end.fill", 16, "Bài tiếp") { m.command("next track") }
            }.frame(maxWidth: .infinity)
                .overlay(alignment: .trailing) {
                    if m.hasTrack && m.hasLyrics { btn("quote.bubble\(showLyrics ? ".fill" : "")", 15, "Lời bài hát") { showLyrics.toggle(); if showLyrics { m.loadLyrics() } } }
                }
            if m.hasTrack && !m.allowed {
                Button(m.hasLyrics ? "Cho phép Dock Studio điều khiển \(m.source?.name ?? "trình phát")" : "Cho phép đọc tên bài từ \(m.source?.app ?? "trình phát")") { Script.permission(m.source!.id, ask: true) { s in if s == 0 { m.refresh() } else { openPrivacy("Automation") } } }.controlSize(.large)
            }
            if showLyrics && m.hasTrack && m.hasLyrics {
                if m.lyrics.isEmpty { Text(m.lyricState).font(.system(size: 13)).foregroundStyle(Theme.dim).frame(height: 60).follow(m.title) { _ in m.loadLyrics() } }
                else { LyricsView() }
            }
        }.frame(width: 320)
    }
    private func btn(_ s: String, _ size: Double, _ l: String, _ a: @escaping () -> Void) -> some View {
        Button(action: a) { Image(systemName: s).font(.system(size: size)).frame(width: 36, height: 34) }.buttonStyle(Ghost(pad: 3)).help(l).accessibilityLabel(l)
    }
}

struct LyricsView: Seen {
    var seen: some View {
        let m = Music.shared
        TimelineView(.periodic(from: .now, by: 0.25)) { _ in
            let cur = m.lyrics.last { $0.t <= m.now + 0.15 }?.id ?? 0
            ScrollViewReader { r in
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 10) {
                        ForEach(m.lyrics) { l in
                            Text(l.text).font(.system(size: 16, weight: .semibold)).opacity(l.id == cur ? 1 : 0.4).id(l.id)
                                .frame(maxWidth: .infinity, alignment: .leading).contentShape(Rectangle()).onTapGesture { m.seek(l.t) }
                        }
                    }.padding(.vertical, 70)
                }.frame(height: 190)
                    .mask(LinearGradient(stops: [.init(color: .clear, location: 0), .init(color: .black, location: 0.2), .init(color: .black, location: 0.8), .init(color: .clear, location: 1)], startPoint: .top, endPoint: .bottom))
                    .follow(cur) { c in withAnimation(.easeOut(duration: 0.35)) { r.scrollTo(c, anchor: .center) } }
            }
        }
    }
}

struct CalendarPanel: Seen {
    @State private var shift = 0
    var seen: some View {
        var cal = Calendar(identifier: .gregorian); let _ = (cal.firstWeekday = 2)
        let today = Date(), base = cal.date(byAdding: .month, value: shift, to: cal.dateInterval(of: .month, for: today)!.start)!
        let c = cal.dateComponents([.month, .year], from: base), lead = (cal.component(.weekday, from: base) + 5) % 7
        let n = cal.range(of: .day, in: .month, for: base)!.count
        let onDay = Store.shared.theme.tint == nil ? Color.black : Store.shared.theme.onAccent
        let a = Agenda.shared, lt = Agenda.lunarDay(today), td = cal.dateComponents([.day, .month, .weekday], from: today)
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text("\(VN.weekdayLong(td.weekday!)), \(td.day!) tháng \(td.month!)").font(.system(size: 18, weight: .semibold))
                Text("Âm lịch: \(lt.day) tháng \(lt.month)\(lt.leap ? " nhuận" : "")").font(.system(size: 13)).foregroundStyle(Theme.dim)
            }
            HStack {
                Text("Tháng \(c.month!), \(String(c.year!))").font(.system(size: 13, weight: .semibold)); Spacer()
                if shift != 0 { Button("Hôm nay") { shift = 0 }.buttonStyle(Ghost(pad: 4)).font(.system(size: 12)) }
                Button { shift -= 1 } label: { Image(systemName: "chevron.left").frame(width: 18, height: 16) }.buttonStyle(Ghost(pad: 4)).accessibilityLabel("Tháng trước")
                Button { shift += 1 } label: { Image(systemName: "chevron.right").frame(width: 18, height: 16) }.buttonStyle(Ghost(pad: 4)).accessibilityLabel("Tháng sau")
            }
            LazyVGrid(columns: Array(repeating: GridItem(.fixed(38), spacing: 4), count: 7), spacing: 3) {
                ForEach(["T2", "T3", "T4", "T5", "T6", "T7", "CN"], id: \.self) { Text($0).font(.system(size: 11, weight: .medium)).foregroundStyle(Theme.dim) }
                ForEach(0..<((lead + n + 6) / 7 * 7), id: \.self) { i in
                    let d = i - lead + 1
                    if d >= 1 && d <= n {
                        let date = cal.date(byAdding: .day, value: d - 1, to: base)!, l = Agenda.lunarDay(date), now = cal.isDateInToday(date)
                        VStack(spacing: -1) {
                            Text("\(d)").font(.system(size: 13.5, weight: now ? .bold : .medium)).monospacedDigit()
                            Text(l.day == 1 ? "\(l.day)/\(l.month)" : "\(l.day)").font(.system(size: 9.5, weight: l.day == 1 || l.day == 15 ? .bold : .regular)).foregroundStyle(now ? AnyShapeStyle(onDay.opacity(0.75)) : l.day == 1 || l.day == 15 ? AnyShapeStyle(.tint) : AnyShapeStyle(Theme.dim))
                        }.foregroundStyle(now ? AnyShapeStyle(onDay) : AnyShapeStyle(.primary)).frame(width: 38, height: 32)
                            .background { if now { RoundedRectangle(cornerRadius: 9, style: .continuous).fill(Store.shared.theme.tint ?? Color(hex: 0xFFD08A)) } }
                    } else { Color.clear.frame(width: 38, height: 32) }
                }
            }
            Divider()
            if a.granted {
                if a.items.isEmpty { Text("14 ngày tới chưa có sự kiện nào.").font(.system(size: 13)).foregroundStyle(Theme.dim) }
                ForEach(a.items.prefix(4)) { e in
                    HStack(spacing: 9) {
                        Circle().fill(e.color).frame(width: 8, height: 8)
                        Text(e.title).font(.system(size: 13, weight: .medium)).lineLimit(1); Spacer(minLength: 8)
                        Text(VN.when(e)).font(.system(size: 12)).foregroundStyle(Theme.dim).lineLimit(1).fixedSize()
                    }
                }
                Button("Mở Lịch") { if let u = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.iCal") { Apps.shared.open(u.path); Popup.shared.close() } }
            } else {
                Text("Cho Dock Studio đọc Lịch để thấy sự kiện kế tiếp ngay trên dock.").font(.system(size: 13)).foregroundStyle(Theme.dim).fixedSize(horizontal: false, vertical: true)
                Button(a.status == .notDetermined ? "Cho phép đọc Lịch" : "Mở phần quyền riêng tư") { a.ask() }.controlSize(.large)
            }
        }.frame(width: 290)
    }
}

struct ClockPanel: Seen {
    static let zones: [(String, String)] = [("Asia/Ho_Chi_Minh", "TP. Hồ Chí Minh"), ("Asia/Tokyo", "Tokyo"), ("Asia/Seoul", "Seoul"), ("Asia/Singapore", "Singapore"), ("Asia/Shanghai", "Thượng Hải"), ("Australia/Sydney", "Sydney"), ("Asia/Dubai", "Dubai"), ("Europe/Paris", "Paris"), ("Europe/Berlin", "Berlin"), ("Europe/London", "London"), ("America/New_York", "New York"), ("America/Chicago", "Chicago"), ("America/Los_Angeles", "Los Angeles")]
    static func name(_ z: String) -> String { zones.first { $0.0 == z }?.1 ?? z }
    var seen: some View {
        let st = Store.shared
        TimelineView(.periodic(from: .now, by: 1)) { t in
            let s = Calendar.current.component(.second, from: t.date)
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text(VN.time(t.date)).font(.system(size: 44, weight: .semibold))
                    Text(String(format: "%02d", s)).font(.system(size: 20, weight: .medium)).foregroundStyle(Theme.dim)
                }.monospacedDigit()
                ForEach(st.config.worldClocks, id: \.self) { z in
                    let tz = TimeZone(identifier: z) ?? .current, dh = Double(tz.secondsFromGMT(for: t.date) - TimeZone.current.secondsFromGMT(for: t.date)) / 3600
                    HStack {
                        VStack(alignment: .leading, spacing: 1) {
                            Text(Self.name(z)).font(.system(size: 14, weight: .medium))
                            Text(dh == 0 ? "Cùng giờ" : "\(dh > 0 ? "Sớm hơn" : "Chậm hơn") \(abs(dh).formatted(.number.locale(Locale(identifier: "vi_VN")))) giờ").font(.system(size: 11.5)).foregroundStyle(Theme.dim)
                        }
                        Spacer()
                        Text(Self.time(t.date, tz)).font(.system(size: 18, weight: .medium)).monospacedDigit()
                        Button { st.config.worldClocks.removeAll { $0 == z } } label: { Image(systemName: "minus.circle").foregroundStyle(Theme.dim) }.buttonStyle(Ghost(pad: 3)).accessibilityLabel("Bỏ \(Self.name(z))")
                    }
                }
                Menu("Thêm thành phố") { ForEach(Self.zones.filter { !st.config.worldClocks.contains($0.0) }, id: \.0) { z in Button(z.1) { st.config.worldClocks.append(z.0) } } }.fixedSize()
            }
        }.frame(width: 260)
    }
    static func time(_ d: Date, _ z: TimeZone) -> String { var c = Calendar(identifier: .gregorian); c.timeZone = z; return String(format: "%d:%02d", c.component(.hour, from: d), c.component(.minute, from: d)) }
}

struct WeatherPanel: Seen {
    @State private var editing = false
    @State private var q = ""
    @State private var found: [City] = []
    @State private var searched = false
    @FocusState private var focus: Bool
    var seen: some View {
        let w = Weather.shared
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 0) {
                    Button { editing.toggle(); focus = editing } label: { HStack(spacing: 4) { Text(Store.shared.config.city.name).font(.system(size: 14, weight: .semibold)).lineLimit(1); Image(systemName: "chevron.down").font(.system(size: 10, weight: .semibold)) } }.buttonStyle(Ghost(pad: 4)).padding(.leading, -4)
                    Text(w.temp.map { "\(Int($0.rounded()))°" } ?? "--").font(.system(size: 46, weight: .semibold)).monospacedDigit()
                    Text(w.failed ? "Không tải được thời tiết. Dock Studio sẽ thử lại." : "\(Weather.text(w.code)), cảm giác \(Int(w.feels.rounded()))°").font(.system(size: 13)).foregroundStyle(Theme.dim)
                }
                Spacer()
                Image(systemName: Weather.symbol(w.code, w.night)).symbolRenderingMode(Theme.skyMode).font(.system(size: 44)).padding(.top, 8)
            }
            if editing {
                TextField("Tìm thành phố", text: $q).textFieldStyle(.roundedBorder).focused($focus).onSubmit { Weather.search(q) { found = $0; searched = true } }
                if searched && found.isEmpty { Text("Không tìm thấy. Thử tên không dấu.").font(.system(size: 12)).foregroundStyle(Theme.dim) }
                ForEach(found, id: \.name) { c in Button { Store.shared.config.city = c; w.tick(); editing = false } label: { Text(c.name).font(.system(size: 13)).frame(maxWidth: .infinity, alignment: .leading) }.buttonStyle(Ghost()) }
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 16) { ForEach(w.hours) { h in VStack(spacing: 6) {
                    Text(h.label).font(.system(size: 11.5)).foregroundStyle(Theme.dim)
                    Image(systemName: Weather.symbol(h.code, h.night)).symbolRenderingMode(Theme.skyMode).font(.system(size: 16)).frame(height: 20)
                    Text("\(Int(h.temp.rounded()))°").font(.system(size: 13, weight: .medium)).monospacedDigit() } } }
            }
            Divider()
            let lo = w.days.map(\.lo).min() ?? 0, hi = max(lo + 1, w.days.map(\.hi).max() ?? 1)
            ForEach(w.days) { d in
                HStack(spacing: 8) {
                    Text(d.label).font(.system(size: 13, weight: .medium)).frame(width: 62, alignment: .leading)
                    Image(systemName: Weather.symbol(d.code, false)).symbolRenderingMode(Theme.skyMode).frame(width: 24)
                    Text(d.rain >= 20 ? "\(d.rain)%" : "").font(.system(size: 11)).foregroundStyle((Store.shared.theme.scheme == .light ? Color(hex: 0x1F6FA8) : Color(hex: 0x7CC4F5))).frame(width: 32)
                    Text("\(Int(d.lo.rounded()))°").foregroundStyle(Theme.dim).frame(width: 28, alignment: .trailing)
                    GeometryReader { g in Capsule().fill(.primary.opacity(0.14)); Capsule().fill(.tint).frame(width: max(6, g.size.width * (d.hi - d.lo) / (hi - lo))).offset(x: g.size.width * (d.lo - lo) / (hi - lo)) }.frame(height: 5)
                    Text("\(Int(d.hi.rounded()))°").frame(width: 28, alignment: .trailing)
                }.font(.system(size: 13)).monospacedDigit()
            }
            Text("Độ ẩm \(w.humidity)%. Gió \(Int(w.wind.rounded())) km/h. Nguồn: Open-Meteo.").font(.system(size: 11)).foregroundStyle(Theme.dim)
        }.frame(width: 310)
    }
}

struct SystemPanel: Seen {
    var seen: some View {
        let s = SystemStats.shared
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline) { Text("CPU").font(.system(size: 14, weight: .semibold)); Spacer(); Text("\(Int(s.cpu * 100))%").font(.system(size: 22, weight: .semibold)).monospacedDigit() }
            Canvas { g, z in
                var p = Path(); let n = s.history.count, dx = z.width / Double(n - 1)
                for (i, v) in s.history.enumerated() { let q = CGPoint(x: Double(i) * dx, y: z.height - 2 - v * (z.height - 4)); if i == 0 { p.move(to: q) } else { p.addLine(to: q) } }
                g.stroke(p, with: .style(.tint), style: StrokeStyle(lineWidth: 2, lineJoin: .round))
                p.addLine(to: CGPoint(x: z.width, y: z.height)); p.addLine(to: CGPoint(x: 0, y: z.height)); p.closeSubpath(); g.opacity = 0.18; g.fill(p, with: .style(.tint))
            }.frame(height: 56)
            meter("Bộ nhớ", "\(SystemStats.bytes(s.memUsed)) / \(SystemStats.bytes(s.memTotal))", s.memUsed / s.memTotal)
            meter("Ổ đĩa", "Còn \(SystemStats.bytes(s.diskFree))", 1 - s.diskFree / s.diskTotal)
            if let b = s.battery { meter("Pin", "\(b)%\(s.charging ? ", cắm sạc" : "")", Double(b) / 100, warnLow: true) }
            HStack { Label("\(SystemStats.bytes(s.down))/s", systemImage: "arrow.down"); Spacer(); Label("\(SystemStats.bytes(s.up))/s", systemImage: "arrow.up") }.font(.system(size: 13)).monospacedDigit()
            Button("Mở Giám sát hoạt động") { Apps.shared.open("/System/Applications/Utilities/Activity Monitor.app"); Popup.shared.close() }
        }.frame(width: 270)
    }
    private func meter(_ n: String, _ v: String, _ x: Double, warnLow: Bool = false) -> some View {
        VStack(spacing: 5) {
            HStack { Text(n).font(.system(size: 13, weight: .medium)); Spacer(); Text(v).font(.system(size: 12.5)).monospacedDigit().foregroundStyle(Theme.dim) }
            GeometryReader { g in Capsule().fill(.primary.opacity(0.14)); Capsule().fill((warnLow ? x < 0.2 : x > 0.88) ? AnyShapeStyle(Color(hex: 0xFF6A4D)) : AnyShapeStyle(.tint)).frame(width: g.size.width * x.clamped(0, 1)) }.frame(height: 6)
        }
    }
}

struct FocusPanel: Seen {
    var seen: some View {
        let f = Focus.shared, st = Store.shared
        VStack(spacing: 16) {
            TimelineView(.periodic(from: .now, by: 0.5)) { _ in
                ZStack {
                    Circle().stroke(.primary.opacity(0.13), lineWidth: 9)
                    Circle().trim(from: 0, to: f.active ? 1 - f.progress : 1).stroke(.tint, style: StrokeStyle(lineWidth: 9, lineCap: .round)).rotationEffect(.degrees(-90))
                    VStack(spacing: 2) {
                        Text(VN.clock(f.left)).font(.system(size: 38, weight: .semibold)).monospacedDigit()
                        Text(f.done ? "Xong phiên, nghỉ một chút nhé" : f.paused != nil ? "Đang tạm dừng" : f.active ? "Còn lại" : "Sẵn sàng").font(.system(size: 12)).foregroundStyle(Theme.dim).multilineTextAlignment(.center).frame(width: 110)
                    }
                }.frame(width: 170, height: 170)
            }
            if !f.active { SwiftUI.Picker("", selection: Binding(get: { st.config.focusMinutes }, set: { st.config.focusMinutes = $0; f.done = false })) { ForEach([5, 15, 25, 50, 90], id: \.self) { Text("\($0)p").tag($0) } }.pickerStyle(.segmented).labelsHidden() }
            HStack {
                Button(f.end != nil ? "Tạm dừng" : f.paused != nil ? "Tiếp tục" : "Bắt đầu") { f.toggle() }.buttonStyle(.borderedProminent).foregroundStyle(st.theme.tint == nil ? .white : st.theme.onAccent)
                if f.active { Button("Dừng hẳn") { f.stop() } }
            }.controlSize(.large)
        }.frame(width: 240)
    }
}

struct ClipPanel: Seen {
    @State private var copied: UUID?
    var seen: some View {
        let c = Clipboard.shared
        VStack(alignment: .leading, spacing: 8) {
            HStack { Text("Bảng nhớ tạm").font(.system(size: 15, weight: .semibold)); Spacer(); if !c.clips.isEmpty { Button("Xoá hết") { c.clips = [] }.buttonStyle(Ghost(pad: 4)).font(.system(size: 12)) } }
            if c.clips.isEmpty {
                Text(Clipboard.denied ? "macOS đang chặn Dock Studio đọc bảng nhớ tạm. Bật lại trong Cài đặt hệ thống, mục Quyền riêng tư." : "Chép một đoạn chữ, nó sẽ hiện ở đây. Dock Studio chỉ giữ trong bộ nhớ, thoát là mất.")
                    .font(.system(size: 13)).foregroundStyle(Theme.dim).fixedSize(horizontal: false, vertical: true)
            } else {
                ScrollView { VStack(spacing: 2) { ForEach(c.clips) { x in
                    Button { c.copy(x); copied = x.id; DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) { Popup.shared.close() } } label: {
                        HStack(alignment: .top) {
                            Text(x.text.prefix(300).trimmingCharacters(in: .whitespacesAndNewlines)).font(.system(size: 13)).lineLimit(2).multilineTextAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading)
                            Text(copied == x.id ? "Đã chép" : VN.time(x.date)).font(.system(size: 11)).foregroundStyle(Theme.dim)
                        }
                    }.buttonStyle(Ghost(pad: 8))
                } } }.frame(height: min(320, Double(c.clips.count) * 48)).padding(.horizontal, -8)
            }
        }.frame(width: 320)
    }
}

struct FolderPanel: Seen {
    var path: String
    @State private var files: [(url: URL, date: Date)] = []
    @State private var failed = false
    var seen: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack { Text(Apps.shared.name(path)).font(.system(size: 15, weight: .semibold)); Spacer()
                Button("Mở Finder") { NSWorkspace.shared.open(URL(fileURLWithPath: path)); Popup.shared.close() }.buttonStyle(Ghost(pad: 4)).font(.system(size: 12)) }
            if failed { Text("Dock Studio chưa được phép đọc thư mục này.").font(.system(size: 13)).foregroundStyle(Theme.dim); Button("Mở phần quyền riêng tư") { openPrivacy("FilesAndFolders") } }
            else if files.isEmpty { Text("Thư mục đang trống.").font(.system(size: 13)).foregroundStyle(Theme.dim) }
            LazyVGrid(columns: Array(repeating: GridItem(.fixed(82), spacing: 6), count: 4), alignment: .leading, spacing: 6) {
                ForEach(files, id: \.url) { f in
                    Button { NSWorkspace.shared.open(f.url); Popup.shared.close() } label: {
                        VStack(spacing: 4) {
                            FileThumb(url: f.url).frame(width: 52, height: 52)
                            Text(f.url.pathExtension == "app" ? Apps.shared.name(f.url.path) : f.url.lastPathComponent).font(.system(size: 11)).lineLimit(2).multilineTextAlignment(.center).truncationMode(.middle).frame(width: 74, height: 28, alignment: .top)
                        }
                    }.buttonStyle(Ghost(pad: 4)).help(f.url.lastPathComponent)
                        .onDrag { NSItemProvider(object: f.url as NSURL) }
                }
            }
        }.frame(width: 346).onAppear(perform: load)
    }
    private func load() {
        let u = URL(fileURLWithPath: path)
        DispatchQueue.global().async {
            let l = try? FileManager.default.contentsOfDirectory(at: u, includingPropertiesForKeys: [.addedToDirectoryDateKey, .contentModificationDateKey], options: .skipsHiddenFiles)
            let s = (l ?? []).map { x -> (url: URL, date: Date) in let v = try? x.resourceValues(forKeys: [.addedToDirectoryDateKey, .contentModificationDateKey]); return (x, v?.addedToDirectoryDate ?? v?.contentModificationDate ?? .distantPast) }.sorted { $0.date > $1.date }.prefix(12)
            DispatchQueue.main.async { failed = l == nil; files = Array(s) }
        }
    }
}

import QuickLookThumbnailing
struct FileThumb: Seen {
    var url: URL
    @State private var img: NSImage?
    var seen: some View {
        Image(nsImage: img ?? NSWorkspace.shared.icon(forFile: url.path)).resizable().scaledToFit().clipShape(RoundedRectangle(cornerRadius: 5))
            .task { let r = QLThumbnailGenerator.Request(fileAt: url, size: CGSize(width: 104, height: 104), scale: 2, representationTypes: .thumbnail)
                if let t = try? await QLThumbnailGenerator.shared.generateBestRepresentation(for: r) { img = t.nsImage } }
    }
}

struct WorkspacePanel: Seen {
    var seen: some View {
        let st = Store.shared
        VStack(alignment: .leading, spacing: 4) {
            Text("Không gian").font(.system(size: 15, weight: .semibold)).padding(.bottom, 4)
            ForEach(Array(st.config.workspaces.enumerated()), id: \.element.id) { i, w in
                Button { st.config.current = w.id; Popup.shared.close() } label: {
                    HStack(spacing: 10) {
                        Image(systemName: w.symbol).font(.system(size: 14, weight: .medium)).frame(width: 22)
                        Text(w.name).font(.system(size: 14, weight: .medium)); Spacer(minLength: 20)
                        if w.id == st.config.current { Image(systemName: "checkmark").font(.system(size: 12, weight: .bold)).foregroundStyle(.tint) }
                        if i < 9 { Text("⌃⌥\(i + 1)").font(.system(size: 12)).foregroundStyle(Theme.dim) }
                    }
                }.buttonStyle(Ghost(pad: 8))
            }
            Divider().padding(.vertical, 4)
            Button { Popup.shared.close(); AppDelegate.shared.openSettings(.workspaces) } label: { HStack(spacing: 10) { Image(systemName: "slider.horizontal.3").frame(width: 22); Text("Sửa không gian").font(.system(size: 13)); Spacer() } }.buttonStyle(Ghost(pad: 8))
        }.frame(width: 250)
    }
}
