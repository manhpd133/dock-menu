import AppKit
import SwiftUI

// Thú nuôi trồi lên từ mép dưới để nhắc khi hạn mức Claude hoặc Codex sắp hết.

/// Đã nhắc tới mức nào trong một cửa sổ hạn mức. 0 chưa nhắc, 1 còn 20%, 2 còn 5%.
struct NhacMark: Codable, Equatable { var level = 0, resets: Date? }

struct Nhac: Equatable {
    enum Kind { case low, last, back }
    var kind: Kind, key: String, title: String, note: String, used: Double, until: Date?

    static let low = 80.0, last = 95.0
    static func key(_ s: QuotaService, _ w: QuotaWindow) -> String { "\(s.rawValue)|\(w.name)" }

    /// So số mới với những gì đã nhắc. Mỗi mốc nhắc một lần cho tới khi hạn mức làm mới.
    static func step(_ st: [QuotaService: QuotaState], _ marks: inout [String: NhacMark], _ now: Date, eta: (String) -> Date?) -> [Nhac] {
        var out: [Nhac] = []
        for s in QuotaService.allCases {
            guard let x = st[s], x.kind == .ok else { continue }
            for w in x.windows where !w.stale(now) {
                let k = key(s, w); var m = marks[k] ?? NhacMark()
                // Giờ làm mới in tới phút nên có thể lệch chút ít giữa hai lần hỏi.
                let fresh = m.level > 0 && (m.resets.map { r in r <= now || (w.resets.map { $0.timeIntervalSince(r) > 1800 } ?? false) } ?? (w.used < 50))
                if fresh {
                    if m.level == 2, w.used < low, !x.windows.contains(where: { $0.used >= last && !$0.stale(now) }) { out.append(.init(kind: .back, key: k, title: "\(s.title) dùng lại được rồi", note: back(w), used: 0, until: nil)) }
                    m = NhacMark()
                }
                let lv = w.used >= last ? 2 : w.used >= low ? 1 : 0
                if lv > m.level, w.resets.map({ $0.timeIntervalSince(now) > 600 }) ?? true {      // sắp làm mới rồi thì thôi
                    m.level = lv; out.append(.init(kind: lv == 2 ? .last : .low, key: k, title: title(s, w), note: note(w, eta(k), now), used: w.used, until: w.resets))
                }
                if m.level > 0 { m.resets = w.resets ?? m.resets; marks[k] = m } else { marks[k] = nil }
            }
        }
        return out.sorted { $0.used > $1.used }
    }
    private static func session(_ w: QuotaWindow) -> Bool { w.name.hasPrefix("Phiên") }
    private static func back(_ w: QuotaWindow) -> String { session(w) ? "\(w.name) mới vừa bắt đầu." : "Hạn mức tuần vừa làm mới." }
    static func title(_ s: QuotaService, _ w: QuotaWindow) -> String {
        let span = session(w) ? "phiên này" : w.name.prefix(1).lowercased() + w.name.dropFirst(), left = Int((100 - w.used).rounded())
        return left <= 0 ? "\(s.title) hết hạn mức \(span)" : "\(s.title) \(w.used >= last ? "chỉ còn" : "còn") \(left)% \(span)"
    }
    static func note(_ w: QuotaWindow, _ eta: Date?, _ now: Date) -> String {
        guard let r = w.resets else { return w.raw.isEmpty ? "Bấm để xem chi tiết." : "Làm mới: \(w.raw)" }
        let c = Calendar.current, d = c.dateComponents([.day, .month], from: r), at = c.isDate(r, inSameDayAs: now) ? VN.time(r) : "\(VN.time(r)) ngày \(d.day!)/\(d.month!)"
        guard w.used < 100, let e = eta else { return "Làm mới lúc \(at), còn \(Quota.left(r, now))." }
        if e >= r { return "Cứ đà này thì đủ dùng tới lúc làm mới, \(at)." }
        let m = max(1, Int((e.timeIntervalSince(now) / 60).rounded()))
        return m < 30 ? "Khoảng \(m) phút nữa là hết. Làm mới lúc \(at)." : "Cứ đà này thì hết lúc \(VN.time(e)), mà \(at) mới làm mới."
    }
    /// Đoán giờ hết từ các lần hỏi trong 45 phút gần đây. Chưa đủ số liệu thì không đoán.
    static func eta(_ p: [(at: Date, used: Double)]) -> Date? {
        guard let z = p.last, let a = p.first(where: { z.at.timeIntervalSince($0.at) <= 2700 }) else { return nil }
        let t = z.at.timeIntervalSince(a.at), u = z.used - a.used
        return t >= 480 && u >= 2 && z.used < 100 ? z.at + (100 - z.used) / (u / t) : nil
    }
}

/// Giữ hàng chờ và mở cửa sổ nhắc.
final class Nhacker {
    static let shared = Nhacker()
    private var past: [String: [(at: Date, used: Double)]] = [:]
    private var queue: [Nhac] = []
    private var panel: NhacPanel?

    /// Gọi sau mỗi lần có số mới.
    func check(_ st: [QuotaService: QuotaState], _ now: Date = Date()) {
        for (s, x) in st where x.kind == .ok { for w in x.windows where w.name.hasPrefix("Phiên") && !w.stale(now) {
            let k = Nhac.key(s, w); var p = past[k] ?? []
            if let l = p.last { if w.used < l.used - 5 { p = [] } else if x.at <= l.at { continue } }      // tụt xuống là phiên mới
            p.append((x.at, w.used)); past[k] = p.filter { now.timeIntervalSince($0.at) < 3600 }
        } }
        guard Store.shared.config.quotaWarn else { queue = []; return }
        var m = Store.shared.config.quotaMarks; let new = Nhac.step(st, &m, now) { self.past[$0].flatMap(Nhac.eta) }
        if m != Store.shared.config.quotaMarks { Store.shared.config.quotaMarks = m }
        for n in new { queue.removeAll { $0.key == n.key }; queue.append(n) }
        pump(now)
    }
    /// Đang quay, đang tập trung hay rời máy thì để dành, xong mới nhắc.
    private var busy: Bool { Capture.shared.on || Voice.shared.on || Focus.shared.active || Popup.shared.isOpen || CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: CGEventType(rawValue: ~0)!) > 90 }
    func pump(_ now: Date = Date()) {
        queue.removeAll { $0.until.map { $0.timeIntervalSince(now) < 300 } ?? false }
        guard panel == nil, !queue.isEmpty, !busy else { return }
        show(queue.removeFirst())
    }
    func show(_ n: Nhac) {
        panel?.end()
        let c = Store.shared.config, all = c.petsHidden ? [] : c.pets, p = all.isEmpty ? nil : all[c.quotaTurn % all.count]
        if !all.isEmpty { Store.shared.config.quotaTurn = (c.quotaTurn + 1) % all.count }
        panel = NhacPanel(n, p) { [weak self] open in
            self?.panel = nil; if open { AppDelegate.shared.openQuota() }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) { self?.pump() }
        }
    }
    func sample(_ t: String) {
        if t == "that" { // đi đúng đường thật: hai lần có số mới, lần hai không được nhắc lại
            func st(_ u: Double) -> [QuotaService: QuotaState] { [.claude: .init(kind: .ok, windows: [.init(name: "Phiên 5 giờ", used: u, resets: Date() + 9000)], at: Date())] }
            check(st(81)); print("NHAC", panel != nil, queue.count, Store.shared.config.quotaMarks.values.map(\.level)); panel?.end(); check(st(84)); print("NHAC", panel != nil, queue.count); fflush(stdout); return
        }
        if t == "bam" { sample("20"); DispatchQueue.main.asyncAfter(deadline: .now() + 2) { self.panel?.end(true) }; return }      // giả bấm vào lời nhắc
        let n = Date(), r = n + 6300, w = QuotaWindow(name: t == "tuan" ? "Tuần này" : "Phiên 5 giờ", used: t == "5" ? 95 : 80, resets: t == "tuan" ? n + 200_000 : r)
        show(t == "ve" ? .init(kind: .back, key: "", title: "Claude dùng lại được rồi", note: "Phiên 5 giờ mới vừa bắt đầu.", used: 0, until: nil)
             : .init(kind: t == "5" ? .last : .low, key: "", title: Nhac.title(.claude, w), note: Nhac.note(w, t == "tuan" ? nil : t == "5" ? n + 600 : n + 2400, n), used: w.used, until: w.resets))
    }
}

final class NhacPanel: NSPanel {
    static let size = CGSize(width: 440, height: 190)
    private var done: ((Bool) -> Void)?
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    init(_ n: Nhac, _ pet: PetData?, done: @escaping (Bool) -> Void) {
        self.done = done
        let z = Self.size, m = NSEvent.mouseLocation, s = NSScreen.screens.first { $0.frame.contains(m) } ?? NSScreen.screens[0]
        super.init(contentRect: NSRect(x: s.frame.midX - z.width / 2, y: s.frame.minY + AppDelegate.shared.dockTop(on: s), width: z.width, height: z.height), styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        isOpaque = false; backgroundColor = .clear; hasShadow = false; hidesOnDeactivate = false; isMovable = false; isReleasedWhenClosed = false; animationBehavior = .none
        level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.dockWindow)) + 2); collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenAuxiliary]
        title = "Dock Studio"
        let t0 = Date(), scale = s.backingScaleFactor, h = FirstClickView(rootView: TimelineView(.animation) { [weak self] c in
            NhacView(n: n, pet: pet, e: max(0, c.date.timeIntervalSince(t0)), scale: scale, calm: Motion.reduced) { self?.end(true) }
        })
        h.loose(); contentView = h; orderFrontRegardless()
        NSAccessibility.post(element: NSApp as Any, notification: .announcementRequested, userInfo: [.announcement: "\(n.title). \(n.note)", .priority: NSAccessibilityPriorityLevel.medium.rawValue])
        DispatchQueue.main.asyncAfter(deadline: .now() + NhacView.length) { [weak self] in self?.end() }
    }
    func end(_ open: Bool = false) { guard let d = done else { return }; done = nil; orderOut(nil); contentView = nil; close(); d(open) }
}

struct NhacView: View {
    static let length = 8.0
    var n: Nhac, pet: PetData?, e: Double, scale: Double, calm: Bool, tap: () -> Void
    private func pop(_ x: Double) -> Double { let u = x.clamped(0, 1) - 1; return 1 + 2.2 * u * u * u + 1.2 * u * u }
    var body: some View {
        let L = Self.length, off = ((e - L + 0.75) / 0.25).clamped(0, 1), sink = ((e - L + 0.5) / 0.4).clamped(0, 1)
        let up = calm ? 1 : pop(e / 0.45) - sink * sink, b = calm ? 1 : pop((e - 0.4) / 0.35) * (1 - off), a = calm ? (e / 0.3).clamped(0, 1) * (1 - off) : b.clamped(0, 1)
        HStack(alignment: .bottom, spacing: 2) {
            if let p = pet { creature(p).offset(y: (1 - up) * 112).opacity(calm ? a : 1) }
            bubble.scaleEffect(max(0.001, b), anchor: pet == nil ? .bottom : .bottomLeading).opacity(a).padding(.bottom, pet == nil ? 18 : 34)
        }.padding(.horizontal, 20).frame(width: NhacPanel.size.width, height: NhacPanel.size.height, alignment: pet == nil ? .bottom : .bottomLeading).clipped().environment(\.colorScheme, .light)
            .onTapGesture(perform: tap).accessibilityElement(children: .combine).accessibilityAddTraits(.isButton)
    }
    private func creature(_ p: PetData) -> some View {
        Canvas { g, _ in
            let k = 1.35; g.translateBy(x: 62, y: 100); g.scaleBy(x: k, y: k)
            Critter(kind: p.kind, pose: .make(n.kind == .back ? .happy : .sit, p.kind), t: e, look: 0.05 * sin(e * 1.6), mouth: n.kind == .back ? 1 : 0, wag: 0.6, young: 1 - p.growth, res: scale * k * Critter.unit * 1.2).draw(g)
        }.frame(width: 124, height: 106)
    }
    private var bubble: some View {
        let W = 236.0, back = Color(hex: 0xF6E8DA)
        return VStack(alignment: .leading, spacing: 6) {
            Text(n.title).font(.system(size: 14.5, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.75)
            if n.kind != .back { ZStack(alignment: .leading) { Capsule().fill(.black.opacity(0.1)); Capsule().fill(Color(hex: n.kind == .last ? 0xD0342A : 0xC85A30)).frame(width: W * min(1, n.used / 100)) }.frame(width: W, height: 6) }
            Text(n.note).font(.system(size: 12.5)).foregroundStyle(.black.opacity(0.62)).fixedSize(horizontal: false, vertical: true)
        }.frame(width: W, alignment: .leading).padding(.horizontal, 15).padding(.vertical, 12).foregroundStyle(Color(hex: 0x231A14))
            .background {
                ZStack(alignment: .bottomLeading) {
                    RoundedRectangle(cornerRadius: 16, style: .continuous).fill(back)
                    if pet != nil { Path { p in p.move(to: CGPoint(x: 0, y: 0)); p.addLine(to: CGPoint(x: -9, y: 9)); p.addLine(to: CGPoint(x: 6, y: 16)); p.closeSubpath() }.fill(back).frame(width: 1, height: 1).offset(x: 1, y: -36) }
                }.compositingGroup().shadow(color: .black.opacity(0.28), radius: 12, y: 5)
            }
    }
}
