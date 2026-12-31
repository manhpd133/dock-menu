import SwiftUI

// Bộ vẽ thú: khung xương 2D có khớp, da lông vẽ bằng nét vector. Gốc toạ độ ở mặt đất giữa thân, mặt hướng sang phải.

typealias P = CGPoint
extension GraphicsContext {
    /// Vẽ với bản sao trạng thái (dịch, xoay, cắt, mờ). Nhẹ hơn drawLayer vì không mở lớp vẽ phụ trên GPU.
    func scoped(_ f: (inout GraphicsContext) -> Void) { var c = self; f(&c) }
}
func pt(_ x: Double, _ y: Double) -> P { P(x: x, y: y) }
func + (a: P, b: P) -> P { P(x: a.x + b.x, y: a.y + b.y) }
func - (a: P, b: P) -> P { P(x: a.x - b.x, y: a.y - b.y) }
func * (a: P, s: Double) -> P { P(x: a.x * s, y: a.y * s) }
func lerp(_ a: P, _ b: P, _ t: Double) -> P { a + (b - a) * t }
func len(_ a: P) -> Double { hypot(a.x, a.y) }
func dir(_ a: Double) -> P { P(x: cos(a), y: -sin(a)) }

/// Đọc chuỗi đường SVG (M L C Q Z, toạ độ tuyệt đối) và nhớ lại kết quả.
enum SVG {
    private static var cache: [String: Path] = [:]
    static func path(_ s: String) -> Path {
        if let p = cache[s] { return p }
        var p = Path(), cmd: Character = "M", n: [Double] = [], cur = ""
        func num() { if let v = Double(cur) { n.append(v) }; cur = "" }
        func flush() {
            var i = 0
            while true {
                switch cmd {
                case "M" where n.count - i >= 2: p.move(to: pt(n[i], n[i + 1])); i += 2; cmd = "L"
                case "L" where n.count - i >= 2: p.addLine(to: pt(n[i], n[i + 1])); i += 2
                case "Q" where n.count - i >= 4: p.addQuadCurve(to: pt(n[i + 2], n[i + 3]), control: pt(n[i], n[i + 1])); i += 4
                case "C" where n.count - i >= 6: p.addCurve(to: pt(n[i + 4], n[i + 5]), control1: pt(n[i], n[i + 1]), control2: pt(n[i + 2], n[i + 3])); i += 6
                default: n = []; return
                }
            }
        }
        for ch in s {
            if ch.isLetter { num(); flush(); if ch == "Z" { p.closeSubpath() } else { cmd = ch } }
            else if ch == " " || ch == "," { num() }
            else if ch == "-" { num(); cur = "-" }
            else if ch == ".", cur.contains(".") { num(); cur = "." }
            else { cur.append(ch) }
        }
        num(); flush(); cache[s] = p; return p
    }
}

/// Đường cong mượt đi qua các điểm.
func smooth(_ q: [P], closed: Bool = true) -> Path {
    var p = Path(); let n = q.count; guard n > 2 else { return p }
    func at(_ i: Int) -> P { closed ? q[(i + n) % n] : q[min(n - 1, max(0, i))] }
    p.move(to: q[0])
    for i in 0..<(closed ? n : n - 1) { let a = at(i - 1), b = at(i), c = at(i + 1), d = at(i + 2)
        p.addCurve(to: c, control1: b + (c - a) * (1 / 6), control2: c - (d - b) * (1 / 6)) }
    if closed { p.closeSubpath() }
    return p
}
/// Dải thuôn có bề rộng riêng ở từng điểm: chân, cổ, đuôi.
func ribbon(_ q: [(P, Double)], cap: Double = 0.85) -> Path {
    var l: [P] = [], r: [P] = []; let n = q.count
    for i in 0..<n { let t = q[min(n - 1, i + 1)].0 - q[max(0, i - 1)].0, m = max(0.001, len(t)), v = pt(-t.y / m, t.x / m); l.append(q[i].0 + v * q[i].1); r.append(q[i].0 - v * q[i].1) }
    let a = q[0].0 - q[1].0, b = q[n - 1].0 - q[n - 2].0
    return smooth([q[0].0 + a * (cap * q[0].1 / max(0.001, len(a)))] + l + [q[n - 1].0 + b * (cap * q[n - 1].1 / max(0.001, len(b)))] + r.reversed())
}
/// Khớp giữa của hai đoạn xương.
func joint(_ a: P, _ b: P, _ l1: Double, _ l2: Double, _ side: Double) -> P {
    let d = b - a, m = min(max(len(d), abs(l1 - l2) + 0.1), l1 + l2 - 0.05), u = d * (1 / max(0.001, len(d)))
    let x = (l1 * l1 - l2 * l2 + m * m) / (2 * m), y = sqrt(max(0, l1 * l1 - x * x))
    return a + u * x + pt(-u.y, u.x) * (y * side)
}

enum PetKind: String, Codable, CaseIterable, Identifiable {
    case tabby, calico, corgi, phuquoc, fox, rabbit, capy, duck
    var id: String { rawValue }
    var title: String { switch self { case .tabby: "Mèo mướp"; case .calico: "Mèo tam thể"; case .corgi: "Corgi"; case .phuquoc: "Chó Phú Quốc"; case .fox: "Cáo đỏ"; case .rabbit: "Thỏ nâu"; case .capy: "Capybara"; case .duck: "Vịt cổ xanh" } }
    var defaultName: String { switch self { case .tabby: "Mướp"; case .calico: "Vện"; case .corgi: "Bánh Mì"; case .phuquoc: "Mực"; case .fox: "Lửa"; case .rabbit: "Cà Rốt"; case .capy: "Bưởi"; case .duck: "Cạc" } }
    var food: String { switch self { case .tabby, .calico: "cá khô"; case .corgi, .phuquoc: "khúc xương"; case .fox: "quả mọng"; case .rabbit: "cà rốt"; case .capy: "dưa hấu"; case .duck: "hạt thóc" } }
    var cat: Bool { self == .tabby || self == .calico }
    var dog: Bool { self == .corgi || self == .phuquoc }
}

struct Breed {
    var L = 34.0, step = 10.0, speed = 22.0, size = 0.96, reach = 27.0   // reach: từ giữa thân tới chỗ đặt thức ăn
    // Toạ độ theo khung SVG 32x32, mặt hướng trái
    var neck = pt(9.4, 15.4), big = 1.14, front = pt(11.4, 21.2), hind = pt(24.9, 21.2), leg = 8.4, far = 3.1, belly = 24.6
    var tail = pt(26.6, 13.8), eye = pt(6.5, 11.6), er = pt(0.86, 1.32), blush = pt(8.9, 14.1), mouth = pt(3.6, 14.4)
    var ground: Double { front.y + leg }

    static let all: [PetKind: Breed] = [
        .tabby: Breed(), .calico: Breed(),
        .fox: Breed(step: 11, speed: 28, tail: pt(23.4, 17.4)),
        .corgi: Breed(L: 34, step: 7, speed: 24, size: 1.0, reach: 28, neck: pt(9.6, 12.6), big: 1.2, front: pt(9.7, 20), hind: pt(24.7, 20.4), leg: 5.6, belly: 22.4, tail: pt(25.6, 14.6), eye: pt(7.4, 9.5), er: pt(0.8, 1.2), blush: pt(8.6, 11.9), mouth: pt(4.2, 12.6)),
        .phuquoc: Breed(L: 34, step: 12, speed: 32, size: 0.98, reach: 28, neck: pt(9.6, 12.6), big: 1.12, front: pt(9.7, 20), hind: pt(24.9, 20.4), leg: 9, belly: 22.6, tail: pt(25.8, 12.8), eye: pt(7.4, 9.5), er: pt(0.8, 1.2), blush: pt(8.8, 12), mouth: pt(4.2, 12.6)),
        .rabbit: Breed(L: 24, step: 16, speed: 32, size: 0.84, reach: 27, neck: pt(11, 16), big: 1.04, front: pt(11, 21), leg: 8.7, tail: pt(27, 14), eye: pt(7.4, 12.7), er: pt(0.95, 1.2), blush: pt(8.6, 15.8), mouth: pt(4.4, 16.6)),
        .capy: Breed(L: 36, step: 6, speed: 14, size: 1.0, reach: 30, neck: pt(12, 16), big: 1.1, front: pt(13.2, 24.4), hind: pt(25.8, 24.4), leg: 5.2, far: 2.6, belly: 26.2, eye: pt(9.7, 11.9), er: pt(0.8, 0.95), blush: pt(10.8, 14.6), mouth: pt(5.6, 16.9)),
        .duck: Breed(L: 20, step: 7, speed: 14, size: 0.76, reach: 28, neck: pt(8.6, 15), big: 1, front: pt(15, 26.6), hind: pt(18, 26.6), leg: 6.4, belly: 29.8, eye: pt(10.3, 6.3), er: pt(0.8, 0.95), blush: pt(11.2, 8.4), mouth: pt(4, 8)),
    ]
}

/// Tư thế là một véc-tơ để chuyển mượt giữa hai tư thế bất kỳ. Đơn vị theo khung SVG.
struct Pose {
    var v = SIMD16<Double>()
    var drop: Double { get { v[0] } set { v[0] = newValue } }      // thân hạ xuống
    var tilt: Double { get { v[1] } set { v[1] = newValue } }      // ngửa thân quanh hông, dương là nâng ngực
    var head: Double { get { v[2] } set { v[2] = newValue } }      // ngẩng đầu
    var hx: Double { get { v[3] } set { v[3] = newValue } }
    var hy: Double { get { v[4] } set { v[4] = newValue } }
    var foldH: Double { get { v[5] } set { v[5] = newValue } }     // gập chân sau
    var foldF: Double { get { v[6] } set { v[6] = newValue } }     // gập chân trước
    var gait: Double { get { v[7] } set { v[7] = newValue } }
    var tail: Double { get { v[8] } set { v[8] = newValue } }
    var hang: Double { get { v[9] } set { v[9] = newValue } }
    var eye: Double { get { v[10] } set { v[10] = newValue } }     // 1 mở, 0 nhắm, -1 cười híp

    enum Kind: CaseIterable { case stand, walk, run, sit, lie, sleep, eat, held, happy }
    static func make(_ k: Kind, _ kind: PetKind) -> Pose {
        let b = Breed.all[kind]!; var p = Pose(); p.eye = 1
        let rab = kind == .rabbit, duck = kind == .duck, capy = kind == .capy, down = b.ground - b.belly + 0.1
        switch k {
        case .stand: break
        case .walk: p.gait = 1
        case .run: p.gait = 1.6; p.head = 0.05; p.tail = 0.22
        case .sit:
            if duck { p.drop = 3.2; break }; if rab { p.tilt = 0.12; p.head = 0.06; break }
            p.tilt = capy ? 0.3 : kind == .corgi ? 0.4 : 0.5; p.drop = down * (capy ? 0.8 : 0.86); p.foldH = 1; p.hx = capy ? 0.6 : 1.2; p.hy = 0.4; p.tail = 0.3
        case .lie, .sleep:
            if duck { p.drop = 3.2; if k == .sleep { p.eye = 0; p.hy = 5.6; p.hx = 2 }; break }
            p.drop = rab ? 3.6 : down; p.foldH = 1; p.foldF = 1; p.tail = 0.34; p.hy = rab ? -0.6 : 0
            if k == .sleep { p.eye = 0; p.hy = rab ? 2.6 : capy ? 2.2 : max(1, b.ground - (b.neck.y + 3.2) - down); p.hx = rab ? 0 : 0.4; p.head = -0.05 }
        case .eat:
            if duck { p.tilt = -0.42; p.head = -0.5; p.hy = 2; p.eye = 0.7; break }
            p.tilt = rab ? -0.08 : capy ? -0.1 : -0.24; p.head = rab ? -0.3 : -0.42; p.hy = rab ? 3.4 : capy ? 3 : 3.6; p.hx = -0.6; p.eye = 0.7
        case .held: p.hang = 1; p.tilt = 0.34; p.tail = 0.5
        case .happy: p.eye = -1; p.head = 0.14; p.tilt = rab || duck ? 0.06 : 0.05
        }
        return p
    }
}

/// Từng phần hình thú, đọc từ SVG trong gói app và nhớ lại ở vài cỡ để nét ở mọi kích thước.
enum PetArt {
    struct Part { var img: Image; var box: CGRect }
    private static var cache: [String: Part?] = [:]
    static func purge() { cache = [:]; svg = [:] }
    private static var svg: [String: NSImage] = [:]
    static let levels: [Double] = [3, 4.5, 7, 11]
    static func get(_ kind: PetKind, _ name: String, _ res: Double) -> Part? {
        let r = levels.first { $0 >= res * 0.95 } ?? 11, key = "\(kind.rawValue)-\(name)", ck = "\(key)@\(r)"
        if let p = cache[ck] { return p }
        if svg[key] == nil, let u = Bundle.main.resourceURL?.appendingPathComponent("pets/\(key).svg") { svg[key] = NSImage(contentsOf: u) }
        let p = svg[key].flatMap { raster($0, r) }; cache[ck] = .some(p); return p
    }
    private static func raster(_ im: NSImage, _ r: Double) -> Part? {
        let pad = 5.0, n = Int((32 + pad * 2) * r); guard let c = CGContext(data: nil, width: n, height: n, bitsPerComponent: 8, bytesPerRow: n * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        NSGraphicsContext.saveGraphicsState(); NSGraphicsContext.current = NSGraphicsContext(cgContext: c, flipped: false)
        im.draw(in: CGRect(x: pad * r, y: pad * r, width: 32 * r, height: 32 * r)); NSGraphicsContext.restoreGraphicsState()
        guard let d = c.data?.assumingMemoryBound(to: UInt8.self), let full = c.makeImage() else { return nil }
        var x0 = n, y0 = n, x1 = -1, y1 = -1
        for y in 0..<n { for x in 0..<n where d[(y * n + x) * 4 + 3] > 0 { x0 = min(x0, x); x1 = max(x1, x); y0 = min(y0, y); y1 = max(y1, y) } }
        guard x1 >= x0 else { return nil }
        x0 = max(0, x0 - 1); y0 = max(0, y0 - 1); x1 = min(n - 1, x1 + 1); y1 = min(n - 1, y1 + 1)
        guard let cut = full.cropping(to: CGRect(x: x0, y: y0, width: x1 - x0 + 1, height: y1 - y0 + 1)) else { return nil }
        return Part(img: Image(decorative: cut, scale: 1).interpolation(.high), box: CGRect(x: Double(x0) / r - pad, y: Double(y0) / r - pad, width: Double(cut.width) / r, height: Double(cut.height) / r))
    }
}

struct Critter {
    var kind: PetKind
    var pose: Pose
    var t = 0.0              // giây, cho thở, đuôi, tai
    var phase = 0.0          // chu kỳ bước
    var look = 0.0           // đầu ngẩng cúi thêm
    var mouth = 0.0          // 0 ngậm, 1 há
    var wag = 0.3            // đuôi vẫy
    var young = 0.0          // 1 là còn nhỏ
    var shadow = true
    var res = 11.0           // số điểm ảnh cho một đơn vị SVG
    static let unit = 1.62   // một đơn vị SVG trong hệ toạ độ thú

    private func c(_ x: UInt32, _ a: Double = 1) -> GraphicsContext.Shading { .color(Color(hex: x, a)) }
    private func frac(_ x: Double) -> Double { x - x.rounded(.down) }
    private func put(_ g: GraphicsContext, _ n: String) { if let p = PetArt.get(kind, n, res) { g.draw(p.img, in: p.box) } }
    /// Vẽ một phần sau khi xoay quanh `o`.
    private func turn(_ g: GraphicsContext, _ o: P, _ a: Double, _ f: (inout GraphicsContext) -> Void) { g.scoped { l in l.translateBy(x: o.x, y: o.y); l.rotate(by: .radians(a)); l.translateBy(x: -o.x, y: -o.y); f(&l) } }

    func draw(_ g0: GraphicsContext) {
        let b = Breed.all[kind]!; var g = g0
        if shadow && pose.hang < 0.5 {
            let r = b.L * 0.5 + 9, x = 1.0
            g.fill(oval(x, 0.2, r, 2.4), with: .radialGradient(Gradient(colors: [.black.opacity(0.3), .black.opacity(0)]), center: pt(x, 0.2), startRadius: r * 0.25, endRadius: r))
        }
        if pose.hang < 0.3 { g.clip(to: box(-200, -200, 400, 200.6)) }
        g.scaleBy(x: -Self.unit, y: Self.unit); g.translateBy(x: -16.4, y: -b.ground)
        body(g, b)
    }

    private func body(_ g: GraphicsContext, _ b: Breed) {
        let asleep = pose.eye < 0.14 && pose.eye > -0.4, on = min(1, pose.gait), rab = kind == .rabbit, duck = kind == .duck
        let breath = (asleep ? 0.028 : 0.012) * sin(t * (asleep ? 1.5 : 2.3))
        // Nhún theo bước; thỏ thì nhảy, vịt thì lạch bạch
        var bob = -0.42 * abs(sin(phase * 2 * .pi)) * on, rock = 0.018 * sin(phase * 4 * .pi) * on
        if rab { let u = frac(phase), a = u > 0.42 ? (u - 0.42) / 0.58 : 0; bob = a > 0 ? -5.4 * sin(a * .pi) * on : 0.5 * sin(u / 0.42 * .pi) * on; rock = a > 0 ? 0.2 * cos(a * .pi) * on : 0 }
        if duck { rock = 0.09 * sin(phase * 2 * .pi) * on; bob = -0.3 * abs(cos(phase * 2 * .pi)) * on }
        let hip = rab ? pt(20, 26) : b.hind, y = pose.drop + bob + (duck ? -3.4 : 0), a = pose.tilt + rock
        func B(_ p: P) -> P { let d = p - hip; return pt(hip.x + d.x * cos(a) - d.y * sin(a), hip.y + d.x * sin(a) + d.y * cos(a) + y) }   // điểm trên thân sau khi xoay
        func torso(_ g: GraphicsContext, _ f: (inout GraphicsContext) -> Void) { g.scoped { l in l.translateBy(x: 0, y: y); l.translateBy(x: hip.x, y: hip.y); l.rotate(by: .radians(a)); l.translateBy(x: -hip.x, y: -hip.y); f(&l) } }

        if duck { feet(g, b, B, far: true) } else if !rab { leg(g, b, 0, B(b.front + pt(b.far, 0)), "legfar", pose.foldF < 0.5); if pose.foldH < 0.5 { leg(g, b, 1, B(b.hind + pt(-b.far, 0)), "legfar") } }
        let sway = wag * (kind.dog ? 0.34 * sin(t * 12) : 0.26 * sin(t * 1.9))
        let wagged: (GraphicsContext) -> Void = { g in torso(g) { l in turn(l, b.tail, pose.tail + sway) { m in put(m, "tail") } } }
        if !rab { wagged(g) }
        if duck { face(g, b, B) }
        torso(g) { l in l.translateBy(x: 0, y: b.belly); l.scaleBy(x: 1, y: 1 + breath); l.translateBy(x: 0, y: -b.belly); put(l, "body") }
        if rab { wagged(g) }
        if duck { feet(g, b, B, far: false); return }
        if !rab {
            if pose.foldF > 0.5 { let q = B(b.front); g.scoped { l in l.translateBy(x: q.x - 15.4, y: b.ground - 29.8); put(l, "paw") } } else { leg(g, b, 2, B(b.front), "leg") }
            if pose.foldH > 0.5 { let q = B(b.hind), s = kind == .corgi ? 0.86 : 0.92; g.scoped { l in l.translateBy(x: q.x - 0.4, y: b.ground); l.scaleBy(x: s, y: s * (1 + breath)); l.translateBy(x: -21.4, y: -29.8); put(l, "haunch") } } else { leg(g, b, 3, B(b.hind), "leg") }
        }
        face(g, b, B)
    }

    /// Chân nối từ khớp trên thân tới bàn chân; tự co giãn cho vừa khoảng cách.
    private func leg(_ g: GraphicsContext, _ b: Breed, _ i: Int, _ top: P, _ part: String, _ show: Bool = true) {
        guard show else { return }
        let front = i % 2 == 0, on = min(1, pose.gait), run = ((pose.gait - 1) / 0.6).clamped(0, 1)
        var f = pt((front ? b.front.x : b.hind.x) + (i < 2 ? (front ? b.far : -b.far) : 0), b.ground - (i < 2 ? 0.45 : 0))
        if front { f.x += (top.x - f.x) * min(1, abs(pose.tilt) * 2.4) }
        if on > 0.01 {
            let walk = [0.5, 0.75, 0, 0.25][i], trot = [0.5, 0, 0, 0.5][i], u = frac(phase + walk + (trot - walk) * run), st = 0.62 - 0.14 * run, A = b.step / Self.unit * (1 + 0.45 * run)
            if u < st { f.x -= A * (0.5 - u / st) * on } else { let q = (u - st) / (1 - st), e = q * q * (3 - 2 * q); f.x -= A * (e - 0.5) * on; f.y -= (b.leg * 0.2 + 1.1 * run) * sin(q * .pi) * on }
        }
        if pose.hang > 0.01 { f = lerp(f, top + pt((front ? -1 : 1.4) + 0.9 * sin(t * 5 + Double(i) * 1.7), b.leg * 0.96), pose.hang) }
        let d = f - top, l = max(1, len(d))
        g.scoped { m in m.translateBy(x: top.x, y: top.y); m.rotate(by: .radians(atan2(d.y, d.x) - .pi / 2)); m.scaleBy(x: 1, y: l / b.leg); m.translateBy(x: -16, y: -4); m.scaleBy(x: 1, y: b.leg / legLen); m.translateBy(x: 0, y: 4 * (legLen / b.leg - 1)); put(m, part) }
    }
    private var legLen: Double { switch kind { case .corgi: 5.4; case .phuquoc: 8.6; case .capy: 4.6; default: 8.2 } }   // độ dài vẽ trong tools/pets.py

    private func feet(_ g: GraphicsContext, _ b: Breed, _ B: (P) -> P, far: Bool) {
        let i = far ? 0.5 : 0, u = frac(phase + i), on = min(1, pose.gait), sw = u > 0.6 ? sin((u - 0.6) / 0.4 * .pi) : 0, top = B(pt(far ? 14 : 17.4, 27))
        var f = pt((far ? 14 : 17.4) - (u < 0.6 ? 2 - 4 * u / 0.6 : -2 + 4 * (u - 0.6) / 0.4) * on, b.ground - (far ? 0.4 : 0) - 1.6 * sw * on)
        if pose.hang > 0 { f = lerp(f, top + pt(0.6 * sin(t * 5 + i), 5), pose.hang) }
        let col = c(far ? 0xD9791E : 0xF79A2E)
        g.stroke(Path { $0.move(to: top); $0.addLine(to: f + pt(0, -0.7)) }, with: col, style: StrokeStyle(lineWidth: 1.3, lineCap: .round))
        g.fill(SVG.path("M0.8 0 L0.5 -1.1 C-1 -1.5 -3 -1 -3.6 -0.3 C-3.7 0 -3.4 0 -3 0 Z").applying(.init(translationX: f.x, y: f.y)), with: col)
    }

    // MARK: Đầu

    private func face(_ g: GraphicsContext, _ b: Breed, _ B: (P) -> P) {
        let n = B(b.neck) + pt(pose.hx, pose.hy), s = b.big * (1 + 0.1 * young), a = pose.head + look * 0.8 + (kind == .duck ? pose.tilt : 0)
        g.scoped { l in
            l.translateBy(x: n.x, y: n.y); l.rotate(by: .radians(a)); l.scaleBy(x: s, y: s); l.translateBy(x: -b.neck.x, y: -b.neck.y)
            func tw(_ i: Double) -> Double { pow(max(0, sin(t * 0.7 + i * 2.1)), 24) * 0.2 }
            switch kind {
            case .corgi, .phuquoc: turn(l, pt(9, 7), -0.5 - tw(1)) { m in m.opacity = 1; m.translateBy(x: -2.4, y: 1); ear(m); if let p = PetArt.get(kind, "ear", res) { shrink(&m); m.clipToLayer { q in q.draw(p.img, in: p.box) }; m.fill(box(0, -4, 20, 16), with: c(0x4A2416, 0.28)) } }
            case .tabby, .calico, .fox: turn(l, pt(6, 9), -tw(1)) { m in put(m, "earfar") }
            case .capy: turn(l, pt(12, 8), -tw(1)) { m in m.translateBy(x: -4.6, y: 0.3); put(m, "ear") }
            case .rabbit: turn(l, pt(9, 9), tw(1) + 0.05 * sin(t * 1.3) + (pose.eye < 0.14 && pose.eye > -0.4 ? 0.3 : 0)) { m in put(m, "earfar") }
            default: break }
            put(l, "head")
            switch kind { case .corgi, .phuquoc: turn(l, pt(11.4, 8), tw(0)) { m in ear(m) }; case .capy: put(l, "ear"); put(l, "orange"); default: break }
            eye(l, b); smile(l, b)
        }
    }
    private func shrink(_ m: inout GraphicsContext) { let s = kind == .phuquoc ? 0.8 : 0.9; m.translateBy(x: 11.4, y: 8.4); m.scaleBy(x: s, y: s); m.translateBy(x: -11.4, y: -8.4) }
    private func ear(_ g: GraphicsContext) { var m = g; shrink(&m); put(m, "ear") }
    /// Mắt tròn đen có hai đốm sáng. Mức âm là cười híp.
    private func eye(_ l: GraphicsContext, _ b: Breed) {
        let o = pose.eye, r = b.er, dark: UInt32 = 0x2E1E2B
        l.scoped { m in m.translateBy(x: b.eye.x, y: b.eye.y)
            if o < 0.14 { let up = o < -0.3, w = max(0.95, r.x * 1.25); var p = Path(); p.move(to: pt(-w, up ? 0.45 : -0.1)); p.addQuadCurve(to: pt(w, up ? 0.45 : -0.1), control: pt(0, up ? -1.5 : 1.2)); m.stroke(p, with: c(dark), style: StrokeStyle(lineWidth: 0.55, lineCap: .round)) }
            else { let h = r.y * min(1, o); m.fill(oval(0, 0, r.x, h), with: c(dark)); m.fill(oval(-0.26, -h * 0.4, r.x * 0.36, r.x * 0.36 * min(1, o)), with: c(0xFFFFFF)); m.fill(oval(0.26, h * 0.42, r.x * 0.18, r.x * 0.18), with: c(0xFFFFFF, 0.7)) } }
        if kind == .duck { return }
        l.fill(oval(b.blush.x, b.blush.y, 1.25, 0.72), with: c(0xF4736E, kind == .capy || kind == .phuquoc ? 0.42 : 0.36))
    }
    private func smile(_ l: GraphicsContext, _ b: Breed) {
        guard kind != .duck else { return }
        l.scoped { m in m.translateBy(x: b.mouth.x, y: b.mouth.y)
            if mouth > 0.1 { m.fill(SVG.path("M-1 -0.2 C0 0.3 1.4 0.3 2.4 -0.4 C2.4 1.5 1.4 2.3 0.4 2.2 C-0.6 2.1 -1.1 1.1 -1 -0.2 Z"), with: c(0x7C2A3A)); m.fill(oval(0.5, 1.5, 0.85, 0.55), with: c(0xF58A98)) }
            else { m.stroke(SVG.path("M-1 0 C-0.4 0.9 0.8 1 1.9 0"), with: c(0x5A2E33, 0.85), style: StrokeStyle(lineWidth: 0.42, lineCap: .round)) } }
    }
}

/// Bảng hình thử: mọi con thú ở mọi tư thế.
enum CritterSheet {
    @MainActor static func write(_ path: String, _ z: Double, _ kinds: [PetKind] = PetKind.allCases) {
        let poses = Pose.Kind.allCases, W = 92.0 * z, H = 74.0 * z
        let v = Canvas { g, _ in for (r, k) in kinds.enumerated() { for (i, p) in poses.enumerated() {
            var l = g; l.translateBy(x: (Double(i) + 0.44) * W, y: (Double(r) + 0.9) * H); l.scaleBy(x: z, y: z)
            Critter(kind: k, pose: .make(p, k), t: 1.3, phase: p == .run ? 0.66 : 0.3, mouth: p == .happy ? 1 : 0).draw(l) } } }
            .frame(width: W * Double(poses.count), height: H * Double(kinds.count)).background(Color(hex: 0xB9C7CC))
        let r = Snap(v, 1)
        if let c = r.cgImage { try? NSBitmapImageRep(cgImage: c).representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path)) }
    }
}
