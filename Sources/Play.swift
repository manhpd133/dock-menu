import SwiftUI

/// Trò chơi của thú. Mỗi trò có đồ chơi và cách kết thúc riêng; con nào đang thức thì cùng chơi.
enum PlayKind: String, CaseIterable, Identifiable {
    case ball, wand, butterfly, bubbles, hide, dance
    case tag        // hai con tự rủ nhau đuổi, không có trong danh sách chọn
    static let menu: [PlayKind] = [.ball, .wand, .butterfly, .bubbles, .hide, .dance]
    var id: String { rawValue }
    var title: String { switch self { case .ball: "Ném bóng"; case .wand: "Cần câu"; case .butterfly: "Đuổi bướm"; case .bubbles: "Bong bóng"; case .hide: "Trốn tìm"; case .dance: "Nhảy múa"; case .tag: "Đuổi nhau" } }
    var symbol: String { switch self { case .ball: sign("tennisball", "circle.circle"); case .wand: "wand.and.rays"; case .butterfly: "camera.macro"; case .bubbles: sign("bubbles.and.sparkles", "sparkles"); case .hide: "eyes"; case .dance: "music.note"; case .tag: "hare" } }
    var note: String { switch self { case .ball: "Chạy theo, tha bóng về"; case .wand: "Rê chuột trên dock để nhử"; case .butterfly: "Rình bướm, bướm đậu lên mũi"; case .bubbles: "Nhảy lên làm vỡ"; case .hide: "Bấm vào lúc thú ló đầu"; case .dance: "Cả đàn nhún theo nhịp"; case .tag: "" } }
}

struct Bubble: Identifiable { var id: Int; var x: Double; var y: Double; var r: Double; var up: Double; var pop = -1.0 }
struct Note: Identifiable { var id: Int; var x: Double; var y: Double; var t = 0.0 }

struct Game {
    var kind: PlayKind, lead: String, user: Bool        // user: do người bấm, nên giữ dock hiện tới khi xong
    var left: Double, t = 0.0
    var x = 0.0, y = 0.0, vx = 0.0, vy = 0.0, spin = 0.0 // món đồ chơi chính
    var home = 0.0, stage = 0, round = 0, wait = 0.0
    var bubbles: [Bubble] = [], notes: [Note] = [], made = 0
}

extension Pets {
    /// Bắt đầu một trò. Đang chơi trò khác thì đổi luôn sang trò mới.
    func play(_ id: String, _ kind: PlayKind = .ball, user: Bool = true) {
        guard let a = actor(id), a.act != .held else { return }
        endGame(cheer: false)
        if user { care(id, joy: 32, rest: -7, bond: 3); a.cared = true }
        if Motion.reduced { set(a, .happy, 2); return }
        let k = size, d: Double = a.x > (lo + hi) / 2 ? -1 : 1
        var g = Game(kind: kind, lead: id, user: user, left: 14)
        switch kind {
        case .ball: g.home = a.x; g.left = 26; toss(&g, d, k)
        case .wand: g.left = 14; g.x = (a.x + d * 60 * k).clamped(lo, hi); g.y = 52 * k
        case .butterfly: g.left = 15; g.x = d > 0 ? lo : hi; g.y = 96 * k
        case .bubbles: g.left = 16; g.x = a.x
        case .hide: g.left = 24
        case .dance: g.left = 8
        case .tag: g.left = 8; g.stage = 0 }
        game = g
        for b in actors where b === a || kind != .hide && [.idle, .sit, .lie, .walk, .run, .happy].contains(b.act) && (user || kind == .tag) { if user { b.cared = true }; b.roll = 0; set(b, .play, 99) }
    }
    private func toss(_ g: inout Game, _ d: Double, _ k: Double) { g.stage = 0; g.x = g.home; g.y = 40 * k; g.vx = d * .random(in: 190...330) * k; g.vy = .random(in: 150...210) * k; g.wait = 0 }
    func endGame(cheer: Bool = true) {
        guard let g = game else { return }; game = nil
        for a in actors where a.act == .play { a.sinkTo = 0; if cheer { set(a, g.user ? .happy : .sit, g.user ? 1.9 : 3) } else { a.cared = false; set(a, .idle, 0.6) } }
    }

    /// Đồ chơi chuyển động.
    func stepGame(_ dt: Double, _ mouse: CGPoint) {
        guard var g = game else { return }
        guard let a = actor(g.lead), a.act == .play else { endGame(cheer: false); return }
        g.t += dt; g.left -= dt; g.wait -= dt
        let k = size
        switch g.kind {
        case .ball:
            if g.stage == 0 {
                g.vy -= 620 * k * dt; g.x += g.vx * dt; g.y += g.vy * dt; g.vx *= exp(-dt * 0.4)
                let r = 5.5 * k; if g.y < r { g.y = r; if g.vy < -40 * k { g.vy *= -0.56; g.vx *= 0.85 } else { g.vy = 0; g.vx *= exp(-dt * 1.8) } }
                if g.x < lo { g.x = lo; g.vx = abs(g.vx) * 0.8 }; if g.x > hi { g.x = hi; g.vx = -abs(g.vx) * 0.8 }
                g.spin += g.vx * dt / (6 * k)
                if g.y < 13 * k, abs(g.x - a.x) < 25 * scale(a), g.t > 0.35, g.wait < 0 {
                    if a.kind.fetches { g.stage = 1 } else { // con không tha đồ thì ủi bóng đi tiếp
                        g.round += 1; g.wait = 0.7; g.vx = (a.x > (lo + hi) / 2 && a.turn > 0 ? -1 : a.x < (lo + hi) / 2 && a.turn < 0 ? 1 : a.turn) * .random(in: 130...230) * k; g.vy = .random(in: 120...190) * k; bump(a); a.hearts.append((0, 0)); if g.round > 5 { game = g; endGame(); return } }
                }
            } else if g.stage == 1 { // ngậm bóng chạy về
                let m = mouth(a), z = scale(a); g.x = m.x + a.turn * 5 * z; g.y = m.y - 4 * z; g.vx = 0
                if abs(a.x - g.home) < 7 * k { g.stage = 2; g.wait = 0.9; g.vy = 60 * k; a.hearts.append((0, 0)); g.round += 1 }
            } else { g.vy -= 620 * k * dt; g.y = max(5.5 * k, g.y + g.vy * dt)
                if g.wait < 0 { if g.round >= 3 || g.left < 5 { game = g; endGame(); return }; g.home = a.x; toss(&g, a.x > (lo + hi) / 2 ? -1 : 1, k) } }
        case .wand:
            let mine = mouse.y > -20 && mouse.y < 330 && mouse.x > lo - 60 && mouse.x < hi + 60
            let tx = mine ? mouse.x.clamped(lo, hi) : (a.home + 150 * k * sin(g.t * 1.3) + 50 * k * sin(g.t * 2.9)).clamped(lo, hi)
            let ty = (g.wait > 0 ? 88 : 46 + 13 * sin(g.t * 3.1)) * k
            g.vx += ((tx - g.x) * 70 - g.vx * 11) * dt; g.vy += ((ty - g.y) * 90 - g.vy * 12) * dt
            g.x += g.vx * dt; g.y += g.vy * dt; g.spin = (g.vx / (300 * k)).clamped(-0.9, 0.9)
            for b in actors where b.act == .play && b.y > 5 && g.wait < 0 && hypot(g.x - mouth(b).x, g.y - b.y - 30 * scale(b)) < 20 * scale(b) { g.wait = 1.1; g.vy = 260 * k; b.hearts.append((0, 0)); g.round += 1 }
        case .butterfly:
            let m = mouth(a)
            var tx = a.x + 95 * k * sin(g.t * 0.9) + 45 * k * sin(g.t * 2.3), ty = (58 + 16 * sin(g.t * 2.7) + 6 * sin(g.t * 7)) * k
            if g.left < 5, g.stage == 0, a.y == 0 { g.stage = 1 }
            if g.stage == 1 { tx = m.x; ty = m.y + 7 * k; if hypot(g.x - tx, g.y - ty) < 4 * k || g.left < 2.9 { g.stage = 2; g.wait = 2.2 } }
            else if g.stage == 2 { g.x = m.x; g.y = m.y + 7 * k; g.vx = 0; g.vy = 0; if g.wait < 0 { g.stage = 3; g.wait = 1.6; a.hearts.append((0, 0)); a.hearts.append((8, -0.2)) } }
            else if g.stage == 3 { tx = g.x + a.turn * 90 * k; ty = 190 * k; if g.wait < 0 { game = g; endGame(); return } }
            else { tx = tx.clamped(lo, hi) }
            if g.stage != 2 { let q = g.stage == 1 ? 9.0 : 4.5; g.vx += ((tx - g.x) * q * 2 - g.vx * q) * dt; g.vy += ((ty - g.y) * q * 2 - g.vy * q) * dt; g.x += g.vx * dt; g.y += g.vy * dt }
        case .bubbles:
            if g.left > 6, g.wait < 0, g.bubbles.count < 9 { g.wait = 0.34; g.made += 1; g.bubbles.append(Bubble(id: g.made, x: (a.home + .random(in: -170...170) * k).clamped(lo, hi), y: 4 * k, r: .random(in: 5...10) * k, up: .random(in: 17...30) * k)) }
            for i in g.bubbles.indices {
                if g.bubbles[i].pop >= 0 { g.bubbles[i].pop += dt; continue }
                g.bubbles[i].y += g.bubbles[i].up * dt; g.bubbles[i].x += 9 * k * sin(g.t * 1.6 + Double(g.bubbles[i].id)) * dt
                let q = g.bubbles[i]; if q.y > 118 * k { g.bubbles[i].pop = 0 }
                for b in actors where b.act == .play && hypot(q.x - b.x - b.turn * 12 * scale(b), q.y - b.y - 34 * scale(b)) < q.r + 13 * scale(b) { g.bubbles[i].pop = 0; g.round += 1; if g.round % 3 == 0 { b.hearts.append((0, 0)) } }
            }
            g.bubbles.removeAll { $0.pop > 0.22 }
            if g.left < 6, g.bubbles.isEmpty { game = g; endGame(); return }
        case .hide:
            // 0 thụt xuống, 1 đổi chỗ dưới dock, 2 ló đầu, 3 bị tìm thấy
            if g.stage == 0 { a.sinkTo = 1; if a.sink > 0.98 { g.stage = 1; g.wait = .random(in: 0.5...0.9); a.x = spot(a); a.turn = a.x > (lo + hi) / 2 ? -1 : 1; a.face = a.turn } }
            else if g.stage == 1 { if g.wait < 0 { g.stage = 2; g.wait = .random(in: 1.7...2.3); a.sinkTo = 0.42; g.round += 1 } }
            else if g.stage == 2, g.wait < 0 { if g.round >= 4 { a.sinkTo = 0; jump(a, 190); game = g; endGame(); return }; g.stage = 0 }
        case .dance:
            let beat = Int(g.t / 0.48); if beat != g.stage { g.stage = beat
                for (i, b) in actors.enumerated() where b.act == .play { if beat % 8 == 7 { jump(b, 185); b.roll = 0.001 } else { jump(b, (beat + i) % 2 == 0 ? 95 : 60) }; if beat % 4 == 0 { b.turn = -b.turn }; if (beat + i) % 2 == 0 { g.made += 1; g.notes.append(Note(id: g.made, x: b.x + .random(in: -16...16) * k, y: 50 * scale(b))) } } }
            for i in g.notes.indices { g.notes[i].t += dt; g.notes[i].y += 24 * k * dt }; g.notes.removeAll { $0.t > 1.5 }
        case .tag:
            let q = actors.filter { $0.act == .play }; if q.count < 2 { game = g; endGame(cheer: false); return }
            if g.wait < 0, abs(q[0].x - q[1].x) < 34 * max(scale(q[0]), scale(q[1])) { g.stage = 1 - g.stage; g.wait = 1.2; jump(q[g.stage], 110); g.x = spot(q[1 - g.stage]) }
            if g.t < dt * 1.5 || g.wait < -2.4 { g.x = spot(q[1 - g.stage]); g.wait = min(g.wait, 0) }
        }
        if g.left <= 0 { game = g; endGame() } else { game = g }
    }

    /// Con thú làm gì trong trò đang chơi: tư thế, vận tốc muốn đạt.
    func act(_ a: PetActor, _ g: Game) -> (Pose.Kind, Double) {
        let k = size, z = scale(a), lead = a.id == g.lead, i = Double(actors.firstIndex { $0 === a } ?? 0)
        func to(_ x: Double, _ near: Double, _ f: Double = 3, _ rest: Pose.Kind = .stand) -> (Pose.Kind, Double) {
            let x = x.clamped(lo, hi), d = x - a.x; guard abs(d) > near else { return (rest, 0) }
            a.face(d > 0 ? 1 : -1, 0.12); return (abs(d) < 26 * z && f < 3 ? .walk : .run, (d > 0 ? 1 : -1) * f * min(1, abs(d) / (34 * z) + 0.35))
        }
        switch g.kind {
        case .ball:
            if g.stage == 1 && lead { return to(g.home, 4, 2.4) }
            if g.stage == 2 { if lead { return (.sit, 0) } }
            if !lead { return to(g.x - (g.x > a.x ? 1 : -1) * (46 + 20 * i) * k, 14, 2.4, .stand) }
            return to(g.x, 15 * z)
        case .wand:
            let d = g.x - a.x; if abs(d) < 30 * z { a.face(d > 0 ? 1 : -1, 0.5); if g.wait < 0, a.rested > 0.55 + 0.25 * i { jump(a, 165 + 30 * hash(Int(g.t * 3), 5)) } }
            return to(g.x - (lead ? 0 : (a.x < g.x ? 1 : -1) * 38 * k), 16 * z, 3, .stand)
        case .butterfly:
            if !lead { a.face(g.x > a.x ? 1 : -1, 0.8); return (.sit, 0) }
            if g.stage == 1 || g.stage == 2 { return (.sit, 0) }
            if g.stage == 3 { a.face(g.x > a.x ? 1 : -1, 0.5); return (.stand, 0) }
            // Rình chậm khi còn xa, tới gần thì vồ
            if abs(g.x - a.x) < 34 * z, a.rested > 1.1 { jump(a, 175) }
            return to(g.x, 22 * z, a.rested < 0.7 ? 0 : 1.5)
        case .bubbles:
            let near = g.bubbles.filter { $0.pop < 0 && $0.y > 8 * k }.min { abs($0.x - a.x) + 90 * hash($0.id, Int(i)) < abs($1.x - a.x) + 90 * hash($1.id, Int(i)) }
            guard let q = near else { return (.sit, 0) }
            if abs(q.x - a.x) < 26 * z, q.y > 40 * z, q.y < 78 * z, a.rested > 0.35 { jump(a, 120 + (q.y - 34 * z) * 1.3) }
            return to(q.x, 14 * z, 2.4)
        case .hide: return (g.stage == 2 ? .happy : .stand, 0)
        case .dance: return (.happy, 0)
        case .tag:
            let q = actors.filter { $0.act == .play }; guard q.count > 1 else { return (.stand, 0) }
            let hunter = a === q[g.stage], o = hunter ? q[1 - g.stage] : q[g.stage]
            return hunter ? to(o.x, 20 * z, g.wait > 0.5 ? 0 : 2.5) : to(g.x, 10, 2.7)
        }
    }
    /// Bấm vào thú lúc nó ló đầu ở trò trốn tìm. Trả về false nếu không phải lúc chơi trò này.
    func found(_ id: String) -> Bool {
        guard let g = game, g.kind == .hide, g.lead == id, let a = actor(id) else { return false }
        if g.stage == 2 { care(id, joy: 10, rest: 0, bond: 2); for i in 0..<4 { a.hearts.append(([-13, 9, -3, 15][i], -Double(i) * 0.2)) }; a.sinkTo = 0; jump(a, 200); endGame() }
        return true
    }
}

// MARK: - Vẽ đồ chơi

struct ToyLayer: Seen {
    var g: Game; var ground: Double; var k: Double
    private let H = DockController.windowH
    var seen: some View {
        ZStack(alignment: .topLeading) {
            switch g.kind {
            case .ball: at(g.x, g.y, 12 * k, 12 * k) { c, s in ballArt(c, s.width / 2, g.spin) }
            case .wand: at(g.x, g.y + 46 * k, 40 * k, 120 * k) { c, s in Self.feather(c, s, k, g.spin) }
            case .butterfly: at(g.x, g.y, 30 * k, 26 * k) { c, s in c.scoped { l in l.translateBy(x: s.width / 2, y: s.height / 2); l.scaleBy(x: k, y: k); Self.wings(l, g.stage == 2 ? 0.55 + 0.4 * sin(g.t * 3) : abs(sin(g.t * 15)), g.vx) } }
            case .bubbles: ForEach(g.bubbles) { b in at(b.x, b.y, b.r * 3.4, b.r * 3.4) { c, s in Self.bubble(c, s, b) } }
            case .dance: ForEach(g.notes) { n in at(n.x + 5 * sin(n.t * 4), n.y, 20 * k, 22 * k) { c, s in Self.note(c, s, k, n) } }
            case .hide, .tag: EmptyView()
            }
        }.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
    /// `x`, `y` là tâm món đồ, `y` tính từ mặt đất lên.
    private func at(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ f: @escaping (GraphicsContext, CGSize) -> Void) -> some View {
        Canvas { c, s in f(c, s) }.frame(width: w, height: h).offset(x: x - w / 2, y: H - ground - y - h / 2)
    }
    static func feather(_ c: GraphicsContext, _ s: CGSize, _ k: Double, _ sway: Double) {
        let x = s.width / 2, y = s.height / 2 + 46 * k
        c.stroke(Path { $0.move(to: pt(x, y - 8 * k)); $0.addQuadCurve(to: pt(x - sway * 14 * k, 0), control: pt(x - sway * 4 * k, y - 50 * k)) }, with: .linearGradient(Gradient(colors: [Color(hex: 0xF5F1E6, 0), Color(hex: 0xF5F1E6)]), startPoint: .zero, endPoint: pt(0, 40 * k)), lineWidth: 1.1 * k)
        c.scoped { l in l.translateBy(x: x, y: y - 6 * k); l.scaleBy(x: k, y: k); l.rotate(by: .radians(sway))
            for (a, q) in [(-0.5, UInt32(0x2FA6A0)), (0.5, 0xF2B233), (0.0, 0xE85A4F)] { l.scoped { m in m.rotate(by: .radians(a)); m.fill(SVG.path("M0 0 C-5 5 -4.4 13 0 18 C4.4 13 5 5 0 0 Z"), with: .color(Color(hex: q))); m.stroke(SVG.path("M0 1 L0 16"), with: .color(.white.opacity(0.55)), lineWidth: 0.7) } }
            l.fill(oval(0, 0, 2.6, 2.6), with: .color(Color(hex: 0xF6D77A))); l.fill(oval(-0.7, -0.8, 0.8, 0.8), with: .color(.white.opacity(0.8))) }
    }
    static func wings(_ l: GraphicsContext, _ open: Double, _ vx: Double) {
        let w = 0.25 + 0.75 * open
        for s in [-1.0, 1] { l.scoped { m in m.scaleBy(x: s * w, y: 1)
            m.fill(SVG.path("M0.5 0 C3 -9 11 -11 12 -6 C12.6 -2 7 1 0.5 0.6 Z"), with: .linearGradient(Gradient(colors: [Color(hex: 0xFFC24B), Color(hex: 0xF07B2E)]), startPoint: .zero, endPoint: pt(12, -6)))
            m.fill(SVG.path("M0.5 0.6 C5 0.6 9.6 3 8.4 7 C7 10.4 2 7 0.5 0.6 Z"), with: .color(Color(hex: 0xF59A35)))
            m.stroke(SVG.path("M0.5 0 C3 -9 11 -11 12 -6 C12.6 -2 7 1 0.5 0.6"), with: .color(Color(hex: 0x5A2E12)), lineWidth: 0.9); m.fill(oval(9.4, -6.2, 1.1, 1.1), with: .color(.white.opacity(0.85))) } }
        l.fill(oval(0, 0.6, 1.1, 4.2), with: .color(Color(hex: 0x3A2114))); l.stroke(SVG.path("M0 -3 C-1 -6 -2.6 -7 -3.6 -7.2 M0 -3 C1 -6 2.6 -7 3.6 -7.2"), with: .color(Color(hex: 0x3A2114)), lineWidth: 0.6)
    }
    static func bubble(_ c: GraphicsContext, _ s: CGSize, _ b: Bubble) {
        let x = s.width / 2, y = s.height / 2
        if b.pop >= 0 { let u = b.pop / 0.22; for i in 0..<7 { let a = Double(i) / 7 * 2 * .pi, r = b.r * (0.9 + 0.7 * u); c.fill(oval(x + r * cos(a), y + r * sin(a), 1.2 * (1 - u), 1.2 * (1 - u)), with: .color(Color(hex: 0xBFE8FF))) }; return }
        let o = oval(x, y, b.r, b.r)
        c.fill(o, with: .radialGradient(Gradient(colors: [Color(hex: 0xFFFFFF, 0.05), Color(hex: 0xA9DDFF, 0.42)]), center: pt(x, y), startRadius: b.r * 0.35, endRadius: b.r))
        c.stroke(o, with: .linearGradient(Gradient(colors: [Color(hex: 0xFFB8E6), Color(hex: 0x8FD8FF), Color(hex: 0xC9F7D2)]), startPoint: pt(x - b.r, y - b.r), endPoint: pt(x + b.r, y + b.r)), lineWidth: 1.1)
        c.fill(oval(x - b.r * 0.38, y - b.r * 0.42, b.r * 0.24, b.r * 0.16), with: .color(.white.opacity(0.9)))
    }
    static func note(_ c: GraphicsContext, _ s: CGSize, _ k: Double, _ n: Note) {
        c.scoped { l in l.opacity = min(1, (1.5 - n.t) * 2); l.translateBy(x: s.width / 2, y: s.height / 2); l.scaleBy(x: k, y: k); l.rotate(by: .radians(0.2 * sin(n.t * 5)))
            let q: UInt32 = [0xE85A9B, 0x4C8DF0, 0xF2A32F][n.id % 3], two = n.id % 2 == 0
            let p = two ? SVG.path("M-4 5 L-4 -6 L5 -8 L5 3") : SVG.path("M0 5 L0 -7 C1 -4 5 -4 5 -1")
            l.stroke(p, with: .color(.white), style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round)); for x in two ? [-5.8, 3.2] : [-1.8] { l.fill(oval(x, x > 0 ? 3.4 : 5.4, 3.7, 3.1), with: .color(.white)) }
            l.stroke(p, with: .color(Color(hex: q)), style: StrokeStyle(lineWidth: 1.8, lineCap: .round, lineJoin: .round)); for x in two ? [-5.8, 3.2] : [-1.8] { l.fill(oval(x, x > 0 ? 3.4 : 5.4, 2.6, 2), with: .color(Color(hex: q))) } }
    }
}
