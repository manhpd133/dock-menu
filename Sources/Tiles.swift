import SwiftUI

/// Cỡ thẻ tính theo ô lưới: dock cao một ô, thẻ rộng từ một tới bốn ô.
extension WidgetKind {
    static let cell = 54.0, gap = 6.0
    static func width(_ n: Int) -> Double { cell * Double(n) + gap * Double(n - 1) }
    /// Cỡ mặc định, gần với cỡ của bản trước.
    var natural: Int { switch self { case .music, .calendar: 3; case .clipboard: 1; default: 2 } }
    var sizes: ClosedRange<Int> { switch self { case .music, .calendar, .weather, .system, .quota: 1...4; default: 1...3 } }
    func note(_ n: Int) -> String {
        switch (self, n) {
        case (.music, 1): "Bìa đĩa"; case (.music, 2): "Bìa đĩa và nút phát"; case (.music, 3): "Bìa đĩa, tên bài"; case (.music, _): "Tên bài, nút tới và lui"
        case (.calendar, 1): "Ngày hôm nay"; case (.calendar, 2): "Ngày và âm lịch"; case (.calendar, 3): "Sự kiện kế tiếp"; case (.calendar, _): "Cả tuần này"
        case (.clock, 1): "Mặt kim"; case (.clock, 2): "Giờ và ngày"; case (.clock, _): "Giờ và hai thành phố"
        case (.weather, 1): "Nhiệt độ"; case (.weather, 2): "Nhiệt độ, trạng thái trời"; case (.weather, 3): "Cao thấp trong ngày"; case (.weather, _): "Năm giờ tới"
        case (.system, 1): "CPU"; case (.system, 2): "CPU và bộ nhớ"; case (.system, 3): "CPU, bộ nhớ, ổ đĩa"; case (.system, _): "Biểu đồ CPU"
        case (.focus, 1): "Vòng đếm"; case (.focus, 2): "Giờ còn lại"; case (.focus, _): "Giờ còn lại, nút chạy"
        case (.clipboard, 1): "Số đoạn đã chép"; case (.clipboard, 2): "Số đoạn, có nhãn"; case (.clipboard, _): "Đoạn chép gần nhất"
        case (.voice, 1): "Nút micro"; case (.voice, 2): "Nút ghi, thời gian"; case (.voice, _): "Nút ghi, sóng âm"
        case (.capture, 1): "Nút máy ảnh"; case (.capture, 2): "Chụp vùng"; case (.capture, _): "Chụp vùng, cả màn hình, quay"
        case (.quota, 1): "Vòng ngoài Claude, vòng trong Codex"; case (.quota, 2): "Hai vòng phần trăm"; case (.quota, 3): "Hai thanh phần trăm"; case (.quota, _): "Phần trăm, giờ làm mới"
        case (.pet, 1): "Chân dung"; case (.pet, 2): "Tên, tâm trạng"; case (.pet, _): "Tâm trạng, độ no, độ vui"
        }
    }
    /// Nút nằm trong thẻ, tính từ mép phải.
    func press(_ n: Int, fromRight r: Double) -> (() -> Void)? {
        switch self {
        case .music:
            if n == 2 || n == 4 {
                if r < 34 { return { Music.shared.command("next track") } }
                if r < 62 { return { Music.shared.command("playpause") } }
                if n == 4 && r < 92 { return { Music.shared.command("previous track") } }
            } else if n == 3 && r < 38 { return { Music.shared.command("playpause") } }
        case .voice: if Voice.shared.on || n > 1 && r < 40 { return { Voice.shared.toggle() } }
        case .capture:
            if Capture.shared.on { return { Capture.shared.stop() } }
            if n == 2 && r < 40 { return { Capture.shared.shot(.region) } }
            if n == 3 { if r < 38 { return { Capture.shared.record(.region) } }; if r < 68 { return { Capture.shared.shot(.full) } }; if r < 98 { return { Capture.shared.shot(.region) } } }
        case .focus: if n == 3 && r < 40 { return { Focus.shared.toggle() } }
        default: break
        }
        return nil
    }
}

extension Workspace {
    func span(_ k: WidgetKind) -> Int { min(max(spans?[k.rawValue] ?? k.natural, k.sizes.lowerBound), k.sizes.upperBound) }
    mutating func setSpan(_ k: WidgetKind, _ n: Int) { var s = spans ?? [:]; s[k.rawValue] = n; spans = s }
}

struct Ring: Seen {
    var v: Double; var color: Color; var base: Color; var w: Double
    var seen: some View { ZStack { Circle().stroke(base, lineWidth: w); Circle().trim(from: 0, to: v.clamped(0.001, 1)).stroke(color, style: StrokeStyle(lineWidth: w, lineCap: .round)).rotationEffect(.degrees(-90)) }.padding(w / 2) }
}

extension WidgetTile {
    var sky: SymbolRenderingMode { theme.id == .ben || theme.id == .muc || theme.scene && theme.scheme == .dark && theme.id != .giangsinh && theme.id != .caphe ? .multicolor : .monochrome }
    private func two(_ a: String, _ b: String) -> some View {
        VStack(alignment: .leading, spacing: 1 * k) { Text(a).font(f(12.5, .semibold)); Text(b).font(f(11)).foregroundStyle(look.sub) }.minimumScaleFactor(0.75)
    }
    private func round(_ i: String, on: Bool = false, _ d: Double = 27) -> some View {
        Image(systemName: i).font(.system(size: d * 0.44 * k, weight: .semibold)).foregroundStyle(on ? .white : look.ink).frame(width: d * k, height: d * k).background(on ? Theme.rec : look.ink.opacity(0.16), in: Circle())
    }
    private func plain(_ i: String) -> some View { Image(systemName: i).font(.system(size: 13 * k)).frame(width: 28 * k).swapping() }
    private func gauge(_ n: String, _ v: Double) -> some View {
        ZStack {
            Ring(v: v, color: v > 0.85 ? Color(hex: 0xFF6A4D) : hot == .clear ? look.ink : hot, base: look.ink.opacity(0.18), w: 4 * k)
            VStack(spacing: -1 * k) { Text("\(Int(v * 100))").font(f(12.5, .semibold)).monospacedDigit(); Text(n).font(f(8, .semibold)).foregroundStyle(look.sub) }
        }.frame(width: 43 * k, height: 43 * k)
    }

    /// Cỡ nào có cách bày riêng thì ở đây, còn lại dùng bản gốc.
    @ViewBuilder var sized: some View {
        switch (kind, span) {
        case (.music, 1):
            ArtView(size: 42 * k, radius: (theme.tileRadius - 5) * k).overlay(alignment: .bottomTrailing) {
                if Music.shared.playing { Image(systemName: "waveform").font(.system(size: 9 * k, weight: .bold)).foregroundStyle(.white).padding(3 * k).background(.black.opacity(0.7), in: Circle()).offset(x: 2 * k, y: 2 * k) }
            }
        case (.music, 2):
            HStack(spacing: 0) { ArtView(size: 40 * k, radius: (theme.tileRadius - 6) * k); Spacer(minLength: 0); plain(Music.shared.playing ? "pause.fill" : "play.fill"); plain("forward.fill") }.padding(.leading, 6 * k).padding(.trailing, 3 * k)
        case (.music, 4):
            let m = Music.shared
            HStack(spacing: 8 * k) {
                ArtView(size: 40 * k, radius: (theme.tileRadius - 6) * k)
                two(m.hasTrack ? m.title : "Nhạc", m.hasTrack ? m.artist : "Chưa phát").frame(maxWidth: .infinity, alignment: .leading)
                HStack(spacing: 0) { plain("backward.fill"); plain(m.playing ? "pause.fill" : "play.fill"); plain("forward.fill") }
            }.padding(.leading, 6 * k).padding(.trailing, 3 * k)
        case (.calendar, 1):
            TimelineView(.everyMinute) { t in
                let c = Calendar.current.dateComponents([.day, .weekday], from: t.date)
                VStack(spacing: -1 * k) { Text(VN.weekday(c.weekday!)).font(f(10.5, .bold)).foregroundStyle(hot == .clear ? look.sub : hot); Text("\(c.day!)").font(f(24, .semibold)).monospacedDigit() }
            }
        case (.calendar, 2):
            TimelineView(.everyMinute) { t in
                let c = Calendar.current.dateComponents([.day, .month, .weekday], from: t.date), l = Agenda.lunarDay(t.date)
                HStack(spacing: 9 * k) { Text("\(c.day!)").font(f(27, .semibold)).monospacedDigit(); two("\(VN.weekday(c.weekday!)), Th \(c.month!)", "Âm \(l.day)/\(l.month)") }.padding(.horizontal, 8 * k)
            }
        case (.calendar, 4):
            TimelineView(.everyMinute) { t in
                let cal = Calendar.current, w = (cal.component(.weekday, from: t.date) + 5) % 7
                HStack(spacing: 0) { ForEach(0..<7, id: \.self) { i in
                    let d = cal.date(byAdding: .day, value: i - w, to: t.date)!, on = i == w
                    VStack(spacing: 2 * k) {
                        Text(VN.weekday(cal.component(.weekday, from: d))).font(f(9.5, .semibold)).foregroundStyle(look.sub)
                        Text("\(cal.component(.day, from: d))").font(f(13.5, on ? .bold : .medium)).monospacedDigit().frame(width: 25 * k, height: 23 * k).background(look.ink.opacity(on ? 0.2 : 0), in: Circle())
                    }.frame(maxWidth: .infinity)
                } }.padding(.horizontal, 6 * k)
            }
        case (.clock, 1):
            TimelineView(.everyMinute) { t in
                let c = Calendar.current.dateComponents([.hour, .minute], from: t.date), ink = look.ink, sub = look.sub, h = hot == .clear ? look.ink : hot
                Canvas { g, s in
                    let o = CGPoint(x: s.width / 2, y: s.height / 2), r = s.width / 2 - 1
                    func at(_ a: Double, _ q: Double) -> CGPoint { CGPoint(x: o.x + sin(a) * q, y: o.y - cos(a) * q) }
                    func hand(_ a: Double, _ q: Double, _ w: Double, _ c: Color) { g.stroke(Path { $0.move(to: at(a + .pi, r * 0.12)); $0.addLine(to: at(a, q)) }, with: .color(c), style: StrokeStyle(lineWidth: w, lineCap: .round)) }
                    g.fill(Path(ellipseIn: CGRect(x: o.x - r, y: o.y - r, width: r * 2, height: r * 2)), with: .color(ink.opacity(0.1)))
                    for i in 0..<12 { let a = Double(i) * .pi / 6; g.stroke(Path { $0.move(to: at(a, r * (i % 3 == 0 ? 0.76 : 0.85))); $0.addLine(to: at(a, r * 0.93)) }, with: .color(i % 3 == 0 ? ink : sub.opacity(0.7)), lineWidth: (i % 3 == 0 ? 1.8 : 1) * k) }
                    let m = Double(c.minute!) / 60; hand((Double(c.hour! % 12) + m) * .pi / 6, r * 0.5, 3 * k, ink); hand(m * 2 * .pi, r * 0.76, 2.2 * k, h)
                    g.fill(Path(ellipseIn: CGRect(x: o.x - 2.2 * k, y: o.y - 2.2 * k, width: 4.4 * k, height: 4.4 * k)), with: .color(ink))
                }.frame(width: 44 * k, height: 44 * k)
            }
        case (.clock, 3):
            TimelineView(.everyMinute) { t in
                let c = Calendar.current.dateComponents([.day, .month, .weekday], from: t.date)
                HStack(spacing: 10 * k) {
                    VStack(spacing: 0) { Text(VN.time(t.date)).font(f(22, .semibold)).monospacedDigit(); Text("\(VN.weekday(c.weekday!)), \(c.day!)/\(c.month!)").font(f(11)).foregroundStyle(look.sub) }.fixedSize()
                    Rectangle().fill(look.ink.opacity(0.16)).frame(width: 1, height: 30 * k)
                    VStack(alignment: .leading, spacing: 3 * k) { ForEach(Array(Store.shared.config.worldClocks.prefix(2)), id: \.self) { z in
                        HStack(spacing: 4 * k) { Text(ClockPanel.name(z)).foregroundStyle(look.sub).frame(maxWidth: .infinity, alignment: .leading); Text(Self.zoned(t.date, z)).monospacedDigit().fontWeight(.semibold).fixedSize() }.font(f(11))
                    } }.minimumScaleFactor(0.8)
                }.padding(.horizontal, 9 * k)
            }
        case (.weather, 1):
            let w = Weather.shared
            VStack(spacing: 1 * k) { Image(systemName: Weather.symbol(w.code, w.night)).symbolRenderingMode(sky).font(.system(size: 17 * k)).frame(height: 20 * k); Text(w.temp.map { "\(Int($0.rounded()))°" } ?? "--").font(f(15, .semibold)).monospacedDigit() }
        case (.weather, 3):
            let w = Weather.shared, d = w.days.first
            HStack(spacing: 8 * k) {
                Image(systemName: Weather.symbol(w.code, w.night)).symbolRenderingMode(sky).font(.system(size: 21 * k)).frame(width: 30 * k)
                Text(w.temp.map { "\(Int($0.rounded()))°" } ?? "--").font(f(24, .semibold)).monospacedDigit().fixedSize()
                two(w.failed ? "Mất kết nối" : w.temp == nil ? "Đang tải" : Weather.text(w.code), d.map { "\(Int($0.lo.rounded()))° tới \(Int($0.hi.rounded()))°" } ?? Store.shared.config.city.name).frame(maxWidth: .infinity, alignment: .leading)
            }.padding(.horizontal, 9 * k)
        case (.weather, 4):
            let w = Weather.shared
            HStack(spacing: 8 * k) {
                VStack(spacing: 1 * k) { Text(w.temp.map { "\(Int($0.rounded()))°" } ?? "--").font(f(21, .semibold)).monospacedDigit(); Text(w.failed ? "Mất mạng" : w.temp == nil ? "Đang tải" : Weather.text(w.code)).font(f(10.5)).foregroundStyle(look.sub) }.fixedSize()
                Rectangle().fill(look.ink.opacity(0.16)).frame(width: 1, height: 34 * k)
                HStack(spacing: 0) { ForEach(w.hours.prefix(5)) { h in
                    VStack(spacing: 1 * k) { Text(h.label).font(f(9)).foregroundStyle(look.sub); Image(systemName: Weather.symbol(h.code, h.night)).symbolRenderingMode(sky).font(.system(size: 11 * k)).frame(height: 14 * k); Text("\(Int(h.temp.rounded()))°").font(f(10.5, .semibold)).monospacedDigit() }.frame(maxWidth: .infinity)
                } }.frame(maxWidth: .infinity)
            }.padding(.horizontal, 9 * k)
        case (.quota, _): quota
        case (.system, 1): gauge("CPU", SystemStats.shared.cpu)
        case (.system, 3):
            let s = SystemStats.shared
            HStack(spacing: 0) { gauge("CPU", s.cpu).frame(maxWidth: .infinity); gauge("RAM", s.memUsed / s.memTotal).frame(maxWidth: .infinity); gauge("ĐĨA", 1 - s.diskFree / max(1, s.diskTotal)).frame(maxWidth: .infinity) }.padding(.horizontal, 5 * k)
        case (.system, 4):
            let s = SystemStats.shared, c = hot == .clear ? look.ink : hot
            HStack(spacing: 10 * k) {
                gauge("CPU", s.cpu); gauge("RAM", s.memUsed / s.memTotal)
                Canvas { g, z in
                    let h = s.history.suffix(40), n = Double(max(1, h.count - 1)); var p = Path()
                    for (i, v) in h.enumerated() { let q = CGPoint(x: Double(i) / n * z.width, y: z.height - 1 - v.clamped(0, 1) * (z.height - 3)); i == 0 ? p.move(to: q) : p.addLine(to: q) }
                    var a = p; a.addLine(to: CGPoint(x: z.width, y: z.height)); a.addLine(to: CGPoint(x: 0, y: z.height)); a.closeSubpath()
                    g.fill(a, with: .linearGradient(Gradient(colors: [c.opacity(0.4), c.opacity(0.04)]), startPoint: .zero, endPoint: CGPoint(x: 0, y: z.height))); g.stroke(p, with: .color(c), style: StrokeStyle(lineWidth: 1.6 * k, lineJoin: .round))
                }.frame(maxWidth: .infinity).frame(height: 36 * k)
            }.padding(.horizontal, 8 * k)
        case (.focus, 1), (.focus, 3):
            TimelineView(.periodic(from: .now, by: Focus.shared.end != nil ? 1 : 60)) { _ in
                let x = Focus.shared, c = hot == .clear ? look.ink : hot
                HStack(spacing: 9 * k) {
                    ZStack { Ring(v: x.active ? 1 - x.progress : 1, color: c.opacity(x.active ? 1 : 0.45), base: look.ink.opacity(0.18), w: 4 * k)
                        if span == 1 { Text("\(Int((x.left / 60).rounded(.up)))").font(f(15, .semibold)).monospacedDigit() } else { Image(systemName: "timer").font(.system(size: 14 * k, weight: .semibold)) } }.frame(width: (span == 1 ? 43 : 36) * k, height: (span == 1 ? 43 : 36) * k)
                    if span == 3 {
                        VStack(alignment: .leading, spacing: 0) { Text(VN.clock(x.left)).font(f(18, .semibold)).monospacedDigit(); Text(x.paused != nil ? "Tạm dừng" : x.end != nil ? "Đang chạy" : x.done ? "Xong phiên" : "Tập trung").font(f(11)).foregroundStyle(look.sub) }.frame(maxWidth: .infinity, alignment: .leading)
                        round(x.end != nil ? "pause.fill" : "play.fill")
                    }
                }.padding(.horizontal, span == 3 ? 8 * k : 0)
            }
        case (.voice, 1): let v = Voice.shared; round(v.on ? "stop.fill" : "mic.fill", on: v.on, 40)
        case (.capture, 1): let c = Capture.shared; round(c.on ? "stop.fill" : "camera.fill", on: c.on, 40)
        case (.voice, 3):
            let v = Voice.shared
            HStack(spacing: 8 * k) {
                VStack(alignment: .leading, spacing: 1 * k) {
                    if let s = v.since { TimelineView(.periodic(from: s, by: 1)) { x in Text(VN.clock(x.date.timeIntervalSince(s))).font(f(15, .semibold)).monospacedDigit() } } else { Text("Ghi âm").font(f(12.5, .semibold)) }
                    Text(v.on ? "Đang ghi" : Store.shared.config.voiceSystem ? (Store.shared.config.voiceMic ? "Micro, máy" : "Tiếng máy") : "Micro").font(f(11)).foregroundStyle(look.sub)
                }.fixedSize()
                Group { if v.on && !v.memos { Bars(levels: Array(v.levels.suffix(16)), color: Theme.rec) } else { Bars(levels: (0..<16).map { 0.16 + 0.12 * sin(Double($0) * 0.9) }, color: v.memos ? Theme.rec : look.ink.opacity(0.35)) } }.frame(maxWidth: .infinity).frame(height: 24 * k)
                round(v.on ? "stop.fill" : "mic.fill", on: v.on)
            }.padding(.leading, 9 * k).padding(.trailing, 7 * k)
        case (.capture, 3):
            let c = Capture.shared
            HStack(spacing: 3 * k) {
                VStack(alignment: .leading, spacing: 1 * k) {
                    if let s = c.since { TimelineView(.periodic(from: s, by: 1)) { x in Text(VN.clock(x.date.timeIntervalSince(s))).font(f(15, .semibold)).monospacedDigit() }; Text("Đang quay").font(f(11)).foregroundStyle(look.sub) }
                    else { Text("Màn hình").font(f(12.5, .semibold)); Text(c.starting ? "Chờ chút" : "Chụp, quay").font(f(11)).foregroundStyle(look.sub) }
                }.minimumScaleFactor(0.75).frame(maxWidth: .infinity, alignment: .leading)
                if c.on { round("stop.fill", on: true) } else { round("rectangle.dashed"); round("camera.fill"); round("record.circle") }
            }.padding(.leading, 9 * k).padding(.trailing, 7 * k)
        case (.pet, 1):
            let p = Pets.shared
            if let d = p.current { PetPortrait(kind: d.kind, pose: p.mood[d.id] == "Đang ngủ" ? .sleep : .sit, young: 1 - d.growth, size: 40 * k).frame(width: 48 * k, height: 46 * k) } else { Image(systemName: "pawprint.fill").font(.system(size: 22 * k)) }
        case (.pet, 3):
            let p = Pets.shared, d = p.current
            HStack(spacing: 6 * k) {
                if let d { PetPortrait(kind: d.kind, pose: p.mood[d.id] == "Đang ngủ" ? .sleep : .sit, young: 1 - d.growth, size: 44 * k).frame(width: 46 * k) } else { Image(systemName: "pawprint.fill").font(.system(size: 20 * k)).frame(width: 40 * k) }
                two(d?.name ?? "Thú nuôi", d.map { p.mood[$0.id] ?? "" } ?? "Nhận nuôi").frame(maxWidth: .infinity, alignment: .leading)
                if let d { VStack(alignment: .leading, spacing: 5 * k) { meter("fork.knife", d.food); meter("heart.fill", d.joy) }.frame(width: 52 * k) }
            }.padding(.leading, 5 * k).padding(.trailing, 9 * k)
        case (.clipboard, 2):
            HStack(spacing: 8 * k) { Image(systemName: "doc.on.clipboard").font(.system(size: 18 * k, weight: .medium)); two("Đã chép", "\(Clipboard.shared.clips.count) đoạn") }.padding(.horizontal, 8 * k)
        case (.clipboard, 3):
            let t = Clipboard.shared.clips.first?.text.trimmingCharacters(in: .whitespacesAndNewlines)
            HStack(spacing: 9 * k) { Image(systemName: "doc.on.clipboard").font(.system(size: 18 * k, weight: .medium)); Text(t.map { String($0.prefix(80)) } ?? "Chép một đoạn chữ để thấy ở đây").font(f(11.5)).foregroundStyle(t == nil ? look.sub : look.ink).lineLimit(2).frame(maxWidth: .infinity, alignment: .leading) }.padding(.horizontal, 9 * k)
        default: content
        }
    }
    private func meter(_ i: String, _ v: Double) -> some View {
        HStack(spacing: 4 * k) { Image(systemName: i).font(.system(size: 9 * k)).foregroundStyle(look.sub).frame(width: 11 * k)
            GeometryReader { g in ZStack(alignment: .leading) { Capsule().fill(look.ink.opacity(0.18)); Capsule().fill(hot == .clear ? look.ink : hot).frame(width: max(4 * k, g.size.width * (v / 100).clamped(0, 1))) } }.frame(height: 5 * k) }
    }
    private static func zoned(_ d: Date, _ z: String) -> String { var c = Calendar.current; c.timeZone = TimeZone(identifier: z) ?? .current; let x = c.dateComponents([.hour, .minute], from: d); return String(format: "%d:%02d", x.hour!, x.minute!) }
}
