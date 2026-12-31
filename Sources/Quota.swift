import AppKit
import SwiftUI

// Hạn mức Claude và Codex. Dock Studio không đọc mã đăng nhập: nó hỏi chính công cụ dòng lệnh đã cài trên máy, công cụ đó tự dùng đăng nhập của mình.

struct QuotaWindow: Identifiable, Equatable {
    var name: String, used: Double, resets: Date?, raw = ""      // used: 0...100; raw: giờ làm mới không đọc được thì giữ nguyên chữ
    var id: String { name }
    /// Qua giờ làm mới thì con số cũ không còn đúng.
    func stale(_ now: Date) -> Bool { resets.map { $0 <= now } ?? false }
}

enum QuotaService: String, CaseIterable, Identifiable {
    case claude, codex
    var id: String { rawValue }
    var title: String { self == .claude ? "Claude" : "Codex" }
    var color: Color { Color(hex: self == .claude ? 0xF0906A : 0x4FC3B0) }
    /// Màu thanh: đậm hơn trên nền sáng, đỏ khi sắp cạn. Giao diện kính theo sáng tối của máy.
    func bar(_ v: Double, _ t: Theme) -> Color {
        let light = t.scheme.map { $0 == .light } ?? (NSApp?.effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]) == .aqua)
        return v >= 90 ? Color(hex: light ? 0xD0342A : 0xFF5A4D) : light ? Color(hex: self == .claude ? 0xC85A30 : 0x16806F) : color
    }
    var tool: String { self == .claude ? "Claude Code" : "Codex" }
    var page: URL { URL(string: self == .claude ? "https://claude.ai/settings/usage" : "https://chatgpt.com/codex/settings/usage")! }
    /// App mở từ Finder không có PATH của terminal, nên phải tự tìm.
    var path: String? {
        let h = NSHomeDirectory(), dirs = ["\(h)/.local/bin", "/opt/homebrew/bin", "/usr/local/bin", "\(h)/.npm-global/bin", "\(h)/.bun/bin", "\(h)/.volta/bin", "\(h)/.claude/local"], fm = FileManager.default
        var all = dirs.map { "\($0)/\(rawValue)" }
        let nvm = "\(h)/.nvm/versions/node"; all += ((try? fm.contentsOfDirectory(atPath: nvm)) ?? []).sorted { $0.compare($1, options: .numeric) == .orderedDescending }.map { "\(nvm)/\($0)/bin/\(rawValue)" }
        if self == .codex { for a in ["/Applications", "\(h)/Applications"] { all += ["\(a)/ChatGPT.app/Contents/Resources/codex-cli/bin/codex", "\(a)/Codex.app/Contents/Resources/codex", "\(a)/ChatGPT.app/Contents/Resources/codex"] } }
        return all.first { var d: ObjCBool = false; return fm.isExecutableFile(atPath: $0) && fm.fileExists(atPath: $0, isDirectory: &d) && !d.boolValue }
    }
}

struct QuotaState: Equatable {
    enum Kind { case waiting, missing, signedOut, empty, failed, ok }
    var kind = Kind.waiting, windows: [QuotaWindow] = [], at = Date.distantPast
    /// Cửa sổ sắp cạn nhất, để hiện trên dock.
    func tight(_ now: Date = Date()) -> QuotaWindow? { windows.filter { !$0.stale(now) }.max { $0.used < $1.used } }
    /// Không có trên máy hoặc chưa đăng nhập, tức là người dùng không dùng tới.
    var unused: Bool { kind == .missing || kind == .signedOut }
}

/// Một số trên thẻ ở dock.
struct QuotaItem: Identifiable {
    var service: QuotaService, short: String, title: String, window: QuotaWindow?
    var id: String { title }
    /// Dùng cả hai dịch vụ thì mỗi bên một số, lấy cửa sổ sắp cạn nhất. Chỉ dùng một thì hiện phiên 5 giờ và tuần của bên đó.
    static func list(_ st: [QuotaService: QuotaState], _ now: Date) -> [QuotaItem] {
        let used = QuotaService.allCases.filter { !(st[$0]?.unused ?? false) }
        if used.count == 1, let s = used.first, let x = st[s], x.kind == .ok, let a = x.windows.first(where: { $0.name.hasPrefix("Phiên") }) {
            // Phiên vừa hết giờ thì bắt đầu lại từ 0, chờ lần hỏi kế tiếp.
            let p = a.stale(now) ? QuotaWindow(name: a.name, used: 0, resets: nil) : a
            let w = x.windows.filter { !$0.name.hasPrefix("Phiên") && !$0.stale(now) }.max { $0.used < $1.used }
            return [.init(service: s, short: "5 giờ", title: "\(s.title) 5 giờ", window: p), .init(service: s, short: "Tuần", title: "\(s.title) tuần", window: w)]
        }
        return QuotaService.allCases.map { .init(service: $0, short: $0.title, title: $0.title, window: st[$0]?.tight(now)) }
    }
}

@Observable final class Quota {
    static let shared = Quota()
    var state: [QuotaService: QuotaState] = [:]
    var busy = false
    @ObservationIgnored private var last = Date.distantPast
    @ObservationIgnored private let demo = ProcessInfo.processInfo.environment["BEN_QUOTA"]
    subscript(_ s: QuotaService) -> QuotaState { state[s] ?? QuotaState() }

    /// Gọi mỗi nửa phút khi thẻ đang ở trên dock. Hỏi mười phút một lần, đã dùng từ 70% thì ba phút, hoặc ngay khi vừa tới giờ làm mới.
    func tick() {
        let now = Date(), due = state.values.contains { $0.at < now.addingTimeInterval(-60) && $0.windows.contains { $0.stale(now) } }
        // Sắp hết thì hỏi dày hơn để nhắc kịp.
        let hot = state.values.contains { $0.windows.contains { $0.used >= 70 && $0.used < 100 && !$0.stale(now) } }
        if now.timeIntervalSince(last) > (hot ? 180 : 600) || due && now.timeIntervalSince(last) > 60 { refresh() }
        Nhacker.shared.pump()
    }
    func opened() { if Date().timeIntervalSince(last) > 60 { refresh() } }
    func refresh() {
        guard !busy else { return }; last = Date()
        if demo != nil { sample(); return }
        busy = true
        let g = DispatchGroup()
        for s in QuotaService.allCases { DispatchQueue.global(qos: .utility).async(group: g) {
            let r = s == .claude ? Self.claude() : Self.codex()
            DispatchQueue.main.async {
                // Mất mạng một lúc thì giữ số cũ, chưa quá một giờ.
                if r.kind == .failed, let o = self.state[s], o.kind == .ok, Date().timeIntervalSince(o.at) < 3600 { return }
                self.state[s] = r
            }
        } }
        g.notify(queue: .main) { self.busy = false; Nhacker.shared.check(self.state) }
    }
    func sample() {
        let n = Date()
        if demo == "claude" { state = [.claude: .init(kind: .ok, windows: [.init(name: "Phiên 5 giờ", used: 19, resets: n + 14_000), .init(name: "Tuần này", used: 59, resets: n + 220_000)], at: n), .codex: .init(kind: .missing, at: n)]; return }
        state = [.claude: .init(kind: .ok, windows: [.init(name: "Phiên 5 giờ", used: 42, resets: n + 7900), .init(name: "Tuần này", used: 18, resets: n + 320_000)], at: n),
                 .codex: .init(kind: .ok, windows: [.init(name: "Phiên 5 giờ", used: 67, resets: n + 3900), .init(name: "Tuần này", used: 31, resets: n + 210_000)], at: n)]
    }

    // MARK: Hỏi công cụ

    private static func start(_ path: String, _ args: [String]) -> (p: Process, i: FileHandle, o: FileHandle)? {
        let p = Process(), i = Pipe(), o = Pipe(), h = NSHomeDirectory(); p.executableURL = URL(fileURLWithPath: path); p.arguments = args
        let dir = Store.dir.appendingPathComponent("han-muc"); try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true); p.currentDirectoryURL = dir
        p.environment = ["HOME": h, "USER": NSUserName(), "LANG": "en_US.UTF-8", "TERM": "dumb", "TMPDIR": NSTemporaryDirectory(), "PATH": "\((path as NSString).deletingLastPathComponent):/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin"]
        p.standardInput = i; p.standardOutput = o; p.standardError = FileHandle.nullDevice
        _ = fcntl(i.fileHandleForWriting.fileDescriptor, F_SETNOSIGPIPE, 1)
        guard (try? p.run()) != nil else { return nil }
        DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + 25) { if p.isRunning { p.terminate() } }
        return (p, i.fileHandleForWriting, o.fileHandleForReading)
    }
    private static func run(_ path: String, _ args: [String]) -> Data? {
        guard let r = start(path, args) else { return nil }
        try? r.i.close(); let d = try? r.o.readToEnd(); r.p.waitUntilExit(); return d
    }

    /// `claude -p /usage` là lệnh nội bộ, không gửi câu nào cho mô hình nên không tốn hạn mức.
    private static func claude() -> QuotaState {
        guard let x = QuotaService.claude.path else { return .init(kind: .missing, at: Date()) }
        guard let d = run(x, ["-p", "/usage", "--output-format", "json", "--setting-sources", "", "--strict-mcp-config", "--no-session-persistence"]),
              let j = try? JSONSerialization.jsonObject(with: d) as? [String: Any], let t = j["result"] as? String else { return .init(kind: .failed, at: Date()) }
        let w = readClaude(t); if !w.isEmpty { return .init(kind: .ok, windows: w, at: Date()) }
        let a = run(x, ["auth", "status", "--json"]).flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: Any] }
        return .init(kind: a?["loggedIn"] as? Bool == false ? .signedOut : .empty, at: Date())
    }
    /// Các dòng dạng "Current session: 12% used · resets 3pm (Asia/Saigon)".
    static func readClaude(_ t: String, now: Date = Date()) -> [QuotaWindow] {
        var out: [QuotaWindow] = []
        let lines = t.split(whereSeparator: \.isNewline).map(String.init)
        for (n, l) in lines.enumerated() {
            guard let r = l.range(of: #"([0-9]+(\.[0-9]+)?)% used"#, options: .regularExpression), let v = Double(l[r].dropLast(6)) else { continue }
            var head = String(l[..<r.lowerBound]); if !head.contains("Current"), n > 0 { head = lines[n - 1] }       // có bản in tên và số ở hai dòng
            let name: String
            if head.contains("Current session") { name = "Phiên 5 giờ" }
            else if head.contains("Current week") {
                let q = head.range(of: #"\(([^)]*)\)"#, options: .regularExpression).map { String(head[$0].dropFirst().dropLast()) } ?? "all models"
                name = q == "all models" ? "Tuần này" : "Tuần này, " + q.replacingOccurrences(of: " only", with: "")
            } else { continue }
            var tail = String(l[r.upperBound...]); if !tail.contains("eset"), n + 1 < lines.count, lines[n + 1].contains("eset") { tail = lines[n + 1] }
            let raw = tail.range(of: #"[Rr]esets?\s+(at\s+)?"#, options: .regularExpression).map { String(tail[$0.upperBound...]).trimmingCharacters(in: .whitespaces) } ?? ""
            if !out.contains(where: { $0.name == name }) { out.append(.init(name: name, used: min(100, v), resets: when(raw, now), raw: raw)) }
        }
        return out
    }
    /// "3pm (Asia/Saigon)", "Jan 3 at 3:30pm (Asia/Saigon)", "Jan 3, 2027 at 6am (Asia/Saigon)".
    static func when(_ s: String, _ now: Date) -> Date? {
        guard let m = try? NSRegularExpression(pattern: #"^(?:([A-Z][a-z]{2})[a-z]* (\d{1,2})(?:, \d{4})?(?:,? at|,)? )?(\d{1,2})(?::(\d{2}))? ?([ap]m)(?: \(([^)]+)\))?"#).firstMatch(in: s, range: NSRange(s.startIndex..., in: s)) else { return nil }
        func g(_ i: Int) -> String? { Range(m.range(at: i), in: s).map { String(s[$0]) } }
        var c = Calendar(identifier: .gregorian); if let z = g(6), let tz = TimeZone(identifier: z) { c.timeZone = tz }
        guard let h0 = g(3).flatMap(Int.init) else { return nil }
        let h = h0 % 12 + (g(5) == "pm" ? 12 : 0), mi = g(4).flatMap(Int.init) ?? 0
        guard let mo = g(1) else { return c.nextDate(after: now, matching: DateComponents(hour: h, minute: mi), matchingPolicy: .nextTime) }
        guard let k = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"].firstIndex(of: mo), let day = g(2).flatMap(Int.init) else { return nil }
        return c.nextDate(after: now.addingTimeInterval(-3600), matching: DateComponents(month: k + 1, day: day, hour: h, minute: mi), matchingPolicy: .nextTime)
    }

    /// `codex app-server` nói chuyện bằng JSON từng dòng. Chỉ gọi hai lệnh: chào, và đọc hạn mức.
    private static func codex() -> QuotaState {
        guard let x = QuotaService.codex.path else { return .init(kind: .missing, at: Date()) }
        guard let r = start(x, ["app-server"]) else { return .init(kind: .failed, at: Date()) }
        defer { try? r.i.close(); DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + 2) { if r.p.isRunning { r.p.terminate() } } }
        func send(_ o: [String: Any]) { if let d = try? JSONSerialization.data(withJSONObject: o) { try? r.i.write(contentsOf: d + Data([10])) } }
        let v = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1"
        send(["id": 1, "method": "initialize", "params": ["clientInfo": ["name": "dock_studio", "title": "Dock Studio", "version": v]]])
        var buf = Data()
        while true {
            let d = r.o.availableData; if d.isEmpty { return .init(kind: .failed, at: Date()) }; buf += d
            while let n = buf.firstIndex(of: 10) {
                let line = buf[buf.startIndex..<n]; buf = Data(buf[(n + 1)...])
                guard let j = try? JSONSerialization.jsonObject(with: line) as? [String: Any], let id = j["id"] as? Int, j["method"] == nil else { continue }
                if id == 1 { send(["method": "initialized"]); send(["id": 2, "method": "account/rateLimits/read", "params": ["excludeResetCreditDetails": true]]) }
                else if id == 2 { return readCodex(j) }
            }
        }
    }
    static func readCodex(_ j: [String: Any]) -> QuotaState {
        if let e = j["error"] as? [String: Any] { let m = (e["message"] as? String ?? "").lowercased(); return .init(kind: m.contains("auth") || m.contains("log") || m.contains("sign") ? .signedOut : .failed, at: Date()) }
        let l = (j["result"] as? [String: Any])?["rateLimits"] as? [String: Any]
        let w = ["primary", "secondary"].compactMap { k -> QuotaWindow? in
            guard let q = l?[k] as? [String: Any], let u = (q["usedPercent"] as? NSNumber)?.doubleValue else { return nil }
            return .init(name: span((q["windowDurationMins"] as? NSNumber)?.intValue), used: u.clamped(0, 100), resets: (q["resetsAt"] as? NSNumber).map { Date(timeIntervalSince1970: $0.doubleValue) })
        }
        return .init(kind: w.isEmpty ? .empty : .ok, windows: w, at: Date())
    }
    static func span(_ m: Int?) -> String {
        guard let m, m > 0 else { return "Hạn mức" }
        return m == 10080 ? "Tuần này" : m < 1440 ? "Phiên \(max(1, m / 60)) giờ"  : "Trong \(m / 1440) ngày"
    }

    /// Mở Terminal với lệnh đăng nhập của chính công cụ đó. Người dùng tự đăng nhập trong đấy.
    static func signIn(_ s: QuotaService) {
        guard let x = s.path else { return }
        let u = FileManager.default.temporaryDirectory.appendingPathComponent("dang-nhap-\(s.rawValue).command"), q = x.replacingOccurrences(of: "'", with: "'\\''")
        try? "#!/bin/zsh\nclear\n'\(q)' \(s == .claude ? "auth login" : "login")\n".write(to: u, atomically: true, encoding: .utf8)
        try? FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: u.path); NSWorkspace.shared.open(u)
    }
    static func left(_ d: Date?, _ now: Date = Date()) -> String {
        guard let d else { return "" }; let m = Int((d.timeIntervalSince(now) / 60).rounded(.up))
        return m <= 0 ? "đang làm mới" : m < 60 ? "\(m) phút" : m < 48 * 60 ? "\(m / 60) giờ" + (m < 600 && m % 60 > 0 ? " \(m % 60) phút" : "") : "\(m / 1440) ngày"
    }
}

// MARK: - Thẻ trên dock

extension WidgetTile {
    /// Chỉ có một dịch vụ thì không cần màu riêng để phân biệt: dùng màu chữ của theme cho dễ thấy trên mọi nền.
    private func tone(_ x: QuotaItem) -> Color {
        let v = x.window?.used ?? 0
        return x.short == x.service.title ? tone(x.service, v) : v >= 90 ? Color(hex: 0xFF6A4D) : look.ink
    }
    private func tone(_ s: QuotaService, _ v: Double) -> Color { hot == .clear ? look.ink.opacity(s == .claude ? 1 : 0.6) : s.bar(v, theme) }
    private func percent(_ w: QuotaWindow?) -> String { w.map { "\(Int($0.used.rounded()))" } ?? "--" }
    private func dial(_ x: QuotaItem) -> some View {
        let w = x.window
        return ZStack {
            Ring(v: (w?.used ?? 0) / 100, color: tone(x).opacity(w == nil ? 0 : 1), base: look.ink.opacity(0.18), w: 4 * k)
            VStack(spacing: -1 * k) { Text(percent(w)).font(f(12.5, .semibold)).monospacedDigit(); Text(x.short).font(f(7.5, .semibold)).foregroundStyle(look.sub) }
        }.frame(width: 44 * k, height: 44 * k)
    }
    private func line(_ v: Double, _ c: Color) -> some View {
        GeometryReader { g in ZStack(alignment: .leading) { Capsule().fill(look.ink.opacity(0.18)); if v > 0 { Capsule().fill(c).frame(width: max(g.size.height, g.size.width * (v / 100).clamped(0, 1))) } } }.frame(height: 5 * k)
    }
    @ViewBuilder var quota: some View {
        TimelineView(.everyMinute) { t in
            let q = Quota.shared, all = QuotaItem.list(q.state, t.date)
            switch span {
            case 1:
                ZStack {
                    ForEach(Array(all.enumerated()), id: \.offset) { i, x in
                        Ring(v: (x.window?.used ?? 0) / 100, color: tone(x).opacity(x.window == nil ? 0 : 1), base: look.ink.opacity(0.18), w: 5 * k).padding(Double(i) * 7 * k)
                    }
                }.frame(width: 42 * k, height: 42 * k)
            case 2: HStack(spacing: 0) { ForEach(all) { dial($0).frame(maxWidth: .infinity) } }.padding(.horizontal, 4 * k)
            case 3:
                VStack(spacing: 7 * k) { ForEach(all) { x in let w = x.window
                    HStack(spacing: 7 * k) {
                        Text(x.short).font(f(11.5, .semibold)).frame(width: 42 * k, alignment: .leading)
                        line(w?.used ?? 0, tone(x))
                        Text(w == nil ? "--" : percent(w) + "%").font(f(11.5, .semibold)).monospacedDigit().frame(width: 34 * k, alignment: .trailing)
                    }
                } }.padding(.horizontal, 11 * k)
            default:
                HStack(spacing: 14 * k) { ForEach(all) { x in let s = x.service, w = x.window
                    VStack(alignment: .leading, spacing: 4 * k) {
                        HStack { Text(x.title).lineLimit(1).minimumScaleFactor(0.8); Spacer(minLength: 0); Text(w == nil ? "--" : percent(w) + "%").monospacedDigit() }.font(f(12, .semibold))
                        line(w?.used ?? 0, tone(x))
                        Text(w.map { $0.resets == nil ? ($0.used == 0 ? "Vừa làm mới" : $0.name) : "Còn " + Quota.left($0.resets, t.date) } ?? note(q[s].kind)).font(f(10)).foregroundStyle(look.sub).minimumScaleFactor(0.8)
                    }.frame(maxWidth: .infinity)
                } }.padding(.horizontal, 11 * k)
            }
        }
    }
    private func note(_ s: QuotaState.Kind) -> String { switch s { case .waiting: "Đang hỏi"; case .missing: "Chưa cài"; case .signedOut: "Chưa đăng nhập"; case .empty, .ok: "Chưa có số"; case .failed: "Không hỏi được" } }
}

// MARK: - Bảng

struct QuotaPanel: Seen {
    var seen: some View {
        let q = Quota.shared, ok = QuotaService.allCases.filter { q[$0].kind == .ok }, list = ok.isEmpty ? QuotaService.allCases : QuotaService.allCases.filter { q[$0].kind != .missing }
        VStack(alignment: .leading, spacing: 16) {
            ForEach(list) { s in
                let x = q[s]
                VStack(alignment: .leading, spacing: 11) {
                    HStack { Text(s.title).font(.system(size: 15, weight: .semibold)); Spacer(); Button("Xem trên web") { NSWorkspace.shared.open(s.page); Popup.shared.close() }.buttonStyle(Ghost(pad: 4)).font(.system(size: 12)) }
                    if x.windows.isEmpty { empty(s, x.kind) } else { ForEach(x.windows) { row($0, s) } }
                }
                if s != list.last { Divider() }
            }
            HStack {
                Text(q.busy ? "Đang hỏi…" : q.state.values.map(\.at).max().map { "Cập nhật lúc \(VN.time($0))" } ?? "").font(.system(size: 11.5)).foregroundStyle(Theme.dim)
                Spacer(); Button { q.refresh() } label: { Image(systemName: "arrow.clockwise").font(.system(size: 12, weight: .semibold)) }.buttonStyle(Ghost(pad: 5)).disabled(q.busy).help("Hỏi lại").accessibilityLabel("Hỏi lại")
            }
        }.frame(width: 290).onAppear { q.opened() }
    }
    private func row(_ w: QuotaWindow, _ s: QuotaService) -> some View {
        TimelineView(.everyMinute) { t in
            let old = w.stale(t.date), v = old ? 0 : w.used
            VStack(spacing: 5) {
                HStack { Text(w.name).font(.system(size: 13, weight: .medium)); Spacer(); Text(old ? "Vừa làm mới" : "Đã dùng \(Int(v.rounded()))%").font(.system(size: 12.5)).monospacedDigit() }
                GeometryReader { g in ZStack(alignment: .leading) { Capsule().fill(.primary.opacity(0.14)); if v > 0 { Capsule().fill(s.bar(v, Store.shared.theme)).frame(width: max(6, g.size.width * v / 100)) } } }.frame(height: 6)
                if !old { Text(w.resets.map { "Làm mới \(day($0, t.date)), còn \(Quota.left($0, t.date))" } ?? (w.raw.isEmpty ? "" : "Làm mới: \(w.raw)")).font(.system(size: 11.5)).foregroundStyle(Theme.dim).frame(maxWidth: .infinity, alignment: .leading) }
            }
        }
    }
    private func day(_ d: Date, _ now: Date) -> String { let c = Calendar.current, x = c.dateComponents([.day, .month], from: d); return c.isDate(d, inSameDayAs: now) ? "lúc \(VN.time(d))" : "\(VN.time(d)) ngày \(x.day!)/\(x.month!)" }
    @ViewBuilder private func empty(_ s: QuotaService, _ k: QuotaState.Kind) -> some View {
        let t = switch k {
        case .waiting: "Đang hỏi \(s.tool)…"
        case .missing: s == .claude ? "Máy này chưa cài Claude Code. Số hạn mức lấy qua công cụ đó." : "Máy này chưa có Codex hoặc app ChatGPT. Số hạn mức lấy qua công cụ đó."
        case .signedOut: s == .claude ? "Claude Code trên máy này chưa đăng nhập. App Claude dùng đăng nhập riêng, nên cần đăng nhập thêm một lần trong Terminal." : "Codex trên máy này chưa đăng nhập."
        case .empty, .ok: "Tài khoản này không có hạn mức theo phiên hoặc theo tuần để hiện."
        case .failed: "Chưa hỏi được \(s.tool). Dock Studio sẽ thử lại sau." }
        Text(t).font(.system(size: 13)).foregroundStyle(Theme.dim).fixedSize(horizontal: false, vertical: true)
        if k == .signedOut { Button("Đăng nhập trong Terminal") { Quota.signIn(s); Popup.shared.close() } }
    }
}
