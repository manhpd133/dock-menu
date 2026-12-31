import AppKit
import Observation
import SwiftUI

struct PetData: Codable, Identifiable, Equatable {
    var id = UUID().uuidString
    var kind: PetKind
    var name: String
    var food = 70.0, joy = 70.0, rest = 80.0
    var bond = 0.0          // thân thiết, chỉ tăng
    var born = Date(), seen = Date()

    /// Lớn dần theo mức thân thiết: 0 là mới về, 1 là trưởng thành.
    var growth: Double { min(1, bond / 60) }
    var stage: String { growth < 0.35 ? "Còn nhỏ" : growth < 1 ? "Đang lớn" : "Trưởng thành" }
    var days: Int { max(1, (Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: born), to: Date()).day ?? 0) + 1) }
    mutating func pass(_ s: Double, asleep: Bool) {
        food = (food - s / 360).clamped(5, 100); joy = (joy - s / 480).clamped(5, 100)
        rest = (rest + (asleep ? s / 24 : -s / 420)).clamped(5, 100)
    }
}

final class PetActor: Identifiable {
    enum Act { case idle, sit, lie, sleep, walk, run, eat, happy, held, fall, play }
    let id: String; let kind: PetKind
    var x = 0.0, y = 0.0, vy = 0.0, goal = 0.0        // y là khoảng cách tới mặt đất
    var v = 0.0                                       // vận tốc ngang thật, đổi dần nên không giật
    var ground = 0.0, face = 1.0, turn = 1.0, turned = 0.0
    var act = Act.idle, left = 2.0, manner = 0
    var pose: Pose, t = Double.random(in: 0...60), phase = 0.0, look = 0.0, blink = 3.0, wag = 0.3
    var sq = 0.0, sqv = 0.0                           // co giãn thân khi bật và đáp
    var roll = 0.0                                    // lộn vòng, 0 tới 1
    var sink = 0.0, sinkTo = 0.0                      // thụt xuống sau mép dock khi trốn tìm
    var rested = 9.0, home = 0.0                      // giây từ lần nhảy trước, chỗ đứng lúc bắt đầu chơi
    var hearts: [(x: Double, t: Double)] = []
    var eaten = 0.0, placed = false, hungry = false
    var cared = false                                 // người đang chăm, dock chờ xong mới ẩn
    init(_ d: PetData) { id = d.id; kind = d.kind; pose = .make(.stand, d.kind) }
    /// Quay mặt, nhưng không quay lại ngay để khỏi lắc qua lắc lại.
    func face(_ d: Double, _ wait: Double) { if d != turn, t - turned > wait { turn = d; turned = t } }
}
extension PetKind { var fetches: Bool { cat || dog || self == .fox } }

@Observable final class Pets {
    static let shared = Pets()
    var selected = ""
    var mood: [String: String] = [:]
    @ObservationIgnored var actors: [PetActor] = []
    @ObservationIgnored var game: Game?
    @ObservationIgnored private var acc = 0.0
    private var st: Store { Store.shared }
    var list: [PetData] { st.config.pets }
    var current: PetData? { list.first { $0.id == selected } ?? list.first }
    func data(_ id: String) -> PetData? { st.config.pets.first { $0.id == id } }
    func actor(_ id: String) -> PetActor? { actors.first { $0.id == id } }
    private func edit(_ id: String, _ f: (inout PetData) -> Void) { if let i = st.config.pets.firstIndex(where: { $0.id == id }) { var d = st.config.pets[i]; f(&d); if d != st.config.pets[i] { st.config.pets[i] = d } } }

    /// Bù thời gian lúc Dock Studio không chạy: coi như thú ngủ một nửa, và không bao giờ kiệt sức.
    func wakeUp() { for d in list { let s = min(86400 * 2, max(0, Date().timeIntervalSince(d.seen))); if s > 90 { edit(d.id) { $0.pass(s * 0.5, asleep: false); $0.pass(s * 0.5, asleep: true); $0.food = max($0.food, 15); $0.seen = Date() } } }; sync() }
    /// Ẩn hay hiện cả đàn trên dock. Lúc ẩn thú được nghỉ, hiện lại thì bù thời gian đã qua.
    var hidden: Bool { get { st.config.petsHidden } set {
        guard newValue != st.config.petsHidden else { return }
        game = nil; for a in actors { a.placed = false; a.act = .idle; a.left = 1; a.hearts = []; a.cared = false; settle(a) }
        if newValue { for d in list { edit(d.id) { $0.seen = Date() } } }; st.config.petsHidden = newValue; newValue ? refresh() : wakeUp() } }
    func sync() {
        actors.removeAll { a in !list.contains { $0.id == a.id } }
        for d in list where actor(d.id) == nil { actors.append(PetActor(d)) }
        refresh()
    }
    private func refresh() { var m: [String: String] = [:]; for d in list { m[d.id] = text(d) }; if m != mood { mood = m } }
    private func text(_ d: PetData) -> String {
        if hidden { return "Đang ẩn" }
        guard let a = actor(d.id) else { return "" }
        switch a.act { case .sleep: return "Đang ngủ"; case .eat: return "Đang ăn"; case .play: return game?.kind.title ?? "Đang chơi"; case .held: return "Được bế"; case .happy: return "Thích lắm"; default: break }
        return d.food < 28 ? "Đói bụng" : d.rest < 22 ? "Buồn ngủ" : d.joy < 28 ? "Muốn chơi" : d.joy > 72 ? "Vui vẻ" : "Bình thường"
    }
    func adopt(_ k: PetKind) { guard list.count < 3 else { return }; hidden = false; let d = PetData(kind: k, name: k.defaultName); st.config.pets.append(d); selected = d.id; sync(); set(actor(d.id)!, .happy, 2) }
    func release(_ id: String) { st.config.pets.removeAll { $0.id == id }; sync() }
    func rename(_ id: String, _ n: String) { edit(id) { $0.name = String(n.prefix(16)) } }

    // MARK: Chăm sóc

    func set(_ a: PetActor, _ s: PetActor.Act, _ t: Double) { a.act = s; a.left = t; refresh() }
    func care(_ id: String, food: Double = 0, joy: Double = 0, rest: Double = 0, bond: Double = 0) { edit(id) { $0.food = min(100, $0.food + food); $0.joy = min(100, $0.joy + joy); $0.rest = ($0.rest + rest).clamped(5, 100); $0.bond += bond } }
    func stroke(_ id: String) {
        guard let a = actor(id), !found(id) else { return }
        for i in 0..<4 { a.hearts.append(([-13, 9, -3, 15][i], -Double(i) * 0.24)) }; care(id, joy: 9, bond: 1); a.cared = true
        // Mỗi lần một kiểu đáp lại: nhảy cẫng, cọ người, lăn một vòng
        if a.act != .eat, a.act != .play { a.manner = (a.manner + 1) % 3; if a.manner == 2, a.kind != .capy, a.kind != .duck, !Motion.reduced { a.roll = 0.001 }; set(a, .happy, 2) }
    }
    func feed(_ id: String) {
        guard let a = actor(id), a.act != .eat else { return }
        if game?.lead == id { endGame(cheer: false) }
        a.eaten = 0; a.cared = true; let r = 40 * scale(a); if a.x + a.turn * r > hi || a.x + a.turn * r < lo { a.turn = -a.turn }      // đồ ăn luôn nằm trên dock
        care(id, food: 45, bond: 2); set(a, .eat, 5)
    }
    func nap(_ id: String) { guard let a = actor(id) else { return }; if game?.lead == id { endGame(cheer: false) }; a.cared = false; a.act == .sleep ? set(a, .sit, 3) : set(a, .sleep, 900) }

    /// Người dùng đang chơi, cho ăn, vuốt ve hay bế thú. Dock ở chế độ ẩn vẫn hiện tới khi xong.
    var busy: Bool { !hidden && (game?.user == true || actors.contains { $0.cared }) }
    /// Người dùng bấm sang cửa sổ khác: thôi giữ dock. Trò đang chơi chạy tiếp tới khi dock ẩn hẳn.
    func unhold() { game?.user = false; for a in actors where a.act != .held { a.cared = false } }
    /// Dock vừa ẩn hẳn: đưa thú về mặt đất để lần sau hiện ra không thấy nó lơ lửng.
    func rest() { if game != nil { endGame(cheer: false) }; for a in actors where a.act != .held { if a.act == .fall { a.act = .idle; a.left = 1 }; settle(a) } }
    private func settle(_ a: PetActor) { a.y = 0; a.vy = 0; a.v = 0; a.sq = 0; a.sqv = 0; a.roll = 0; a.sink = 0; a.sinkTo = 0 }
    func jump(_ a: PetActor, _ v: Double) { guard a.y == 0, a.vy == 0 else { return }; a.vy = v * scale(a).squareRoot(); a.sqv = 2.6; a.rested = 0 }
    func bump(_ a: PetActor) { a.sqv = -2.4 }

    // MARK: Mỗi khung hình

    @ObservationIgnored private(set) var lo = 0.0
    @ObservationIgnored private(set) var hi = 1000.0
    @ObservationIgnored private(set) var size = 1.0          // tỉ lệ của dock
    func scale(_ a: PetActor) -> Double { scale(a, size) }
    func scale(_ a: PetActor, _ k: Double) -> Double { (Breed.all[a.kind]!.size) * 0.95 * k * st.config.petSize * (0.7 + 0.3 * (data(a.id)?.growth ?? 0)) }

    static func lift(_ t: Theme) -> Double { switch t.id { case .beca: 28; case .giangsinh: 3; case .tau: 7; case .ben: 7; case .caurong: 10; case .daytoc: 8; default: 0 } }
    /// Thú luôn đi trên mép dock, sau hàng biểu tượng. Biểu tượng phồng hay nhảy không nhấc thú theo.
    func ground(_ s: DockState) -> Double { DockController.margin + s.height + Pets.lift(st.theme) * s.k }
    /// Miệng thú, tính từ mặt đất.
    func mouth(_ a: PetActor) -> CGPoint { let b = Breed.all[a.kind]!, z = scale(a), u = Critter.unit; return CGPoint(x: a.x + a.turn * (16 - b.mouth.x + 1) * u * z, y: a.y + (b.ground - b.mouth.y + (a.act == .play && a.pose.foldH > 0.5 ? 1 : 0)) * u * z) }
    /// Chỗ trống xa các con khác nhất trong vài chỗ thử.
    func spot(_ a: PetActor) -> Double {
        let others = actors.filter { $0 !== a }.map { $0.act == .walk || $0.act == .run ? $0.goal : $0.x }
        return (0..<8).map { _ in Double.random(in: lo + 4...max(lo + 5, hi - 4)) }.max { q, w in score(q) < score(w) }!
        func score(_ x: Double) -> Double { min(160, others.map { abs($0 - x) }.min() ?? 160) + min(120, abs(x - a.x)) * 0.5 }
    }
    private func crowded(_ a: PetActor) -> Bool { actors.contains { $0 !== a && abs($0.x - a.x) < 40 * max(scale(a), scale($0)) && $0.act != .walk && $0.act != .run } }

    func step(_ dt: Double, _ s: DockState, mouse: CGPoint, inside: Bool) {
        // Giới hạn đi lại theo dock lúc nghỉ, nên dock giãn ra khi rê chuột không kéo thú theo.
        size = s.k; let w = s.restW > 0 ? s.restW : s.total, x0 = s.restW > 0 ? s.rest0 : s.x0; lo = x0 + 34 * s.k; hi = max(lo + 10, x0 + w - 34 * s.k)
        acc += dt; if acc > 30 { let n = acc; acc = 0; for a in actors { edit(a.id) { $0.pass(n, asleep: a.act == .sleep); $0.seen = Date() } }; refresh() }
        // Khung hình trễ thì chia nhỏ bước, để cú nhảy không vọt xa.
        let total = min(dt, 0.1), n = max(1, Int((total / 0.02).rounded(.up)))
        for _ in 0..<n {
            let m = CGPoint(x: mouse.x, y: mouse.y - ground(s)); stepGame(total / Double(n), m)
            for a in actors { step(a, total / Double(n), s, mouse, inside) }
        }
    }

    private func step(_ a: PetActor, _ dt: Double, _ s: DockState, _ mouse: CGPoint, _ inside: Bool) {
        let b = Breed.all[a.kind]!, z = scale(a), d = data(a.id), base = ground(s)
        a.t += dt; a.left -= dt; if a.y == 0 { a.rested += dt }
        if !a.placed { a.placed = true; a.x = spot(a); a.ground = base; a.home = a.x }
        a.hungry = (d?.food ?? 50) < 28
        if a.act != .play { a.home = a.x; a.sinkTo = 0 }

        var pose = Pose.Kind.stand, want = 0.0, look = 0.03 * sin(a.t * 0.9) + 0.05 * sin(a.t * 0.37 + 1)
        a.wag += ((a.act == .happy || a.act == .play ? 1.3 : 0.32) - a.wag) * (1 - exp(-dt * 5))
        switch a.act {
        case .idle: pose = .stand
        case .sit: pose = .sit; if Music.shared.playing { look += 0.12 * sin(a.t * 5.2) }
        case .lie: pose = .lie
        case .sleep: pose = .sleep; look = 0
        case .eat: pose = .eat; a.eaten = min(1, a.eaten + dt / 4.4); look = 0.09 * sin(a.t * 11)
        case .happy: pose = .happy
            if a.manner == 1 { look += 0.2 * sin(a.t * 7) } else if a.roll == 0, a.left > 0.5, !Motion.reduced { jump(a, 95) }
        case .held, .fall: pose = .held
        case .walk, .run:
            let r = a.act == .run, gap = a.goal - a.x; pose = r ? .run : .walk
            if abs(gap) < 4 { set(a, .idle, 0.4); pose = .stand } else { a.face(gap > 0 ? 1 : -1, 0); want = (gap > 0 ? 1 : -1) * (r ? 2.5 : 1) * min(1, abs(gap) / (r ? 60 : 22) + 0.3) }
        case .play: if let g = game { (pose, want) = act(a, g); look += g.kind == .wand || g.kind == .butterfly || g.kind == .bubbles ? 0.2 : 0 }
        }
        // Nhìn theo chuột khi chuột ở gần. Quay người thì từ từ, mỗi lần cách nhau hơn một giây.
        if abs(mouse.x - a.x) < 170, mouse.y > 0, mouse.y < 260, [.idle, .sit, .lie].contains(a.act) {
            if abs(mouse.x - a.x) > 46 { a.face(mouse.x > a.x ? 1 : -1, 1.2) }
            if (mouse.x > a.x) == (a.turn > 0) { look -= (atan2(mouse.y - a.ground - 30 * z, abs(mouse.x - a.x) + 30) * 0.45).clamped(-0.3, 0.38) }
        }

        // Tăng giảm tốc từ từ, và quay xong mới bước.
        a.face += (a.turn - a.face) * (1 - exp(-dt * 13))
        let ready = abs(a.face - a.turn) < 0.7, air = a.y > 0
        if a.act != .held {
            let vt = ready || air ? want * b.speed * z : 0
            if !air || a.act == .play { a.v += (vt - a.v) * (1 - exp(-dt * (air ? 2 : vt == 0 ? 14 : 8))) }
            if abs(a.v) < 0.4, vt == 0 { a.v = 0 }
            let step = abs(a.v)
            if step > 0, !air {
                let fast = pose == .run
                if a.kind == .rabbit { // thỏ đi bằng từng cú nhảy ngắn
                    let u = a.phase - a.phase.rounded(.down), f = fast ? 2.7 : 1.7; a.phase += dt * f
                    if u > 0.42 { a.x += (a.v < 0 ? -1 : 1) * min(step * 1.72, (fast ? 1.45 : 1) * b.step * 2.2 * f / 0.58 * z) * dt }
                } else { a.phase += step / z * dt / (fast ? b.step * 1.45 / 0.48 : b.step / 0.62); a.x += a.v * dt }
            } else if air { a.x += a.v * dt }
            // Ra ngoài dock (thả rơi, dock ngắn lại) thì trượt vào chứ không nhảy phắt một cái.
            let c = a.x.clamped(lo, hi); if c != a.x { a.x += (c - a.x) * (1 - exp(-dt * 9)); if abs(c - a.x) < 0.3 { a.x = c }; if (c - a.x) * a.v < 0 { a.v = 0 } }
        } else { a.v = 0 }

        // Bật, rơi, đáp
        a.ground += (base - a.ground) * (1 - exp(-dt * 20)); if abs(base - a.ground) < 0.05 { a.ground = base }
        if a.act != .held {
            if a.y > 0 || a.vy > 0 { a.vy -= 560 * dt; a.y += a.vy * dt; if a.y <= 0 { a.sqv = max(-4.5, a.vy / 60); a.y = 0; a.vy = 0; if a.act == .fall { set(a, .idle, 1) } } }
            else if a.act == .fall { set(a, .idle, 1) }
        }
        a.sqv += (-a.sq * 420 - a.sqv * 22) * dt; a.sq = (a.sq + a.sqv * dt).clamped(-0.26, 0.2)
        if a.roll > 0 { a.roll += dt / (a.y > 0 ? 0.62 : 0.85); if a.roll >= 1 { a.roll = 0 } }
        a.sink += (a.sinkTo - a.sink) * (1 - exp(-dt * 11)); if abs(a.sinkTo - a.sink) < 0.01 { a.sink = a.sinkTo }
        // Chớp mắt
        a.blink -= dt; if a.blink < -0.13 { a.blink = Double.random(in: 1.8...5.5) }
        if a.act == .play, a.y > 4 { pose = .run }
        let target = Pose.make(pose, a.kind); a.pose.v += (target.v - a.pose.v) * (1 - exp(-dt * (pose == .held ? 14 : 9)))
        a.look += (look - a.look) * (1 - exp(-dt * 8))
        for i in a.hearts.indices { a.hearts[i].t += dt }; a.hearts.removeAll { $0.t > 1.5 }

        guard a.left <= 0, a.act != .held, a.act != .fall, a.act != .play, a.y == 0 else { return }
        a.cared = false
        // Chọn việc tiếp theo
        let hour = River.hour, night = hour >= 23 || hour < 5.5, rest = d?.rest ?? 60, tired = rest < 22 || (night && rest < 96) || Focus.shared.active
        if a.act == .sleep && !tired && rest > 85 || a.act == .sleep && a.left < -1 && !tired { set(a, .sit, 3); return }
        if a.act == .walk || a.act == .run { a.left = 6; return }
        if crowded(a), a.act != .sleep { a.goal = spot(a); set(a, .walk, 20); return }       // đứng chồng lên bạn thì đi chỗ khác
        if tired { set(a, a.act == .lie || a.act == .sleep ? .sleep : .lie, a.act == .lie ? 120 : 2.5); return }
        if inside, Double.random(in: 0...1) < 0.2, abs(mouse.x - a.x) > 120 { a.goal = (mouse.x + (a.x < mouse.x ? -60 : 60)).clamped(lo, hi); set(a, .run, 9); return }
        switch Double.random(in: 0...1) {
        case ..<0.36: let q = (a.x + Double.random(in: 90...360) * (Bool.random() ? 1 : -1)).clamped(lo + 4, hi - 4); a.goal = abs(q - a.x) > 60 ? q : spot(a); set(a, .walk, 20)
        case ..<0.42: a.goal = spot(a); set(a, .run, 9)
        case ..<0.46 where game == nil && !Motion.reduced && s.reveal > 0.99: play(a.id, actors.count > 1 && Bool.random() ? .tag : .butterfly, user: false)      // tự chơi, không giữ dock
        case ..<0.7: set(a, .sit, .random(in: 4...10))
        case ..<0.82: set(a, .lie, .random(in: 6...14))
        case ..<0.86 where rest < 70: set(a, .sleep, 60)
        default: set(a, .idle, .random(in: 1.5...4)) }
    }

    func hit(_ p: CGPoint, _ k: Double) -> PetActor? { hidden ? nil : actors.last { a in let z = scale(a, k); return abs(p.x - a.x) < 27 * z && a.sink < 0.9 && p.y > a.ground + a.y - 1 && p.y < a.ground + a.y + 50 * z * (1 - a.sink * 0.6) } }
}

// MARK: - Vẽ trên dock

/// Vẽ thú. PetActor là đối tượng dùng chung nên SwiftUI không biết nó đã đổi: DockLive phải đưa số khung hình vào tận lệnh vẽ,
/// nếu không hình đứng khựng rồi nhảy sang chỗ mới.
enum PetLayer {
    static var draws = 0        // để bài tự kiểm tra đếm số lần vẽ thật
    /// Vẽ một con thú vào khung của cả dock, gốc toạ độ ở góc trên trái cửa sổ dock.
    static func draw(_ c: GraphicsContext, _ a: PetActor, _ z: Double) {
        var g = c; let foot = DockController.windowH - a.ground - a.y
        g.clip(to: box(a.x - 100 * z, foot - 104 * z, 200 * z, a.sink > 0.001 ? 104 * z : 118 * z))        // thụt xuống sau mép dock
        g.translateBy(x: a.x, y: foot + 58 * z * a.sink); g.scaleBy(x: z, y: z); paint(g, a, z)
    }
    static func paint(_ g: GraphicsContext, _ a: PetActor, _ z: Double) {
        let d = Pets.shared.data(a.id), dir = a.turn
        let pop = min(1, (a.act == .eat ? a.eaten : 0) * 18)          // đồ ăn rơi xuống trước mặt
        if a.act == .eat { g.scoped { l in l.scaleBy(x: dir, y: 1); l.translateBy(x: Breed.all[a.kind]!.reach + 6, y: -40 * (1 - pop) * (1 - pop)); foodArt(l, a.kind, 1 - a.eaten) } }
        var c = Critter(kind: a.kind, pose: a.pose, t: a.t, phase: a.phase, look: a.look, wag: a.wag, young: 1 - (d?.growth ?? 0), res: z * Critter.unit * 2)
        if a.blink < 0, c.pose.eye > 0.3 { c.pose.eye = 0.05 }
        c.mouth = a.act == .happy || a.act == .play && !(Pets.shared.game?.kind == .ball && Pets.shared.game?.stage == 1) ? 1 : a.act == .eat ? (sin(a.t * 11) > 0 ? 1 : 0) : 0
        c.shadow = a.y < 2 && a.act != .held && a.roll == 0 && a.sink == 0
        g.scoped { l in
            if a.sq != 0 { l.scaleBy(x: 1 - a.sq * 0.55, y: 1 + a.sq) }
            if a.roll > 0 { let u = a.roll * a.roll * (3 - 2 * a.roll); l.translateBy(x: 0, y: -17); l.rotate(by: .radians(2 * .pi * u * dir)); l.translateBy(x: 0, y: 17) }
            let f = abs(a.face) < 0.14 ? (a.face < 0 ? -0.14 : 0.14) : a.face; l.scaleBy(x: f, y: 1); c.draw(l) }
        let hx = dir * (Breed.all[a.kind]!.reach - 8)
        for h in a.hearts where h.t > 0 { let u = h.t / 1.5; g.scoped { l in l.opacity = min(1, (1 - u) * 2.4); l.translateBy(x: hx + h.x + 2 * sin(h.t * 5), y: -46 - 26 * u); let s = 0.5 + 0.35 * min(1, u * 5); l.scaleBy(x: s, y: s); l.fill(SVG.path("M0 6 C-9 0 -8 -7 -3.6 -7 C-1.4 -7 0 -5 0 -3.8 C0 -5 1.4 -7 3.6 -7 C8 -7 9 0 0 6 Z"), with: .color(Color(hex: 0xF0506E))); l.fill(oval(-3.6, -4, 1.3, 1), with: .color(.white.opacity(0.65))) } }
        if a.act == .sleep { for i in 0..<3 { let u = (a.t * 0.32 + Double(i) / 3).truncatingRemainder(dividingBy: 1); g.scoped { l in l.opacity = sin(u * .pi); l.translateBy(x: hx + 4 + 10 * u, y: -24 - 26 * u); let s = 0.5 + 0.6 * u; l.scaleBy(x: s, y: s); l.stroke(SVG.path("M-3 -3.4 L3 -3.4 L-3 3.4 L3 3.4"), with: .color(Color(hex: 0x1C2A38, 0.55)), style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round)); l.stroke(SVG.path("M-3 -3.4 L3 -3.4 L-3 3.4 L3 3.4"), with: .color(.white), style: StrokeStyle(lineWidth: 1.5, lineCap: .round, lineJoin: .round)) } } }
        else if a.hungry, a.act != .eat, a.act != .held { g.scoped { l in l.translateBy(x: hx + dir * 16, y: -72 + 1.4 * sin(a.t * 2)); l.fill(Path(roundedRect: CGRect(x: -15, y: -11, width: 30, height: 21), cornerRadius: 10), with: .color(.white)); l.fill(oval(-dir * 7, 12.4, 2.4, 2.2), with: .color(.white)); l.fill(oval(-dir * 10, 16, 1.4, 1.3), with: .color(.white)); l.translateBy(x: 0, y: 6); foodArt(l, a.kind, 1) } }
    }
}

/// Cầu ván ven sông cho thú đi trong theme Bến sông.
struct Pier: Seen, Equatable {
    var w: Double; var k: Double
    static func == (a: Pier, b: Pier) -> Bool { abs(a.w - b.w) < 3 && a.k == b.k }
    var seen: some View {
        Canvas { g, s in
            let a = 26 * k, y = 1.0 * k; func c(_ x: UInt32, _ o: Double = 1) -> GraphicsContext.Shading { .color(Color(hex: x, o)) }
            var x = a + 8 * k; while x < s.width - a { g.fill(box(x, y, 3.2 * k, 18 * k), with: .linearGradient(Gradient(colors: [Color(hex: 0x6B4A2E), Color(hex: 0x6B4A2E, 0)]), startPoint: pt(0, y + 5 * k), endPoint: pt(0, y + 19 * k))); g.fill(box(x + 0.5 * k, y, 0.8 * k, 12 * k), with: c(0xB98B5B, 0.6)); x += 78 * k }
            g.fill(Path(roundedRect: CGRect(x: a, y: y, width: s.width - a * 2, height: 4 * k), cornerRadius: 1.2 * k), with: .linearGradient(Gradient(colors: [Color(hex: 0xC49A68), Color(hex: 0x7E5835)]), startPoint: pt(0, y), endPoint: pt(0, y + 4 * k)))
            x = a; var i = 0; while x < s.width - a { let b = (13 + 5 * hash(i, 3)) * k; g.fill(box(x, y, 0.7 * k, 4 * k), with: c(0x3E2817, 0.7)); g.fill(oval(x + 2.4 * k, y + 1.4 * k, 0.5 * k, 0.5 * k), with: c(0x3E2817, 0.8)); x += b; i += 1 }
            g.fill(box(a, y, s.width - a * 2, 0.7 * k), with: c(0xF0D2A4, 0.7))
        }
    }
}

func ballArt(_ g: GraphicsContext, _ r: Double, _ spin: Double) {
    g.scoped { l in l.translateBy(x: r, y: r); l.rotate(by: .radians(spin)); let c = oval(0, 0, r, r); l.fill(c, with: .radialGradient(Gradient(colors: [Color(hex: 0xE7F06A), Color(hex: 0xA9C22F)]), center: pt(-r * 0.3, -r * 0.3), startRadius: 0, endRadius: r * 1.4)); l.clip(to: c)
        for s in [-1.0, 1] { l.stroke(oval(s * r * 1.25, 0, r * 0.95, r * 1.1), with: .color(.white), lineWidth: r * 0.16) } }
}
/// Món ăn đặt trên đất, `left` là phần còn lại.
func foodArt(_ g: GraphicsContext, _ k: PetKind, _ left: Double) {
    func c(_ x: UInt32, _ a: Double = 1) -> GraphicsContext.Shading { .color(Color(hex: x, a)) }
    g.scoped { l in
        if left < 0.98 { l.clip(to: box(-14 + 26 * (1 - left), -20, 40, 24)) }
        switch k {
        case .tabby, .calico:
            l.fill(SVG.path("M-9 -4 C-5 -9 4 -9 7.4 -4.2 L12.4 -8 L11.4 -3.8 L12.4 0 L7.4 -3 C4 0.6 -5 0.6 -9 -4 Z"), with: .linearGradient(Gradient(colors: [Color(hex: 0x7F98A8), Color(hex: 0xD9E4E8)]), startPoint: pt(0, -8), endPoint: pt(0, 0)))
            l.fill(oval(-5.8, -4.8, 0.9, 0.9), with: c(0x14181C)); for i in 0..<3 { l.stroke(Path { $0.addArc(center: pt(-1.4 + Double(i) * 2.6, -4), radius: 1.9, startAngle: .degrees(-60), endAngle: .degrees(60), clockwise: false) }, with: c(0x51697A, 0.8), lineWidth: 0.5) }; l.stroke(SVG.path("M-3.6 -6.6 C-2.8 -5 -2.8 -3 -3.6 -1.4"), with: c(0x51697A), lineWidth: 0.6)
        case .corgi, .phuquoc:
            l.fill(SVG.path("M-7 -5.4 C-10 -9.4 -13.4 -6 -10.8 -3.8 C-13.4 -1.6 -10 1.4 -7 -2.2 L7 -2.2 C10 1.4 13.4 -1.6 10.8 -3.8 C13.4 -6 10 -9.4 7 -5.4 Z"), with: .linearGradient(Gradient(colors: [Color(hex: 0xFFFDF4), Color(hex: 0xDCCDB0)]), startPoint: pt(0, -8), endPoint: pt(0, 0))); l.stroke(SVG.path("M-6 -4.4 L5 -4.4"), with: c(0xBFAE8E, 0.7), lineWidth: 0.5)
        case .fox:
            for (x, y, q) in [(-5.0, -3.0, UInt32(0xC2263F)), (0.6, -3, 0xD9334C), (6, -3, 0xB11E36), (-2.2, -6.8, 0xD9334C), (3.4, -6.8, 0xC2263F)] { l.fill(oval(x, y, 3, 3), with: c(q)); l.fill(oval(x - 1, y - 1.1, 0.8, 0.7), with: c(0xFFFFFF, 0.7)) }; l.fill(SVG.path("M0 -9 C3 -13 7 -12.4 8 -10.4 C5 -8.6 2.4 -8.4 0 -9 Z"), with: c(0x4C9A4A))
        case .rabbit:
            l.fill(SVG.path("M-11 -2.4 C-7 -6.6 1 -8.4 5.6 -7.4 C8.4 -6.4 8.2 -1.6 5.4 -0.8 C0 0.6 -7 -0.4 -11 -2.4 Z"), with: .linearGradient(Gradient(colors: [Color(hex: 0xF79A3E), Color(hex: 0xDB6A1C)]), startPoint: pt(0, -7), endPoint: pt(0, 0))); l.stroke(SVG.path("M-4 -5.6 L-3 -4 M0 -7 L0.6 -5 M3 -1.2 L2.6 -2.8 M-2 -1 L-1.6 -2.2"), with: c(0xA94A0E, 0.8), lineWidth: 0.6)
            for y in [-11.0, -7, -3.4] { l.fill(SVG.path("M6 -4.4 C9 -6 12 -6 15 -4.4 C12 -3 9 -3 6 -4.4 Z").applying(.init(rotationAngle: (y + 7) * 0.07)), with: c(0x57A34A)) }
        case .capy:
            l.fill(SVG.path("M-11 -8.6 C-9 2.4 9 2.4 11 -8.6 Z"), with: c(0x2F7D3E)); l.fill(SVG.path("M-9.8 -8.6 C-8 0.8 8 0.8 9.8 -8.6 Z"), with: c(0xEAF3D6)); l.fill(SVG.path("M-8.8 -8.6 C-7.2 -0.4 7.2 -0.4 8.8 -8.6 Z"), with: c(0xEE4B4B)); for (x, y) in [(-4.6, -6.4), (-1.2, -4.2), (2.6, -6.2), (5.4, -7), (1.2, -7.2)] { l.fill(oval(x, y, 0.6, 0.95), with: c(0x26150F)) }
        case .duck: for i in 0..<16 { let x = -9 + 18 * hash(i, 1), y = -1.4 - 2.6 * hash(i, 2) * (1 - abs(x) / 11); l.scoped { m in m.translateBy(x: x, y: y); m.rotate(by: .radians(hash(i, 3) * 2 - 1)); m.fill(oval(0, 0, 1.7, 0.8), with: c(i % 3 == 0 ? 0xC99A3B : 0xE6BE5C)) } }
        }
    }
}

/// Ảnh con thú dùng trong bảng, thẻ và Cài đặt.
struct PetPortrait: Seen {
    var kind: PetKind; var pose = Pose.Kind.sit; var young = 0.0; var live = false; var size = 60.0
    var seen: some View {
        if live { TimelineView(.animation(minimumInterval: 1 / 60)) { x in art(x.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 10000)) } } else { art(1.3) }
    }
    private func art(_ t: Double) -> some View {
        Canvas { g, s in
            let z = s.height / 57; g.translateBy(x: s.width / 2, y: s.height - 5 * z); g.scaleBy(x: z, y: z)
            var c = Critter(kind: kind, pose: .make(pose, kind), t: t, look: 0.05 * sin(t * 0.8), mouth: pose == .happy || (kind.dog && live) ? 1 : 0, wag: 0.5, young: young, res: z * Critter.unit * 2)
            if live, t.truncatingRemainder(dividingBy: 3.7) < 0.13, c.pose.eye > 0.3 { c.pose.eye = 0.05 }
            c.draw(g)
        }.frame(width: size * 1.35, height: size)
    }
}

// MARK: - Bảng

struct PetPanel: Seen {
    @Bindable var st = Store.shared
    @State var adopting = false
    @State private var asking = false
    @State var gaming = ProcessInfo.processInfo.environment["BEN_GAMES"] != nil
    var seen: some View {
        let p = Pets.shared
        VStack(alignment: .leading, spacing: 14) {
            if let d = p.current, !adopting {
                ZStack(alignment: .bottom) {
                    LinearGradient(colors: [Color(hex: 0xBFE0EA), Color(hex: 0xE9F2DE)], startPoint: .top, endPoint: .bottom)
                    Canvas { g, s in
                        for (j, col) in [(0, UInt32(0xB4D3A0)), (1, 0x93C07B)] { var q: [P] = []; for i in 0...12 { q.append(pt(s.width * Double(i) / 12, s.height * (0.66 + 0.11 * Double(j)) + 7 * sin(Double(i) * 1.1 + Double(j) * 2))) }; var h = smooth(q, closed: false); h.addLine(to: pt(s.width, s.height)); h.addLine(to: pt(0, s.height)); g.fill(h, with: .color(Color(hex: col))) }
                        for i in 0..<70 { let x = hash(i, 1) * s.width, y = s.height * (0.86 + 0.14 * hash(i, 2)); g.stroke(Path { $0.move(to: pt(x, y)); $0.addQuadCurve(to: pt(x + 3 * (hash(i, 3) - 0.5) * 2, y - 7 - 5 * hash(i, 4)), control: pt(x, y - 4)) }, with: .color(Color(hex: i % 2 == 0 ? 0x6FA35C : 0x5B8F4C)), lineWidth: 1.3) }
                    }
                    PetPortrait(kind: d.kind, pose: p.mood[d.id] == "Đang ngủ" ? .sleep : p.mood[d.id] == "Thích lắm" ? .happy : .sit, young: 1 - d.growth, live: true, size: 128).padding(.bottom, 8)
                }.frame(height: 160).clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                HStack(alignment: .firstTextBaseline) {
                    TextField("Tên", text: Binding(get: { d.name }, set: { p.rename(d.id, $0) })).textFieldStyle(.plain).font(.system(size: 20, weight: .semibold)).accessibilityLabel("Tên thú")
                    Spacer(); Text(p.mood[d.id] ?? "").font(.system(size: 13)).foregroundStyle(Theme.dim)
                }
                Text("\(d.kind.title), \(d.stage.lowercased()), ngày thứ \(d.days)").font(.system(size: 13)).foregroundStyle(Theme.dim).padding(.top, -10)
                VStack(spacing: 8) { bar("No bụng", d.food, 0xE08A3C); bar("Vui vẻ", d.joy, 0xE4577A); bar("Khoẻ khoắn", d.rest, 0x4C9BD6) }
                if p.hidden { Button { p.hidden = false } label: { Label("Hiện thú trên dock", systemImage: "eye").font(.system(size: 13, weight: .medium)).frame(maxWidth: .infinity) }.buttonStyle(Ghost(pad: 10)).background(.primary.opacity(0.07), in: RoundedRectangle(cornerRadius: 10, style: .continuous)) }
                else { HStack(spacing: 8) {
                    act("Cho ăn", "fork.knife") { p.feed(d.id) }; act("Chơi", PlayKind.ball.symbol, on: gaming) { gaming.toggle() }; act("Vuốt ve", "hand.raised") { p.stroke(d.id) }
                    act(p.mood[d.id] == "Đang ngủ" ? "Gọi dậy" : "Cho ngủ", "moon") { p.nap(d.id) }
                }
                    if gaming { LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 2), spacing: 8) { ForEach(PlayKind.menu) { q in
                        Button { p.play(d.id, q); Popup.shared.close() } label: { HStack(spacing: 8) { Image(systemName: q.symbol).font(.system(size: 15)).frame(width: 20); VStack(alignment: .leading, spacing: 1) { Text(q.title).font(.system(size: 13, weight: .medium)); Text(q.note).font(.system(size: 11)).foregroundStyle(Theme.dim).lineLimit(2).fixedSize(horizontal: false, vertical: true) }; Spacer(minLength: 0) }.frame(maxWidth: .infinity, minHeight: 40, alignment: .leading) }
                            .buttonStyle(Ghost(pad: 8)).background(.primary.opacity(0.07), in: RoundedRectangle(cornerRadius: 10, style: .continuous)) } } }
                }
                Divider()
                HStack(spacing: 8) {
                    ForEach(p.list) { q in Button { p.selected = q.id; asking = false } label: { PetPortrait(kind: q.kind, size: 34).padding(4) }.buttonStyle(Ghost(pad: 0)).background(q.id == d.id ? Color.primary.opacity(0.14) : .clear, in: RoundedRectangle(cornerRadius: 9)).accessibilityLabel(q.name) }
                    if p.list.count < 3 { Button { adopting = true } label: { Image(systemName: "plus").font(.system(size: 15, weight: .medium)).frame(width: 42, height: 42) }.buttonStyle(Ghost(pad: 0)).background(.primary.opacity(0.07), in: RoundedRectangle(cornerRadius: 9)).help("Nhận nuôi thêm").accessibilityLabel("Nhận nuôi thêm") }
                    Spacer()
                    if !asking, !p.hidden { Button { p.hidden = true } label: { Image(systemName: "eye.slash") }.buttonStyle(Ghost(pad: 6)).help("Ẩn thú trên dock").accessibilityLabel("Ẩn thú trên dock") }
                    if asking { Button("Trả về nhà \(d.name)?") { p.release(d.id); asking = false }.font(.system(size: 12)) } else { Button { asking = true } label: { Image(systemName: "house") }.buttonStyle(Ghost(pad: 6)).help("Trả về nhà").accessibilityLabel("Trả \(d.name) về nhà") }
                }
                HStack { Text("Cỡ thú").font(.system(size: 13)); Slider(value: $st.config.petSize, in: 0.7...1.5) }
            } else {
                HStack { Text("Nhận nuôi").font(.system(size: 17, weight: .semibold)); Spacer(); if !p.list.isEmpty { Button("Quay lại") { adopting = false }.buttonStyle(Ghost(pad: 5)).font(.system(size: 13)) } }
                LazyVGrid(columns: [GridItem(.fixed(146), spacing: 10), GridItem(.fixed(146))], spacing: 10) { ForEach(PetKind.allCases) { k in
                    Button { p.adopt(k); adopting = false } label: { VStack(spacing: 2) { PetPortrait(kind: k, size: 70); Text(k.title).font(.system(size: 13, weight: .medium)) }.frame(width: 146, height: 102) }.buttonStyle(Ghost(pad: 0)).background(Color(hex: 0xDCE8E2, 0.22), in: RoundedRectangle(cornerRadius: 12, style: .continuous)).accessibilityLabel("Nhận nuôi \(k.title)") } }
                Text("Nuôi được tối đa ba con. Thú không bao giờ chết, chỉ đói và buồn.").font(.system(size: 12.5)).foregroundStyle(Theme.dim).fixedSize(horizontal: false, vertical: true)
            }
        }.frame(width: 304)
    }
    private func bar(_ t: String, _ v: Double, _ c: UInt32) -> some View {
        HStack(spacing: 10) { Text(t).font(.system(size: 13)).frame(width: 86, alignment: .leading); GeometryReader { q in ZStack(alignment: .leading) { Capsule().fill(.primary.opacity(0.12)); Capsule().fill(Color(hex: c)).frame(width: max(8, q.size.width * v / 100)) } }.frame(height: 8).animation(.snappy, value: v) }.accessibilityElement(children: .ignore).accessibilityLabel(t).accessibilityValue("\(Int(v)) phần trăm")
    }
    private func act(_ t: String, _ s: String, on: Bool = false, _ f: @escaping () -> Void) -> some View {
        Button(action: f) { VStack(spacing: 5) { Image(systemName: s).font(.system(size: 17)).frame(height: 20); Text(t).font(.system(size: 11.5)).lineLimit(1) }.frame(maxWidth: .infinity) }.buttonStyle(Ghost(pad: 8)).background(.primary.opacity(on ? 0.18 : 0.07), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
}
