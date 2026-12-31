import SwiftUI

// Cảnh của mười theme thêm sau: năm thành phố và năm phong cách.

extension Pen {
    /// Thú Fluent: nhún và lắc nhẹ theo nhịp chân. Hình gốc quay trái.
    func beast(_ n: String, _ x: Double, _ y: Double, _ z: Double, right: Bool = false, walk: Double? = nil, alpha: Double = 1, hue: Double = 0) {
        let p = walk ?? 0; put("cast-\(n)\(Int(hue * 10))", Art.castFrame, x, y - (walk == nil ? 0 : 1.5 * z * k * abs(sin(p))), z, flip: right, alpha: alpha, rot: walk == nil ? 0 : 0.045 * sin(p)) { Art.cast($0, n, hue: hue) }
    }
    /// Đi lại trong một đoạn của dock (0...1).
    func pace(_ a: Double, _ b: Double, _ sec: Double, _ off: Double) -> (x: Double, flip: Bool, a: Double) {
        let u = (t / sec + off).truncatingRemainder(dividingBy: 2), back = u >= 1, v = back ? 2 - u : u; return ((a + (b - a) * v) * w, back, min(1, min(frac(u), 1 - frac(u)) * sec * 0.9))
    }
    /// Bóng soi dưới nước.
    func mirror(_ l: GraphicsContext, _ key: String, _ f: CGRect, _ x: Double, _ z: Double, _ a: Double, flip: Bool = false, _ p: (Ink) -> Void) {
        l.scoped { m in m.translateBy(x: x + 1.4 * k * sin(t * 0.9 + x * 0.01), y: top); m.scaleBy(x: 1, y: -0.58); Art.put(m, key, f, 0, 0, z * k, flip: flip, alpha: a, p) }
    }
    func ripples(_ l: GraphicsContext, _ n: Int, _ hi: UInt32, _ a: Double) { var p = Path(); for i in 0..<n { let x = hash(i, 6) * w + 6 * k * sin(t * 0.5 + Double(i)), y = top + pow(hash(i, 7), 1.2) * h; p.addRect(CGRect(x: x, y: y, width: (10 + 34 * hash(i, 8)) * k, height: 0.9)) }; l.fill(p, with: c(hi, a)) }
    /// Dãy sương trôi ngang.
    func haze(_ n: Int, _ y0: Double, _ y1: Double, _ col: UInt32, _ a: Double, _ sp: Double = 5) {
        for i in 0..<n { let W = (170 + 130 * hash(i, 2)) * k, x = (hash(i) * w + t * sp * (0.6 + hash(i, 1)) * k).truncatingRemainder(dividingBy: w + W * 2) - W, y = top - (y0 + (y1 - y0) * hash(i, 4)) * k, e = min(1, max(0, min(x, w - x) - shape.radius) / W)
            g.scoped { m in m.translateBy(x: x, y: y); m.scaleBy(x: 1, y: 0.055); m.fill(oval(0, 0, W, W), with: .radialGradient(Gradient(colors: [Color(hex: col, a * e), Color(hex: col, 0)]), center: .zero, startRadius: 0, endRadius: W)) } }
    }
    /// Dải núi vẽ một lần, thấp dần về hai đầu.
    func range(_ key: String, _ s: Double, _ H: Double, _ cs: [UInt32], _ a: Double = 1) {
        let L = w / k - shape.radius * 1.4 / k; Art.put(g, "\(key)\(Int(L))", CGRect(x: 0, y: -62, width: L, height: 64), shape.radius * 0.7, top, k, alpha: a) { i in
            var p = Path(), r = Path(); p.move(to: pt(0, 1)); var x = 0.0; while x <= L { let e = min(1, min(x, L - x) / 160), y = -H * e * (0.52 + 0.3 * sin(x * 0.011 * s + s * 3) + 0.14 * sin(x * 0.029 * s + s) + 0.05 * sin(x * 0.083 * s)); p.addLine(to: pt(x, y)); if x == 0 { r.move(to: pt(x, y)) } else { r.addLine(to: pt(x, y)) }; x += 3 }; p.addLine(to: pt(L, 1)); p.closeSubpath(); i.v(p, cs); i.s(r, 0xFFFFFF, 0.6, 0.35) }
    }
    func smokeUp(_ x: Double, _ y: Double, _ n: Int, _ H: Double, _ col: UInt32, _ a: Double, _ sp: Double = 0.15, _ r0: Double = 1.5, _ r1: Double = 6) { for j in 0..<n { let v = frac(t * sp + Double(j) / Double(n)), r = (r0 + r1 * v) * k; g.fill(oval(x + (8 * v + 2 * sin(t * 0.7 + v * 6)) * k, y - H * v * k, r * 1.2, r), with: c(col, a * (1 - v))) } }
    func petals(_ n: Int, _ cs: [UInt32], _ z: Double, _ path: String) { let q = SVG.path(path); for i in 0..<Int(w / (Double(n) * k)) { let u = frac(t * (0.05 + 0.04 * hash(i, 1)) + hash(i)), x = (hash(i, 2) * w + u * 60 * k + 8 * k * sin(t * 0.9 + Double(i))).truncatingRemainder(dividingBy: w), y = 10 * k + u * (top - 8 * k), a = t * 1.1 + Double(i); g.scoped { l in l.opacity = min(1, u * 6) * min(1, (1 - u) * 6) * edge(x); l.translateBy(x: x, y: y); l.rotate(by: .radians(a)); l.scaleBy(x: k * z, y: k * z * (0.4 + 0.6 * abs(cos(a * 0.8)))); l.fill(q, with: c(cs[i % cs.count])) } } }
    /// Bờ kè đá dọc mép trên.
    func quay(_ a: Double, _ b: Double, _ top1: UInt32, _ low: UInt32) { let L = max(shape.radius * 0.8, a * w), R = min(w - shape.radius * 0.8, b * w); g.fill(Path(roundedRect: CGRect(x: L, y: top - 1.6 * k, width: R - L, height: 4.4 * k), cornerRadius: 1.6 * k), with: .linearGradient(Gradient(colors: [Color(hex: top1), Color(hex: low)]), startPoint: pt(0, top - 1.6 * k), endPoint: pt(0, top + 2.8 * k))) }
    /// Giữ hình nằm gọn trong hai đầu dock.
    func hold(_ x: Double, _ half: Double) -> Double { let m = half * k + shape.radius * 0.5; return m * 2 > w ? w / 2 : min(max(x, m), w - m) }
    /// Trải một hình dọc theo cả dock, thu nhỏ ở hai đầu.
    func strip(_ n: Int, _ f: (Int, Double, Double) -> Void) { for i in 0..<n { let u = (Double(i) + 0.5) / Double(n); f(i, u * w, n == 1 ? 0.7 : 0.72 + 0.28 * sin(u * .pi)) } }

    // MARK: Hà Nội

    func hanoi() {
        let far: [UInt32] = [0x7FA58C, 0x9CBF9A, 0xBBD4A8], near: [UInt32] = [0x3C6E48, 0x558C52, 0x86B566], n = small ? 1 : max(4, Int(w / (200 * k)))
        strip(n) { i, x, z in put("grove\(i % 2)", Art.grove, hold(x, 124 * z), top, z * 1.02, flip: i % 2 == 1, alpha: 0.75) { Art.trees($0, 3 + i % 2, far, 34) } }; haze(6, 4, 22, 0xFFFFFF, 0.6)
        strip(small ? 1 : max(5, Int(w / (185 * k)))) { i, x, z in put("groveN\(i % 3)", Art.grove, hold(x + 40 * k, 100 * z), top, z * 0.8, flip: i % 2 == 0, alpha: 0.96) { Art.trees($0, 9 + i % 3, i % 3 == 1 ? [0x3C6E48, 0x6A8A44, 0xD8623C] : near, 21) } }
        inside { l in
            if !small { for (x, z) in [(0.105, 1.0), (0.895, 0.9)] { mirror(l, "khue", Art.khue, w * x, z, 0.2) { Art.khueVan($0) } }; mirror(l, "huc", Art.huc, w * 0.27, 1, 0.42, Art.theHuc) }
            mirror(l, "tower", Art.turtleFrame, w * 0.5, small ? 0.9 : 1.12, 0.5, Art.turtleTower); ripples(l, 80, 0xE4F4D0, 0.22); ripples(l, 30, 0x1E4634, 0.3) }
        quay(0, small ? 0.2 : 0.175, 0xD8CDB4, 0x8A7E68); quay(small ? 0.84 : 0.66, 1, 0xD8CDB4, 0x8A7E68); rim(0xE4F4D0, 0.25)
        if !small {
            put("huc", Art.huc, w * 0.27, top + 2 * k, 1, Art.theHuc); put("khue", Art.khue, w * 0.105, top - 1.6 * k, 0.98, Art.khueVan); put("cotco", Art.cotco, w * 0.895, top - 1.6 * k, 0.98, Art.flagTower)
            // Cờ trên Cột cờ
            let fx = w * 0.895, fy = top - 45 * k; g.stroke(Path { $0.move(to: pt(fx, fy)); $0.addLine(to: pt(fx, fy - 17 * k)) }, with: c(0xD8DEE8), lineWidth: 0.8 * k); wave(fx, fy - 17 * k, 15, 9.6)
            for (n, x) in [0.70, 0.735, 0.835].enumerated() { put("lamp", Art.lampFrame, x * w, top - 1.6 * k, 0.7, flip: n == 1, Art.lamp) }
            let v = pace(0.67, 0.97, 95, 0.3), f = gait(0.2, 1); put("fb\(f.0)", Art.flowerFrame, v.x, top - 1.4 * k, 0.86, flip: v.flip, alpha: v.a) { Art.flowerBike($0, 1.4 * f.1) }
            for n in 0..<3 { let s = pace(0.68, 0.98, 110 + 24 * Double(n), 0.5 + 0.43 * Double(n)), f = gait(Double(n) * 0.3, 1); put("folk\(n % 4)-\(f.0)", Art.folkFrame, s.x, top - 1.4 * k, 0.84, flip: s.flip, alpha: s.a) { Art.folk($0, n % 4, 1.4 * f.1) } }
            let y = pace(0.67, 0.98, 60, 1.2); put("cyclo", Art.cycloFrame, y.x + (y.flip ? 20 : -20) * k, top - 1.2 * k, 0.8, flip: y.flip, alpha: y.a, Art.cyclo)
        }
        put("tower", Art.turtleFrame, w * 0.5, top, small ? 0.9 : 1.12, Art.turtleTower)
        // Cụ rùa nổi lên quanh gò
        let s = pace(0.38, 0.62, 120, 0.1), up = max(0, min(1, 1.6 * sin(t * 0.09 + 1.2))); if up > 0 { g.scoped { l in l.clip(to: box(0, 0, w, top + 1.5 * k)); Art.put(l, "cast-turtle", Art.castFrame, s.x, top + (15 - 12 * up) * k, 0.42 * k, flip: !s.flip) { Art.cast($0, "turtle") } }; for d in 0..<2 { let v = frac(t * 0.4 + Double(d) / 2); g.stroke(oval(s.x, top + 2 * k, (8 + 9 * v) * k, 1.8 * k), with: c(0xF4FFE8, 0.6 * up * (1 - v)), lineWidth: 0.8) } }
        petals(56, [0xE5533A, 0xF2A23C, 0xC9D45A], 0.42, "M0 6 C-4 2 -4 -3 0 -6 C4 -3 4 2 0 6 Z")
    }
    /// Cờ đỏ sao vàng bay.
    func wave(_ x: Double, _ y: Double, _ W: Double, _ H: Double) {
        var p = Path(), n = 12; n = max(n, 2); func q(_ u: Double, _ v: Double) -> P { pt(x + u * W * k, y + v * H * k + 1.3 * k * u * sin(t * 4 - u * 6)) }
        p.move(to: q(0, 0)); for j in 1...n { p.addLine(to: q(Double(j) / Double(n), 0)) }; for j in (0...n).reversed() { p.addLine(to: q(Double(j) / Double(n), 1)) }; p.closeSubpath(); g.fill(p, with: .linearGradient(Gradient(colors: [Color(hex: 0xE4342A), Color(hex: 0xC81E1E), Color(hex: 0xF04A3A)]), startPoint: pt(x, 0), endPoint: pt(x + W * k, 0))); let m = q(0.5, 0.5); g.fill(starPath(m.x, m.y, H * 0.29 * k), with: c(0xFFEB3B))
    }

    // MARK: Sài Gòn

    func saigon() {
        let n = small ? 1 : max(4, Int(w / (215 * k))); strip(n) { i, x, z in put("sky\(i % 3)", Art.skyFrame, hold(x, 148 * z), top, z, flip: i % 2 == 1, alpha: 0.72) { Art.skyline($0, 11 + i % 3 * 7, [0xB87A8E, 0x8E6A92, 0x6A5686], 0xFFE3A0, 30) } }; haze(5, 4, 20, 0xFFD9A8, 0.42)
        if !small { strip(max(4, Int(w / (190 * k)))) { i, x, z in put("skyB\(i % 2)", Art.skyFrame, hold(x + 60 * k, 92 * z), top, 0.62 * z, flip: i % 2 == 0) { Art.skyline($0, 41 + i % 2 * 5, [0x7E5A84, 0x54427A, 0x3E3468], 0xFFD98A, 26) } } }
        inside { l in
            mirror(l, "l81", Art.l81Frame, w * (small ? 0.3 : 0.5), 1, 0.42, Art.landmark); if !small { mirror(l, "bit", Art.bitFrame, w * 0.335, 1, 0.42, Art.bitexco) }
            for i in 0..<Int(w / (17 * k)) { let x = (Double(i) + hash(i, 3)) * 17 * k, L = (0.3 + 0.55 * hash(i, 4)) * h * (0.86 + 0.14 * sin(t * 1.3 + Double(i))), q: UInt32 = [0xFFC24B, 0xFF8A5A, 0xFFE3A0, 0xF46A8A][i % 4]; l.fill(box(x, top, (1.2 + 2 * hash(i, 5)) * k, L), with: .linearGradient(Gradient(colors: [Color(hex: q, 0.45), .clear]), startPoint: pt(0, top), endPoint: pt(0, top + L))) }
            ripples(l, 90, 0xFFE0B8, 0.2); ripples(l, 40, 0x2A1E4A, 0.35) }
        quay(0, 1, 0xF0DCC4, 0x8A6E84); rim(0xFFD9B0, 0.3); let y = top - 1.4 * k
        put("l81", Art.l81Frame, w * (small ? 0.3 : 0.5), y, 0.97, Art.landmark); let lx = w * (small ? 0.3 : 0.5); glow(lx, y - 60 * k, 5 * k, 0xFF4A4A, 0.5 + 0.5 * sin(t * 2.4)); for j in 0..<7 { let u = frac(t * 0.22 + Double(j) / 7); glow(lx + (hash(j, 2) - 0.5) * 9 * k, y - (4 + 48 * u) * k, 3 * k, 0xFFF0C0, 0.8 * sin(u * .pi)) }
        if small { put("duc", Art.ducFrame, w * 0.72, y, 0.7, Art.notreDame) } else {
            put("bit", Art.bitFrame, w * 0.335, y, 1, Art.bitexco); put("duc", Art.ducFrame, w * 0.145, y, 0.96, Art.notreDame); put("benthanh", Art.benFrame, w * 0.72, y, 1, Art.benThanh)
            for (H, x, L) in [(34.0, 0.065, 3.0), (26, 0.235, -2), (32, 0.425, -3), (28, 0.59, 3), (34, 0.86, -3), (27, 0.875, 2), (30, 0.94, 3)] { put("palm\(H)", CGRect(x: -20, y: -52, width: 40, height: 54), x * w, y, 0.86) { Art.palm($0, H, L) } }
            // Trực thăng ghé bãi đáp Bitexco
            let u = frac(t / 70), hx = -40 * k + u * (w + 80 * k), hy = top - (56 + 3 * sin(t * 0.8)) * k; g.scoped { l in l.translateBy(x: hx, y: hy); l.scaleBy(x: k * 0.8, y: k * 0.8); l.fill(SVG.path("M8 0 C8 -4 2 -5 -3 -4.4 L-14 -3 L-15 -5.4 L-16.4 -5 L-15.4 -1.6 L-4 0.6 C-2 3 6 3 8 0 Z"), with: c(0x4A3E6E)); l.fill(SVG.path("M7.4 -0.6 C7 -3 4.4 -3.8 2 -3.8 L2.4 -0.4 Z"), with: c(0xFFE3B0)); l.stroke(Path { $0.move(to: pt(0, -4)); $0.addLine(to: pt(0, -6.4)); let r = 11 * abs(cos(t * 30)) + 2; $0.move(to: pt(-r, -6.4)); $0.addLine(to: pt(r, -6.4)); $0.move(to: pt(-4, 4)); $0.addLine(to: pt(6, 4)) }, with: c(0x4A3E6E), lineWidth: 0.7) }
        }
        for n in 0..<(small ? 1 : 3) { let q = [(24.0, 0.1), (31, 0.95), (20, 1.5)][n], s = small ? (x: w * 0.5, flip: false, a: 1.0) : stroll(q.0, q.1); g.scoped { l in l.opacity = s.a; l.translateBy(x: s.x, y: y + 0.4 * k); l.scaleBy(x: (s.flip ? -1 : 1) * k * 0.8, y: k * 0.8); l.translateBy(x: -20, y: -0.35 * abs(sin(t * 9 + Double(n)))); Art.put(l, "rider\(n)", Art.bikeFrame, 0, 0, 1) { Art.bike($0, n, dry: true) } } }
        // Metro số 1 chạy qua
        guard !small, let u = Pen.trainProgress(t + 30) else { return }
        let L = shape.radius * 0.8, z = 0.82, full = 62.0 * 4 * z * k, X = -20 * k + u * (w + full + 40 * k)
        g.scoped { l in l.clip(to: box(L, 0, w - L * 2, bot)); glow(X + 4 * k, y - 5 * k, 24 * k, 0xFFF3C8, 0.7, l); for i in (0..<4).reversed() { Art.put(l, i == 0 ? "metroH" : "metroC", Art.metroFrame, X - Double(i + 1) * 62 * z * k, y, z * k) { Art.metro($0, head: i == 0) } } }
    }

    // MARK: Điện Biên Phủ

    func dienbien() {
        range("db1", 1.1, 54, [0x86A9B4, 0xC2D8CC]); range("db2", 1.7, 34, [0x5C8F7E, 0xA4C89A]); haze(6, 6, 26, 0xFFFFFF, 0.6); rim(0x5A7A2E, 0.5)
        let mx = w * (small ? 0.34 : 0.5), base = top
        for (x, z, n) in small ? [(0.34, 0.5, 1)] : [(0.5, 0.95, 1), (0.13, 0.62, 2), (0.86, 0.7, 3)] { put("hill\(n)", Art.hillFrame, x * w, base, z, alpha: 0.98) { Art.hill($0, n) } }
        put("victory", Art.victory, mx, base - (small ? 0 : 4) * k, small ? 0.9 : 0.95, Art.monument)
        func ban(_ i: Ink, _ s: Int) { Art.tree(i, 0, 32, s, [0xE6A6C8, 0xF6D2E4, 0xFFFFFF]) }
        if small { put("ban1", CGRect(x: -20, y: -36, width: 40, height: 38), w * 0.72, base, 1) { ban($0, 1) } } else {
            for (x, z, f) in [(0.105, 0.9, false), (0.145, 0.74, true), (0.845, 0.92, false), (0.885, 0.78, true)] { put("stilt", Art.stiltFrame, x * w, base - 1.5 * k, z, flip: f, Art.stilt); smokeUp(x * w, base - 28 * z * k, 6, 20, 0xFFFFFF, 0.42, 0.13) }
            for (n, q) in [(0.055, 1.05), (0.185, 0.9), (0.405, 0.8), (0.595, 0.85), (0.805, 1.0), (0.935, 1.05)].enumerated() { put("ban\(n % 3)", CGRect(x: -20, y: -36, width: 40, height: 38), q.0 * w, base, q.1) { ban($0, n % 3 + 1) } }
            put("gun", Art.gunFrame, w * 0.67, base, 1, Art.gun); for x in [0.645, 0.722] { put("ferns1", Art.fernFrame, x * w, base, 0.8) { Art.fern($0, 1) } }
            for (n, x) in [0.25, 0.262, 0.31].enumerated() { let d = Int(frac(t * 0.12 + Double(n) * 0.3) * 4) == 0; put("plant\(n)", CGRect(x: -8, y: -18, width: 20, height: 20), x * w, base + (d ? 1.6 : 0.8) * k, 0.88, flip: n == 1) { Art.planter($0, [0x7A4E9C, 0x3E6E9C, 0xC2474E][n]) } }
            let b = gait(0, 0.35); put("buf\(b.0)", Art.buffaloFrame, w * 0.35 + 26 * k * sin(t * 0.05), base + 1, 0.74, flip: cos(t * 0.05) < 0) { Art.buffalo($0, Double(b.0) / 12 * 2 * .pi, boy: true) }
            // Đoàn xe thồ
            for n in 0..<4 { let s = stroll(210, 0.2 + 0.045 * Double(n)), f = gait(Double(n) * 0.29, 1); put("tho\(n % 3)-\(f.0)", Art.thoFrame, s.x, base - 0.5 * k * abs(f.1), 0.88, flip: s.flip, alpha: s.a) { Art.tho($0, n % 3, 1.5 * f.1) } }
        }
        petals(44, [0xFFFFFF, 0xF6C6DE, 0xEFA3C8], 0.44, "M0 6 C-4.6 2 -4.4 -3.4 0 -6 C4.4 -3.4 4.6 2 0 6 Z")
    }

    // MARK: Huế

    func hue() {
        range("hue1", 0.9, 46, [0x8E78B8, 0xE0A6B4]); range("hue2", 1.6, 24, [0x6A5AA0, 0xB884AC]); haze(5, 4, 18, 0xFFD9D0, 0.4)
        let span = Art.spanW, z = small ? 0.62 : 0.86, n = small ? 3 : max(3, min(6, Int(w * 0.36 / (span * z * k)))), X0 = small ? w * 0.06 : w * 0.215, step = span * z * k, y = top - 3.4 * k
        func led(_ j: Double) -> Color { Color(hue: frac(0.78 + 0.3 * sin(t * 0.16 + j * 0.35)), saturation: 0.55, brightness: 1) }
        let gx = w * (small ? 0.74 : 0.75), gz = small ? 0.62 : 1.0
        inside { l in
            for j in 0..<n { mirror(l, "span", Art.spanFrame, X0 + Double(j) * step, z, 0.36, Art.truongTien); l.scoped { m in m.blendMode = .plusLighter; for q in 0..<9 { let L = h * (0.3 + 0.55 * hash(q, j)) * (0.88 + 0.12 * sin(t * 1.4 + Double(q + j * 3))); m.fill(box(X0 + (Double(j) + (Double(q) + 0.5 * hash(q, j + 9)) / 9) * step, top, (2 + 3 * hash(q, j + 4)) * k, L), with: .linearGradient(Gradient(colors: [led(Double(j)).opacity(0.5), .clear]), startPoint: pt(0, top), endPoint: pt(0, top + L))) } } }
            mirror(l, "ngo", Art.ngoFrame, gx, gz, 0.3, Art.ngoMon); ripples(l, 90, 0xFFD9E4, 0.22); ripples(l, 40, 0x24184A, 0.3) }
        quay(small ? 0.52 : 0.6, 1, 0xE6CDC4, 0x7E6488); if !small { quay(0, 0.165, 0xE6CDC4, 0x7E6488) }; rim(0xFFD0DC, 0.28)
        for j in 0..<n { put("span", Art.spanFrame, X0 + Double(j) * step, y, z, Art.truongTien) }
        g.scoped { l in l.translateBy(x: X0, y: y); l.scaleBy(x: z * k, y: z * k); for j in 0..<n { var p = Path(); p.move(to: pt(Double(j) * span, -2)); for q in 1..<10 { let x = Double(q) * span / 10; p.addLine(to: pt(Double(j) * span + x, Art.tyTop(x))) }; p.addLine(to: pt(Double(j + 1) * span, -2)); l.stroke(p, with: .color(led(Double(j)).opacity(0.3)), lineWidth: 5); l.stroke(p, with: .color(led(Double(j))), lineWidth: 1.1) } }
        put("ngo", Art.ngoFrame, gx, top - 1.4 * k, gz, Art.ngoMon)
        if !small {
            for (x, H, s) in [(0.045, 40.0, 1), (0.062, 32, 2), (0.142, 36, 3)] { put("pt\(s)", Art.thong, x * w, top - 1.4 * k, 0.9) { Art.pineTall($0, H, s) } }; put("thienmu", Art.thienFrame, w * 0.098, top - 1.4 * k, 0.98, Art.thienMu)
            for (n, x) in [0.655, 0.848, 0.9, 0.945].enumerated() { put("phuong\(n % 3)", CGRect(x: -20, y: -36, width: 40, height: 38), x * w, top - 1.4 * k, [0.9, 1, 0.8, 0.95][n]) { Art.tree($0, 0, 32, 21 + n % 3, [0x5A7A3A, 0xD8402F, 0xFF7A4A]) } }
            for n in 0..<3 { let s = pace(0.62, 0.97, 150 + 20 * Double(n), 0.3 + 0.05 * Double(n)), f = gait(Double(n) * 0.3, 0.8); put("aotim-\(f.0)", Art.folkFrame, s.x, top - 1.2 * k, 0.86, flip: s.flip, alpha: s.a) { Art.person($0, 0x8A4FC0, 0xF7F3EE, hat: true, step: 1.3 * f.1, dress: true) } }
        }
        // Hoa đăng và thuyền rồng
        for i in 0..<(small ? 3 : 9) { let ra = small ? 0.0 : 0.18, rb = small ? 0.5 : 0.59, rv = frac(hash(i, 4) + t * (1.2 + hash(i, 5)) * k / (w * (rb - ra))), x = (ra + (rb - ra) * rv) * w, q = [UInt32(0xFF8AB4), 0xFFB36A, 0xE58AF0][i % 3], Y = top + (1.2 + 0.7 * sin(t * 1.2 + Double(i))) * k, e = edge(x) * min(1, min(rv, 1 - rv) * 14); guard e > 0 else { continue }; glow(x, Y - 2 * k, 13 * k, 0xFFC060, 0.55 * e); put("lotus\(i % 3)", Art.hoadang, x, Y, 0.72, alpha: e, rot: 0.05 * sin(t + Double(i))) { Art.lotus($0, q) } }
        if !small { let s = pace(0.17, 0.6, 130, 0.4); glow(s.x, top - 7 * k, 34 * k, 0xFFB04A, 0.35 * s.a); put("rong", Art.rongFrame, s.x, top + (1.4 + 0.6 * sin(t * 0.9)) * k, 0.84, flip: s.flip, alpha: s.a, rot: 0.012 * sin(t * 0.7), Art.dragonBoat) }
    }

    // MARK: Đà Lạt

    func dalat() {
        range("dl1", 0.75, 58, [0x8FB4D0, 0xD8E6EA]); range("dl2", 1.35, 38, [0x5E93A0, 0xB4D2CC]); haze(8, 8, 32, 0xFFFFFF, 0.7, 7); range("dl3", 2.1, 20, [0x3E7868, 0x8AB89E]); rim(0xDDEFE4, 0.3); let y = top - 0.5 * k
        let P: [(Double, Double, Int)] = small ? [(0.1, 40, 1), (0.9, 44, 2)] : [(0.035, 38, 1), (0.055, 48, 2), (0.075, 34, 3), (0.255, 46, 4), (0.275, 36, 1), (0.292, 50, 3), (0.435, 42, 2), (0.45, 32, 4), (0.655, 48, 3), (0.672, 38, 2), (0.69, 52, 1), (0.89, 44, 4), (0.91, 52, 2), (0.932, 36, 3), (0.955, 46, 1)]
        for p in P { put("pt\(p.2)-\(Int(p.1))", Art.thong, p.0 * w, y, 1, rot: 0.008 * sin(t * 0.8 + p.0 * 20)) { Art.pineTall($0, p.1, p.2) } }
        if !small { strip(max(6, Int(w / (150 * k)))) { i, x, z in for j in 0..<4 { let X = x + (hash(j, i) - 0.5) * 120 * k; put("pt\(j % 4 + 1)-\(30 + j * 4)", Art.thong, X, y, 0.62 * z, alpha: 0.6) { Art.pineTall($0, Double(30 + j * 4), j % 4 + 1) } } } }
        if small { put("ga", Art.gaFrame, w * 0.5, y, 0.86, Art.gaDaLat) } else {
            put("conga", Art.conga, w * 0.155, y, 0.98, Art.rooster); put("ga", Art.gaFrame, w * 0.55, y, 1.04, Art.gaDaLat); for (x, n) in [(0.36, 0), (0.775, 1), (0.835, 0)] { smokeUp(x * w + 11 * k, y - 28 * k, 6, 18, 0xFFFFFF, 0.5, 0.12); put("villa\(n)", Art.villaFrame, x * w, y, 0.96, flip: x > 0.8) { Art.villa($0, n) } }
            for n in 0..<3 { let s = stroll(200 + 40 * Double(n), 0.3 + 0.5 * Double(n)), f = gait(Double(n) * 0.3, 0.9); put("dlat\(n)-\(f.0)", Art.folkFrame, s.x, y, 0.84, flip: s.flip, alpha: s.a) { Art.person($0, [0xB4453A, 0x3E5A8A, 0xE0A23C][n], [0x2E3444, 0x5A4636, 0x3A4A3E][n], step: 1.4 * f.1); $0.f($0.r(-2.7, -20.4, 5.4, 2.2, 1), [0xF2E6D0, 0xE5533A, 0x5E8A6A][n]) } } }
        // Tàu hơi nước
        let L = shape.radius * 0.8; if let u = Pen.trainProgress(t + 24), !small {
            let z = 0.84, full = (62 + 61.0 * 3) * z * k, X = -20 * k + u * (w + full + 40 * k), wob = 0.25 * k * sin(t * 17)
            g.scoped { l in l.clip(to: box(L, 0, w - L * 2, bot)); for j in 0..<12 { let v = frac(t * 0.6 + Double(j) / 12), r = (2 + 8 * v) * k; l.fill(oval(X - 16 * z * k - v * 80 * k, y - (28 + 18 * v) * k, r * 1.3, r), with: c(0xFFFFFF, 0.75 * (1 - v))) }
                for i in (0..<3).reversed() { Art.put(l, "wood\(i % 2)", Art.woodFrame, X - (62 + 60 * Double(i + 1)) * z * k, y + wob, z * k) { Art.woodCar($0, i) } }; glow(X - 6 * z * k, y - 18 * z * k, 20 * k, 0xFFF3C0, 0.6, l); Art.put(l, "steam", Art.steamFrame, X - 62 * z * k, y + wob, z * k, Art.steam) } }
        // Cẩm tú cầu dọc mép
        let m = Int((w - L * 2) / (78 * k)); for i in 0..<m { let x = L + (Double(i) + 0.5) * (w - L * 2) / Double(m); put("tucau\(i % 5)", CGRect(x: -38, y: -9, width: 76, height: 18), x, top + 1 * k, 1) { q in for j in 0..<15 { Art.hydrangea(q, -34 + 68 * hash(j, i % 5), 3.4 + 3.4 * hash(j, i % 5 + 9), 2.5 + 1.4 * hash(j, i % 5 + 4), j + i % 5 * 20) } } }
        for n in 0..<(small ? 1 : 4) { let b = Double(n), x = w * (0.12 + 0.76 * frac(hash(n, 3) + t * 0.006)) + 14 * k * sin(t * 0.9 + b), yy = top - (16 + 9 * sin(t * 0.7 + b * 2)) * k, f = abs(sin(t * 9 + b)); g.scoped { l in l.opacity = edge(x); l.translateBy(x: x, y: yy); l.rotate(by: .radians(0.4 * sin(t + b))); for d in [-1.0, 1] { l.scoped { q in q.scaleBy(x: d * k * (0.25 + 0.75 * f), y: k); q.fill(SVG.path("M0 0 C1 -4.4 5.4 -5 5.6 -2.4 C5.6 -0.4 3 0.4 0 0 C2.6 0.4 4.6 1.6 3.8 3.4 C2.8 4.8 0.6 2.8 0 0 Z"), with: c([0xFFD15C, 0xFF9AC4, 0xFFFFFF, 0x8AB4FF][n])) } } } }
    }

    // MARK: Cyberpunk

    func cyberpunk() {
        let y = top - 0.5 * k, n = small ? 4 : Int(w / (62 * k)), nn = Art.neon
        strip(small ? 1 : 5) { i, x, z in put("cskyA\(i % 3)", Art.skyFrame, hold(x, 163 * z), top, z * 1.1, flip: i % 2 == 1, alpha: 0.9) { Art.skyline($0, 71 + i % 3 * 5, [0x4A2A6E, 0x3A2262, 0x241848], i % 2 == 0 ? 0xFF5FA2 : 0x4FE3F0, 34) } }
        haze(7, 6, 34, 0xFF2A8A, 0.32, 9); haze(4, 2, 12, 0x00D0FF, 0.3, 6)
        let a = shape.radius + 14 * k; for i in 0..<n { let u = (Double(i) + 0.5) / Double(n), x = a + u * (w - a * 2), j = (i * 7 + (i / 12) * 5 + 1) % 12; if !small, abs(u - 0.36) < 0.03 || abs(u - 0.7) < 0.03 { continue }; put("mega\(j)", Art.megaFrame, x, y, 0.86 + 0.14 * hash(i, 5), flip: false) { Art.mega($0, j) }; if hash(i, Int(t * 7)) > 0.06 { glow(x, y - 20 * k, 22 * k, nn[j % 5], 0.16) } }
        // Hologram cá chép bơi quanh cột sáng
        if !small { let hx = w * 0.7, hy = y - 30 * k; g.fill(poly([(hx - 5 * k, y), (hx + 5 * k, y), (hx + 26 * k, y - 50 * k), (hx - 26 * k, y - 50 * k)]), with: .linearGradient(Gradient(colors: [Color(hex: 0x00F0FF, 0.5), Color(hex: 0x00F0FF, 0.03)]), startPoint: pt(0, y), endPoint: pt(0, y - 50 * k)))
            g.scoped { l in l.blendMode = .plusLighter; for f in 0..<2 { let q = t * 0.7 + Double(f) * .pi, cx = hx + 15 * k * cos(q), cy = hy + 7 * k * sin(q), d = sin(q) > 0 ? -1.0 : 1, col = f == 0 ? UInt32(0xFF2A6D) : 0x00F0FF; let sp = (0...7).map { (e: Int) -> (P, Double) in let v = Double(e) / 7; return (pt(cx + d * (11 - 24 * v) * k, cy + 2.4 * k * sin(t * 5 - v * 4) * v), (0.6 + 4.2 * sin(min(1, v * 1.25 + 0.12) * .pi) * (1 - v * 0.3)) * k * 0.9) }; let b = ribbon(sp, cap: 0.4); l.fill(b, with: c(col, 0.42)); l.stroke(b, with: c(col, 0.95), lineWidth: 0.9); let e = sp[7].0; for s in [-1.0, 1] { l.fill(Path { $0.move(to: e); $0.addQuadCurve(to: pt(e.x - d * 9 * k, e.y + s * 6 * k), control: pt(e.x - d * 7 * k, e.y + s * 1 * k)); $0.addQuadCurve(to: e, control: pt(e.x - d * 4 * k, e.y)) }, with: c(col, 0.6)) }; for s in 0..<4 { let o = sp[1 + s].0; l.stroke(oval(o.x, o.y, 1.7 * k, 2 * k), with: c(0xFFFFFF, 0.35), lineWidth: 0.5) } }
                var sc = Path(); for j in 0..<16 { sc.addRect(CGRect(x: hx - 26 * k, y: y - (6 + Double(j) * 3 + 3 * frac(t * 0.6)) * k, width: 52 * k, height: 0.6)) }; l.fill(sc, with: c(0x9AF8FF, 0.22)) }
            put("stall", Art.stallFrame, w * 0.36, y, 1, Art.stall); glow(w * 0.36, y - 14 * k, 34 * k, 0xFF8A3A, 0.3); smokeUp(w * 0.36 + 7 * k, y - 14 * k, 5, 16, 0xFFE0D0, 0.35, 0.3, 1, 3) }
        // Xe bay hai tầng
        for i in 0..<(small ? 2 : 7) { let r = i % 2 == 0, sp = (26 + 30 * hash(i, 1)) * k, W = w + 120 * k, q = (hash(i, 2) * W + t * sp).truncatingRemainder(dividingBy: W) - 60 * k, x = r ? q : w - q, yy = top - (30 + 26 * hash(i, 3) + 1.4 * sin(t * 1.4 + Double(i))) * k, z = 0.42 + 0.3 * hash(i, 4), d = r ? 1.0 : -1; g.fill(poly([(x - d * 14 * z * k, yy - 1 * k), (x - d * 74 * z * k, yy + 0.4 * k), (x - d * 14 * z * k, yy + 1.6 * k)]), with: .linearGradient(Gradient(colors: [Color(hex: nn[i % 5], 0.75), .clear]), startPoint: pt(x - d * 14 * z * k, 0), endPoint: pt(x - d * 74 * z * k, 0))); put("av\(i % 5)", Art.avFrame, x, yy, z, flip: !r) { Art.flyer($0, nn[i % 5]) } }
        // Người và mô tô
        if !small { for i in 0..<5 { let s = stroll(130 + 26 * Double(i), 0.37 * Double(i) + 0.1), f = gait(Double(i) * 0.23, 1); put("punk\(i % 3)-\(f.0)", Art.punkFrame, s.x, y + 1 * k, 0.86, flip: s.flip, alpha: s.a) { Art.punk($0, i % 3, 1.4 * f.1) } } }
        for i in 0..<(small ? 1 : 2) { let s = small ? (x: w * 0.6, flip: false, a: 1.0) : stroll([13.0, 17][i], [0.2, 1.1][i], 50), d = s.flip ? -1.0 : 1, col = nn[i == 0 ? 0 : 2]; g.scoped { l in l.opacity = s.a; l.fill(poly([(s.x - d * 16 * k, y - 11 * k), (s.x - d * 120 * k, y - 9.4 * k), (s.x - d * 16 * k, y - 8 * k)]), with: .linearGradient(Gradient(colors: [Color(hex: 0xFF2A3A, 0.95), .clear]), startPoint: pt(s.x - d * 16 * k, 0), endPoint: pt(s.x - d * 120 * k, 0))); l.fill(poly([(s.x + d * 19 * k, y - 10 * k), (s.x + d * 80 * k, y - 15 * k), (s.x + d * 80 * k, y), (s.x + d * 19 * k, y - 8 * k)]), with: .linearGradient(Gradient(colors: [Color(hex: 0xDFFBFF, 0.7), .clear]), startPoint: pt(s.x + d * 19 * k, 0), endPoint: pt(s.x + d * 80 * k, 0))); Art.put(l, "moto\(i)", Art.motoFrame, s.x, y + 0.5 * k, 0.94 * k, flip: s.flip) { Art.moto($0, col) } } }
        // Mưa mảnh
        var rain = Path(); for i in 0..<Int(w / (15 * k)) { let v = frac(t * (1.5 + hash(i, 1)) + hash(i)), x = (Double(i) + hash(i, 2)) * 15 * k, yy = v * top; rain.move(to: pt(x, yy)); rain.addLine(to: pt(x - 1.4 * k, yy + 9 * k)) }; g.stroke(rain, with: c(0x9AD8FF, 0.3), lineWidth: 0.7)
        // Viền neon, tia dữ liệu chạy dọc mép, lâu lâu nhiễu
        inside { l in for i in 0..<Int(w / (22 * k)) { let x = (Double(i) + hash(i, 3)) * 22 * k, L = (0.25 + 0.5 * hash(i, 4)) * h; l.fill(box(x, top, (1.4 + 3 * hash(i, 5)) * k, L), with: .linearGradient(Gradient(colors: [Color(hex: nn[i % 5], 0.3 + 0.08 * sin(t * 2 + Double(i))), .clear]), startPoint: pt(0, top), endPoint: pt(0, top + L))) }
            for i in 0..<5 { let u = frac(t * (0.06 + 0.03 * Double(i)) + hash(i, 9)), Y = top + h * [0.2, 0.36, 0.55, 0.72, 0.86][i], x = u * (w + 160 * k) - 80 * k; l.fill(box(x - 70 * k, Y, 70 * k, 1), with: .linearGradient(Gradient(colors: [.clear, Color(hex: nn[i], 0.9)]), startPoint: pt(x - 70 * k, 0), endPoint: pt(x, 0))); l.fill(oval(x, Y + 0.5, 1.5 * k, 1.5 * k), with: c(nn[i])) } }
        let gl = frac(t / 6.5); if gl < 0.05 { for j in 0..<7 { let q = Int(t * 24) * 7 + j, x = hash(q, 1) * w, yy = top - hash(q, 2) * 50 * k, W = (20 + 90 * hash(q, 3)) * k; guard edge(x) > 0.5, edge(x + W) > 0.5 else { continue }; g.fill(box(x, yy, W, (1 + 2.4 * hash(q, 4)) * k), with: c(nn[j % 5], 0.8)) } }
        for (lw, al) in [(6.0, 0.16), (3, 0.3)] { g.stroke(shape.path(in: CGRect(x: 0, y: top, width: w, height: h)), with: c(0xFCEE0A, al), lineWidth: lw * k) }; rim(0xFCEE0A, 1, 1.6)
    }

    // MARK: Đế chế

    func deche() {
        let y = top - 1 * k, blue: UInt32 = 0x2F6FC4, red: UInt32 = 0xC8322A; range("dc1", 1.2, 40, [0x9CB6B0, 0xDCDCB4]); range("dc2", 1.9, 22, [0x7FA060, 0xBCC87A]); haze(4, 6, 20, 0xFFF6DC, 0.45); rim(0xE8C27A, 0.75, 1.4)
        if small { put("hall", Art.hallFrame, w * 0.42, y, 0.86) { Art.townHall($0, blue) } } else {
            for (x, s) in [(0.03, 1), (0.046, 2), (0.068, 3), (0.305, 1), (0.322, 4), (0.345, 2), (0.365, 5), (0.63, 3), (0.645, 1), (0.965, 2), (0.98, 4)] { put("treeE\(s)", CGRect(x: -20, y: -36, width: 40, height: 38), x * w, y, 0.72 + 0.3 * hash(s, 6)) { Art.tree($0, 0, 32, s + 30, [0x3E6E34, 0x5A8E40, 0x93B85A]) } }
            put("hall", Art.hallFrame, w * 0.2, y, 1.04) { Art.townHall($0, blue) }; put("keep", Art.castleFrame, w * 0.87, y, 1, Art.keep); for (x, H, col) in [(0.2 - 35.4 * k / w, 53.0 * 1.04, blue), (0.2 + 35.4 * k / w, 53 * 1.04, blue), (0.87, 55, red)] { pennon(x * w, y - H * k, col) }
            put("mineG", Art.mineFrame, w * 0.105, y, 1) { Art.mine($0, gold: true) }; put("mineS", Art.mineFrame, w * 0.29, y, 0.8) { Art.mine($0, gold: false) }; if frac(t * 0.3) < 0.15 { glow(w * 0.105 + 2 * k, y - 9 * k, 9 * k, 0xFFF3B0, 0.8) }
            // Dân làng khai mỏ, đốn gỗ
            for (n, q) in [(0.105 - 21 * k / w, false), (0.105 + 21 * k / w, true), (0.29 + 19 * k / w, true), (0.345 - 13 * k / w, false)].enumerated() { let f = Int(frac(t * 0.75 + Double(n) * 0.27) * 10), u = Double(f) / 10, a = u < 0.6 ? -1.5 * sin(u / 0.6 * .pi / 2) : -1.5 + 1.95 * (u - 0.6) / 0.4; put("worker\(n % 2)-\(f)", Art.workerFrame, q.0 * w, y, 0.84, flip: q.1) { Art.worker($0, a, [0x2F6FC4, 0xD8B06A][n % 2]) }; if u >= 0.9 || u < 0.1 { glow(q.0 * w + (q.1 ? -10 : 10) * k, y - 9 * k, 5 * k, 0xFFF0B0, 0.7) } }
            beast("deer", w * 0.4, y, 0.5, right: true); beast("deer", w * 0.42, y, 0.42)
            // Kỵ binh xanh gặp voi chiến đỏ
            for n in 0..<3 { let s = pace(0.41, 0.6, 46, 0), p = t * 6.5 + Double(n) * 1.7; put("knightB", Art.knightFrame, s.x + Double(n) * 30 * k * (s.flip ? 1 : -1), y - 2.2 * k * abs(sin(p)), 0.8, flip: !s.flip, alpha: s.a, rot: 0.06 * sin(p) * (s.flip ? 1 : -1)) { Art.knight($0, blue) } }
            let v = pace(0.79, 0.64, 62, 0.2), p = t * 2.6; put("warR", Art.warFrame, v.x, y - 1 * k * abs(sin(p)), 0.86, flip: v.flip, alpha: v.a, rot: 0.03 * sin(p)) { Art.warElephant($0, red) }
            // Máy bắn đá và mưa tên
            let cx = w * 0.455, c0 = frac(t / 7), fire = c0 < 0.08 ? c0 / 0.08 : c0 < 0.5 ? 1 : max(0, 1 - (c0 - 0.5) / 0.4), loaded = c0 > 0.92; put("cata", Art.catFrame, cx, y, 0.9, Art.catapult)
            put(loaded ? "armL" : "arm", Art.armFrame, cx + 1.8 * k, y - 17.4 * k * 0.9, 0.9, rot: -0.35 + fire * 1.9) { Art.arm($0, loaded) }; if c0 > 0.05, c0 < 0.3 { let u = (c0 - 0.05) / 0.25, X = cx + u * (w * 0.87 - 30 * k - cx), Y = y - (28 + 30 * 4 * u * (1 - u) - 14 * u) * k; for j in 0..<5 { let q = max(0, u - Double(j) * 0.02); g.fill(oval(cx + q * (w * 0.87 - 30 * k - cx), y - (28 + 120 * q * (1 - q) - 14 * q) * k, (2.6 - 0.4 * Double(j)) * k, (2.6 - 0.4 * Double(j)) * k), with: c(0xFF9A3A, 0.35 - 0.06 * Double(j))) }; g.fill(oval(X, Y, 2.4 * k, 2.3 * k), with: c(0x6E6A64)) } else if c0 >= 0.3, c0 < 0.42 { let u = (c0 - 0.3) / 0.12; for j in 0..<9 { let a = Double(j) / 8 * .pi; g.fill(oval(w * 0.87 - 30 * k + cos(a) * 15 * u * k, y - (14 + sin(a) * 15 * u - 10 * u * u) * k, (3 - 2 * u) * k, (3 - 2 * u) * k), with: c(j % 2 == 0 ? 0xD8CDB8 : 0x8A7E6E, 1 - u)) } }
            let ar = frac(t / 5.2); if ar < 0.36 { var pp = Path(), tip = Path(); for j in 0..<9 { let u = ar / 0.36 - Double(j) * 0.03; guard u > 0, u < 1 else { continue }; let X0 = w * 0.87 - 14 * k, D = -(0.2 + 0.05 * hash(j, 3)) * w, A = 24 + 6 * hash(j, 4), q = pt(X0 + D * u, y - (40 + 4 * A * u * (1 - u) - 34 * u) * k), v = pt(D, -(4 * A * (1 - 2 * u) - 34) * k), m = len(v), e = v * (1 / m); pp.move(to: q); pp.addLine(to: q - e * (9 * k)); tip.move(to: q); tip.addLine(to: q - e * (2 * k)) }; g.stroke(pp, with: c(0x6E4A2C), lineWidth: 0.9 * k); g.stroke(tip, with: c(0xF2F4F8), lineWidth: 1.5 * k) }
        }
        // Mép cỏ
        var gr = Path(), g2 = Path(); let L = shape.radius * 0.8; for i in 0..<Int((w - L * 2) / (4 * k)) { let x = L + (Double(i) + hash(i, 1)) * 4 * k, H = (2 + 3.4 * hash(i, 2)) * k; if i % 2 == 0 { gr.move(to: pt(x, top + 1)); gr.addLine(to: pt(x + 1.4 * k * sin(t * 1.2 + x * 0.02), top - H)) } else { g2.move(to: pt(x, top + 1)); g2.addLine(to: pt(x + 1.4 * k * sin(t * 1.2 + x * 0.02), top - H)) } }; g.stroke(gr, with: c(0x5E8A34), lineWidth: 0.9 * k); g.stroke(g2, with: c(0x93B84E), lineWidth: 0.9 * k)
    }
    func pennon(_ x: Double, _ y: Double, _ col: UInt32) { var p = Path(); let W = 13.0, H = 6.4; func q(_ u: Double, _ v: Double) -> P { pt(x + u * W * k, y + v * H * k + 1.2 * k * u * sin(t * 4.4 - u * 6 + x)) }; p.move(to: q(0, 0)); for j in 1...8 { p.addLine(to: q(Double(j) / 8, 0.0)) }; p.addLine(to: q(0.72, 0.5)); for j in (0...8).reversed() { p.addLine(to: q(Double(j) / 8, 1)) }; p.closeSubpath(); g.fill(p, with: c(col)); g.stroke(p, with: c(0xF2C94C, 0.8), lineWidth: 0.6) }

    // MARK: Thảo nguyên

    func thaonguyen() {
        let y = top, sx = w * (small ? 0.72 : 0.44); g.scoped { l in l.clip(to: box(0, 0, w, top)); glow(sx, y - 6 * k, 58 * k, 0xFFD070, 0.85, l) }; g.scoped { l in l.clip(to: box(0, 0, w, top)); l.fill(oval(sx, y - 15 * k, 31 * k, 31 * k), with: .linearGradient(Gradient(colors: [Color(hex: 0xFFF6C4), Color(hex: 0xFFC04A), Color(hex: 0xFF8A3A)]), startPoint: pt(0, y - 46 * k), endPoint: pt(0, y))) }
        range("tn1", 0.7, 30, [0xD8906A, 0xF6C88A]); range("tn2", 1.5, 15, [0xB8743E, 0xE0A85A]); haze(5, 3, 14, 0xFFE4B0, 0.5); rim(0xFFE0A0, 0.35)
        // Đàn chim
        for i in 0..<(small ? 4 : 11) { let q = Double(i), x = (t * 16 * k + w * 0.3).truncatingRemainder(dividingBy: w + 200 * k) - 100 * k - (q * 11 - 26 * hash(i, 2)) * k, yy = top - (46 + 9 * hash(i, 3) + 2 * sin(t + q)) * k, f = sin(t * 7 + q * 1.3) * 3.2; g.stroke(Path { $0.move(to: pt(x - 5 * k, yy - f * k)); $0.addQuadCurve(to: pt(x, yy), control: pt(x - 2.4 * k, yy - (f * 0.8 + 1.4) * k)); $0.addQuadCurve(to: pt(x + 5 * k, yy - f * k), control: pt(x + 2.4 * k, yy - (f * 0.8 + 1.4) * k)) }, with: c(0x5A2E1E, 0.85), style: StrokeStyle(lineWidth: 1.2 * k, lineCap: .round)) }
        for (x, z, s) in small ? [(0.2, 1.0, 1)] : [(0.085, 1.05, 1), (0.27, 0.72, 2), (0.375, 0.58, 3), (0.62, 0.9, 2), (0.79, 0.66, 3), (0.94, 1.0, 1)] { put("acacia\(s)", Art.acaciaFrame, x * w, y, z, rot: 0.006 * sin(t * 0.7 + x * 9)) { Art.acacia($0, s) } }
        if small { beast("elephant", w * 0.62, y, 0.98, walk: t * 2) ; return grass() }
        put("baobab", Art.baobabFrame, w * 0.715, y, 1.04, Art.baobab); for (x, z) in [(0.21, 0.9), (0.545, 0.7), (0.86, 0.95)] { put("mound", Art.moundFrame, x * w, y, z, Art.mound) }
        beast("monkey", w * 0.715 + 3 * k, y - 32 * k, 0.34, right: true, walk: t * 1.6)
        // Hươu cao cổ gặm lá keo
        for (x, z, r) in [(0.115, 1.24, false), (0.6, 1.16, true), (0.915, 1.26, true)] { put("cast-giraffe", Art.castFrame, x * w, y, z, flip: r, rot: 0.018 * sin(t * 1.1 + x * 12)) { Art.cast($0, "giraffe") } }
        // Đàn voi, ngựa vằn, tê giác đi qua
        for (n, q) in [(0.0, 1.04, 2.2), (44, 0.92, 2.5), (80, 0.52, 3.8)].enumerated() { let s = stroll(260, 0.42), d = s.flip ? 1.0 : -1; beast("elephant", s.x + d * q.0 * k, y, q.1, right: !s.flip, walk: t * q.2 + Double(n), alpha: s.a) }
        for n in 0..<4 { let s = stroll(74, 1.3, 90), d = s.flip ? 1.0 : -1; beast("zebra", s.x + d * Double(n) * 29 * k, y, 0.72 + 0.08 * hash(n, 4), right: !s.flip, walk: t * 5.4 + Double(n) * 1.4, alpha: s.a) }
        let rh = pace(0.18, 0.36, 90, 0.6); beast("rhinoceros", rh.x, y, 0.84, right: !rh.flip, walk: t * 2.6, alpha: rh.a); let lp = pace(0.72, 0.88, 40, 0.2); beast("leopard", lp.x, y, 0.62, right: !lp.flip, walk: t * 4.4, alpha: lp.a)
        // Vũng nước: hà mã, hồng hạc
        let px = w * 0.485; g.fill(oval(px, y, 74 * k, 3.6 * k), with: c(0x5E9AA8)); g.fill(oval(px, y - 0.6 * k, 66 * k, 2.4 * k), with: c(0xBFE0D8, 0.8)); g.scoped { l in l.clip(to: box(0, 0, w, y + 1 * k)); Art.put(l, "cast-hippopotamus", Art.castFrame, px + 20 * k, y + (9 + 1.4 * sin(t * 0.8)) * k, 0.74 * k) { Art.cast($0, "hippopotamus") } }; for (n, d) in [-46.0, -33, -17, 52].enumerated() { beast("flamingo", px + d * k, y + 0.5 * k, 0.56 + 0.08 * hash(n, 3), right: n % 2 == 0, walk: t * 0.8 + Double(n) * 2) }
        // Sư tử nấp trong cỏ
        let lu = max(0, min(1, 1.8 * sin(t * 0.13))); g.scoped { l in l.clip(to: box(0, 0, w, y + 1 * k)); Art.put(l, "cast-lion", Art.castFrame, w * 0.31, y + (19 - 17 * lu) * k, 0.56 * k, rot: 0.05 * sin(t * 1.3)) { Art.cast($0, "lion") } }
        grass()
    }
    func grass() {
        let L = shape.radius * 0.8, cs: [UInt32] = [0xB8842E, 0xE4B650, 0x8E6A24]; var p = [Path(), Path(), Path()], ear = Path()
        for i in 0..<Int((w - L * 2) / (3.2 * k)) { let x = L + (Double(i) + hash(i, 1)) * 3.2 * k, cl = 0.5 + 0.5 * sin(x * 0.013 / k + 2 * sin(x * 0.0041 / k)), H = (2.5 + 9 * cl * hash(i, 2)) * k, sw = H * 0.24 * sin(t * 1.3 + x * 0.012 / k), n = i % 3; p[n].move(to: pt(x, top + 1.5)); p[n].addQuadCurve(to: pt(x + sw, top - H), control: pt(x, top - H * 0.5)); if H > 7 * k { ear.addPath(oval(x + sw, top - H, 0.8 * k, 1.7 * k)) } }
        for n in 0..<3 { g.stroke(p[n], with: c(cs[n]), style: StrokeStyle(lineWidth: 0.95 * k, lineCap: .round)) }; g.fill(ear, with: c(0xF6D88A))
    }

    // MARK: Khủng long

    func khunglong() {
        let y = top, vx = w * (small ? 0.66 : 0.52), vz = small ? 0.72 : 0.88; range("kl1", 0.8, 34, [0x8A7A8E, 0xD8A488]); rim(0xBFE08A, 0.3)
        g.scoped { l in l.translateBy(x: vx, y: y - 44 * vz * k); l.scaleBy(x: 1.9, y: 1); glow(0, 0, 20 * k, 0xFF6A2A, 0.6 + 0.12 * sin(t * 1.7), l) }; plume(vx, y - 45 * vz * k, vz)
        put("volcano", Art.volcanoFrame, vx, y, vz, Art.volcano); for j in 0..<14 { let v = frac(t * 0.55 + hash(j)), a = (hash(j, 1) - 0.5) * 46; g.fill(oval(vx + a * v * k, y - (48 * vz + 34 * v - 46 * v * v) * k, (0.5 + 0.6 * hash(j, 2)) * k, (0.5 + 0.6 * hash(j, 2)) * k), with: c(j % 2 == 0 ? 0xFFD060 : 0xFF6A2A, 1 - v)) }
        haze(6, 4, 20, 0xFFE0C0, 0.4); strip(small ? 1 : 5) { i, x, z in guard small || abs(x - vx) > 90 * k else { return }; put("jung\(i % 2)", Art.grove, hold(x, 100 * z), y, z * 0.8, flip: i % 2 == 1, alpha: 0.92) { Art.trees($0, 21 + i % 2, [0x3A7060, 0x56907A, 0x86B890], 26) } }
        for (x, H, s) in small ? [(0.14, 24.0, 1)] : [(0.04, 27, 1), (0.062, 18, 2), (0.185, 24, 3), (0.335, 20, 1), (0.41, 27, 2), (0.645, 25, 3), (0.665, 17, 1), (0.81, 27, 2), (0.935, 25, 1), (0.957, 18, 3)] as [(Double, Double, Int)] { put("cycad\(s)-\(Int(H))", Art.cycadFrame, x * w, y, 1, rot: 0.012 * sin(t * 0.9 + x * 14)) { Art.cycad($0, H, s) } }
        if small { beast("t_rex", w * 0.42, y, 1.1, right: true, walk: t * 3, hue: -2.1); return ferns() }
        for (n, q) in [(0.115, 1.42, false, 1.0), (0.155, 0.8, false, 1.9), (0.875, 1.36, true, 2.3)].enumerated() { put("sauro\(n)", Art.castFrame, q.0 * w, y, q.1, flip: q.2, rot: 0.02 * sin(t * 0.8 + q.0 * 20)) { Art.cast($0, "sauropod", hue: q.3) } }
        for x in [0.27, 0.74] { put("nest", Art.nestFrame, x * w, y, 1, rot: frac(t * 0.17 + x) < 0.08 ? 0.05 * sin(t * 40) : 0, Art.nest) }
        for (n, q) in [(0.0, 1.0), (46, 0.58)].enumerated() { let s = pace(0.56, 0.84, 110, 0.3), d = s.flip ? 1.0 : -1, p = t * (2.6 + Double(n)); put("tri", Art.triFrame, s.x + d * q.0 * k, y - 0.9 * k * abs(sin(p)), q.1, flip: !s.flip, alpha: s.a, rot: 0.03 * sin(p), Art.triceratops) }
        let r = stroll(48, 0.2, 60), d = r.flip ? -1.0 : 1; for n in 0..<3 { beast("t_rex", r.x + d * (52 + Double(n) * 19) * k, y, 0.42, right: !r.flip, walk: t * 9 + Double(n) * 2, alpha: r.a * edge(r.x + d * 90 * k), hue: -1.7) }; beast("t_rex", r.x, y, 1.16, right: !r.flip, walk: t * 4.6, alpha: r.a, hue: -2.1)
        for n in 0..<3 { let s = stroll(30 + 8 * Double(n), 0.7 * Double(n)), f = Int(frac(t * 1.1 + Double(n) * 0.3) * 12); put("ptero\(f)", Art.pteroFrame, s.x, top - (42 + 9 * sin(t * 0.5 + Double(n) * 2)) * k, [0.9, 0.62, 0.74][n], flip: !s.flip, alpha: s.a) { Art.ptero($0, Double(f) / 12 * 2 * .pi) } }
        ferns()
    }
    func ferns() { let L = shape.radius, n = Int((w - L * 2) / (34 * k)); for i in 0..<n { let x = L + (Double(i) + 0.2 + 0.6 * hash(i, 3)) * (w - L * 2) / Double(n); if hash(i, 4) < 0.72 { put("fern\(i % 3)", Art.fernFrame, x, top + 0.8 * k, 0.55 + 0.4 * hash(i, 5), rot: 0.03 * sin(t * 1.1 + Double(i))) { Art.fern($0, i % 3) } } } }

    // MARK: Không gian

    func khonggian() {
        let y = top + 0.5 * k; for i in 0..<Int(w / (16 * k)) { let x = hash(i, 1) * w, yy = hash(i, 2) * (top - 6 * k), e = edge(x, 120) * (0.45 + 0.55 * abs(sin(t * (0.6 + hash(i, 3)) + Double(i)))), z = (0.5 + 1 * hash(i, 4)) * k; g.fill(oval(x, yy, z, z), with: c([0xFFFFFF, 0xBFD8FF, 0xFFE6B8][i % 3], e)); if i % 7 == 0 { glow(x, yy, 5 * k, 0xBFD8FF, 0.5 * e) } }
        let worlds: [(Double, Double, Double, Int)] = small ? [(0.76, 34, 0.8, 0)] : [(0.185, 33, 1, 0), (0.56, 36, 0.62, 1), (0.88, 38, 0.48, 2)]
        for (n, q) in worlds.enumerated() { let x = q.0 * w, yy = top - (q.1 + 1.5 * sin(t * 0.4 + Double(n))) * k; glow(x, yy, 36 * q.2 * k, [0x5AC0F0, 0xFFA060, 0xB49AF0][q.3], 0.5); put("world\(q.3)", Art.worldFrame, x, yy, q.2) { Art.world($0, q.3) } }
        if !small { put("cast-ringed_planet", Art.castFrame, w * 0.735, top - 14 * k + 1.5 * k * sin(t * 0.35), 1.08, rot: 0.05 * sin(t * 0.25)) { Art.cast($0, "ringed_planet") } }
        // Nền trăng, hố va chạm
        let L = shape.radius * 0.7, W = w / k - L * 2 / k; Art.put(g, "moon\(Int(W))", CGRect(x: 0, y: -12, width: W, height: 16), L, top, k) { i in var p = Path(); p.move(to: pt(0, 3)); var x = 0.0; while x <= W { let e = min(1, min(x, W - x) / 60); p.addLine(to: pt(x, 1.5 - e * (3.6 + 2.2 * sin(x * 0.021) + 1.2 * sin(x * 0.057 + 1)))); x += 3 }; p.addLine(to: pt(W, 3)); p.closeSubpath(); i.v(p, [0xF2F0F8, 0xA8A4BE]); i.clip(p) { for j in 0..<Int(W / 15) { let x = hash(j, 1) * W, r = 1.4 + 4.4 * hash(j, 2), y = 0.6 + 2 * hash(j, 3); i.f(oval(x, y, r, r * 0.34), 0x7E7A9A); i.f(oval(x + r * 0.12, y + r * 0.1, r * 0.8, r * 0.22), 0xC4C0D6) } } }
        rim(0xB8B4E8, 0.4); let gy = y - 1.5 * k
        // Tên lửa bay lên
        let u = frac(t / 26), rx = w * (small ? 0.3 : 0.4); if u < 0.4 { let v = u / 0.4, up = v < 0.18 ? 0 : pow((v - 0.18) / 0.82, 2) * 120, fire = v > 0.1; if fire { for j in 0..<16 { let q = frac(t * 1.6 + hash(j)), d = (hash(j, 1) - 0.5) * 2; if up < 30 { g.fill(oval(rx + d * (6 + 34 * q) * k, gy - 1 * k - 3 * q * k, (3 + 6 * q) * k, (2 + 3 * q) * k), with: c(0xFFFFFF, 0.5 * (1 - q))) } }; glow(rx, gy - (up + 2) * k, 22 * k, 0xFFB04A, 0.8) }; g.scoped { l in l.clip(to: box(0, 0, w, top + 1)); l.translateBy(x: rx + (fire ? 0.4 * k * sin(t * 50) : 0), y: gy - (up + 21) * k); l.rotate(by: .radians(-.pi / 4)); Art.put(l, "cast-rocket", Art.castFrame, 0, 20 * k * 0.98, 0.98 * k) { Art.cast($0, "rocket") } } }
        put("lander", Art.landerFrame, w * (small ? 0.62 : 0.305), gy, 0.96, Art.lander); if small { return }
        put("dome", Art.domeFrame, w * 0.1, gy, 1.04, Art.dome); put("dome", Art.domeFrame, w * 0.81, gy, 0.98, flip: true, Art.dome); put("astroF", Art.astroFrame, w * 0.338, gy, 0.76) { Art.astronaut($0, flag: true) }
        for (n, q) in [(0.42, 0.66, 100.0, 0.3), (0.14, 0.28, 80, 1.1), (0.68, 0.95, 120, 0.7)].enumerated() { let s = pace(q.0, q.1, q.2, q.3), v = frac(t * 0.42 + Double(n) * 0.4), f = Int(v * 12); put("astro\(f)", Art.astroFrame, s.x, gy - 9 * 4 * v * (1 - v) * k, 0.76, flip: s.flip, alpha: s.a) { Art.astronaut($0, 1.3 * sin(Double(f) / 12 * 2 * .pi)) } }
        let rv = pace(0.44, 0.7, 70, 0.1); put("rover", Art.roverFrame, rv.x, gy + 0.3 * k * sin(t * 8), 0.95, flip: rv.flip, alpha: rv.a, Art.rover)
        // Đĩa bay rọi đèn, vệ tinh, sao băng
        let s = stroll(40, 0.55, 60); put("cast-flying_saucer", Art.castFrame, s.x, top - (20 + 4 * sin(t * 0.9)) * k, 0.86, flip: s.flip, alpha: s.a, rot: 0.1 * sin(t * 1.3)) { Art.cast($0, "flying_saucer") }; let st = stroll(120, 1.4); put("cast-satellite", Art.castFrame, st.x, top - 32 * k, 0.6, alpha: st.a, rot: t * 0.06) { Art.cast($0, "satellite") }
        let m = frac(t / 7), mi = Int(t / 7); if m < 0.12 { let v = m / 0.12, x = (0.15 + 0.7 * hash(mi, 1)) * w + v * 150 * k, yy = 4 * k + v * 34 * k; g.stroke(Path { $0.move(to: pt(x, yy)); $0.addLine(to: pt(x - 52 * k, yy - 12 * k)) }, with: .linearGradient(Gradient(colors: [Color(hex: 0xFFFFFF, sin(v * .pi)), .clear]), startPoint: pt(x, yy), endPoint: pt(x - 52 * k, yy - 12 * k)), style: StrokeStyle(lineWidth: 1.6 * k, lineCap: .round)) }
    }
}

extension Backdrop {
    /// Nền trong dock của mười theme thêm sau.
    func more(_ g: GraphicsContext, _ s: CGSize, _ r: inout RNG) {
        let all = box(0, 0, s.width, s.height), H = s.height, W = s.width
        func dots(_ n: Int, _ cs: [UInt32], _ z0: Double, _ z1: Double, _ a: Double, flat: Double = 1, y0: Double = 0) { for i in 0..<n { let z = (z0 + (z1 - z0) * r.next()) * k; g.fill(oval(r.next() * W, H * y0 + r.next() * H * (1 - y0), z, z * flat), with: .color(Color(hex: cs[i % cs.count], a))) } }
        func wavy(_ y: Double, _ amp: Double, _ f: Double, _ cs: [UInt32], _ line: UInt32? = nil) { var p = Path(), e = Path(); var x = 0.0; while x <= W { let q = pt(x, y + amp * k * sin(x * f / k) + amp * 0.5 * k * sin(x * f * 2.7 / k + y)); if x == 0 { e.move(to: q) } else { e.addLine(to: q) }; x += 6 }; p = e; p.addLine(to: pt(W, H)); p.addLine(to: pt(0, H)); p.closeSubpath(); g.fill(p, with: .linearGradient(Gradient(colors: cs.map { Color(hex: $0) }), startPoint: pt(0, y), endPoint: pt(0, H))); if let line { g.stroke(e, with: .color(Color(hex: line, 0.7)), lineWidth: 1.1 * k) } }
        switch id {
        case .hanoi: g.fill(all, with: v([0x86B08A, 0x4A8268, 0x24523F], s))
        case .saigon: g.fill(all, with: v([0xE08A78, 0x8E4F7A, 0x3E2B5C], s))
        case .hue: g.fill(all, with: v([0xC88AB0, 0x7450A0, 0x33265E], s))
        case .dienbien: // cánh đồng Mường Thanh
            g.fill(all, with: v([0xB9CC5A, 0x5E9440], s)); var x = -80.0, i = 0; while x < W { let b = (80 + r.next() * 100) * k, cc: [UInt32] = [0xE4C94A, 0x9CC24E, 0xCBD45A, 0x78AC48, 0xF0D868], q = poly([(x, 0), (x + b, 0), (x + b + 30 * k, H), (x + 30 * k, H)]); g.fill(q, with: .color(Color(hex: cc[i % 5], 0.85))); g.scoped { l in l.clip(to: q); var y = x - 6 * k; while y < x + b { l.stroke(Path { $0.move(to: pt(y, 0)); $0.addLine(to: pt(y + 30 * k, H)) }, with: .color(Color(hex: 0x5A7A28, 0.32)), style: StrokeStyle(lineWidth: 1.5 * k, dash: [3 * k, 2.4 * k])); y += 6 * k } }; g.stroke(Path { $0.move(to: pt(x + b, 0)); $0.addLine(to: pt(x + b + 30 * k, H)) }, with: .color(Color(hex: 0x7A6A3A)), lineWidth: 2 * k); x += b; i += 1 }
            g.fill(all, with: .linearGradient(Gradient(colors: [.clear, Color(hex: 0x2A4A1C, 0.62)]), startPoint: pt(0, H * 0.25), endPoint: pt(0, H)))
        case .dalat: // đồi hoa từng luống
            g.fill(all, with: v([0x6FA88A, 0x3F7A66], s)); wavy(H * 0.3, 3, 0.011, [0x5E9A7C, 0x2F6A58], 0xC4E8CC); wavy(H * 0.55, 3, 0.017, [0x3E7E68, 0x1F4E46], 0x9AD0B4)
            for (n, y) in [0.42, 0.68, 0.86].enumerated() { let cs: [[UInt32]] = [[0xB49AF0, 0xDCD0FF], [0xF08AB8, 0xFFD0E4], [0x7EA4F0, 0xD0E4FF]]; var x = 0.0; while x < W { let z = (1 + 1.3 * r.next()) * k * (0.8 + 0.25 * Double(n)), yy = H * y + 3 * k * sin(x * 0.014 / k + Double(n)) + (r.next() - 0.5) * 5 * k; g.fill(oval(x, yy, z, z * 0.85), with: .color(Color(hex: cs[n][r.next() < 0.6 ? 0 : 1], 0.8))); x += 3.4 * k } }
            g.fill(all, with: .linearGradient(Gradient(colors: [.clear, Color(hex: 0x143C38, 0.55)]), startPoint: pt(0, H * 0.3), endPoint: pt(0, H)))
        case .cyberpunk:
            g.fill(all, with: v([0x1E1838, 0x110D22, 0x08060F], s)); let cs: [UInt32] = [0x00F0FF, 0xFF2A6D, 0xB967FF, 0xFCEE0A]
            for i in 0..<130 { var x = r.next() * W, y = r.next() * H * 0.82; let col = Color(hex: cs[i % 4], 0.13 + 0.2 * r.next()); var p = Path(); p.move(to: pt(x, y)); for _ in 0..<3 { x += (14 + 50 * r.next()) * k; p.addLine(to: pt(x, y)); let d = (r.next() - 0.5) * 18 * k; x += abs(d); y += d; p.addLine(to: pt(x, y)) }; g.stroke(p, with: .color(col), lineWidth: 1 * k); g.stroke(oval(x, y, 1.8 * k, 1.8 * k), with: .color(col), lineWidth: 1 * k) }
            let b = 5.5 * k; g.fill(box(0, H - b, W, b), with: .color(Color(hex: 0xFCEE0A))); var x = 0.0; while x < W { g.fill(poly([(x, H), (x + b, H - b), (x + b * 2.2, H - b), (x + b * 1.2, H)]), with: .color(Color(hex: 0x0A0812))); x += b * 2.4 }; g.fill(box(0, H - b - 1, W, 1), with: .color(.black.opacity(0.6)))
        case .deche: // khung đá chạm vàng quanh tấm da
            g.fill(all, with: v([0x8A7450, 0x5E4A30], s)); var x = 0.0, i = 0; while x < W { let b = (26 + 22 * r.next()) * k; for (y, hh) in [(0.0, 9.0), (H / k - 9, 9)] { let q = Path(roundedRect: CGRect(x: x + 0.6, y: (y + 0.5) * k, width: b - 1.2, height: (hh - 1) * k), cornerRadius: 1.4 * k); g.fill(q, with: .linearGradient(Gradient(colors: [Color(hex: i % 3 == 0 ? 0xC8BCA4 : 0xB8AA90), Color(hex: 0x857660)]), startPoint: pt(0, y * k), endPoint: pt(0, (y + hh) * k))) }; x += b; i += 1 }
            let m = CGRect(x: 0, y: 9 * k, width: W, height: H - 18 * k); g.fill(Path(m), with: .linearGradient(Gradient(colors: [Color(hex: 0x6E4A2C), Color(hex: 0x4A301C)]), startPoint: pt(0, m.minY), endPoint: pt(0, m.maxY))); for _ in 0..<240 { let y = m.minY + r.next() * m.height, x = r.next() * W; g.fill(box(x, y, (30 + 160 * r.next()) * k, 0.8), with: .color(Color(hex: r.next() < 0.5 ? 0x2A180C : 0xB0804E, 0.22))) }
            for y in [m.minY, m.maxY - 1.6 * k] { g.fill(box(0, y, W, 1.6 * k), with: .color(Color(hex: 0xE4B95C))); g.fill(box(0, y + 1.6 * k, W, 0.7), with: .color(.black.opacity(0.4))) }
        case .thaonguyen: // lớp cỏ và đất đỏ
            g.fill(all, with: v([0xE0A24A, 0xB46A32, 0x6E3A24], s)); wavy(H * 0.34, 2.4, 0.013, [0xC4803A, 0x8A4A2A], 0xF6D088); wavy(H * 0.66, 2, 0.019, [0x9A5630, 0x5A2E20], 0xD89A58); dots(1200, [0xF6D088, 0x5A2E20, 0xD88A4A], 0.4, 1.3, 0.35)
        case .khunglong: // tầng đất có hoá thạch
            g.fill(all, with: v([0x6E9A4A, 0x5A7A3A], s)); wavy(H * 0.15, 1.6, 0.03, [0x9A6E48, 0x7E5638], 0xC8E08A); wavy(H * 0.42, 2.4, 0.012, [0x84583C, 0x5E3E2E], 0xC49A6A); wavy(H * 0.72, 2, 0.016, [0x5E4236, 0x3A2A28], 0x9A7458); dots(900, [0xD0A87A, 0x3A2820, 0xA87E54], 0.4, 1.7, 0.4, flat: 0.7, y0: 0.2)
            var x = 40 * k, n = 0; let bone = Color(hex: 0xF2E4C4, 0.62), ink = Color(hex: 0x4A3226, 0.55); while x < W { let y = H * (0.45 + 0.34 * r.next()); g.scoped { l in l.translateBy(x: x, y: y); l.rotate(by: .radians((r.next() - 0.5) * 1.2)); l.scaleBy(x: k * 1.15, y: k * 1.15)
                switch n % 4 {
                case 0: var p = Path(); for j in 0...60 { let a = Double(j) * 0.28, q = pt(cos(a) * 8 * exp(-0.085 * a * 1.6), sin(a) * 8 * exp(-0.085 * a * 1.6)); if j == 0 { p.move(to: q) } else { p.addLine(to: q) } }; l.stroke(p, with: .color(bone), lineWidth: 2.6); l.stroke(p, with: .color(ink), lineWidth: 0.5); for j in 0..<22 { let a = Double(j) * 0.28, e = 8 * exp(-0.136 * a); l.stroke(Path { $0.move(to: pt(cos(a) * e * 0.86, sin(a) * e * 0.86)); $0.addLine(to: pt(cos(a) * e * 1.14, sin(a) * e * 1.14)) }, with: .color(ink), lineWidth: 0.5) }
                case 1: l.fill(box(-9, -1.3, 18, 2.6), with: .color(bone)); for (X, Y) in [(-9.0, -1.9), (-9, 1.9), (9, -1.9), (9, 1.9)] { l.fill(oval(X, Y, 2.5, 2.3), with: .color(bone)) }
                case 2: for j in 0..<9 { let X = -14 + Double(j) * 3.5, z = 3 + 4 * sin(Double(j) / 8 * .pi); l.fill(oval(X, 0, 1.4, 1.2), with: .color(bone)); l.stroke(Path { $0.move(to: pt(X, 0.6)); $0.addQuadCurve(to: pt(X - 1.6, z + 1), control: pt(X + 1.4, z * 0.6)) }, with: .color(bone), lineWidth: 0.9) }
                default: l.fill(SVG.path("M-10 2 C-10 -5 -3 -7 3 -5 L12 -1.4 L12 1 L3 1.4 L10 3.4 L9.4 5 L-2 5 C-6 5.4 -10 5 -10 2 Z"), with: .color(bone)); l.fill(oval(-3.4, -1.8, 1.9, 1.8), with: .color(ink)); l.fill(oval(3, -2, 1.4, 0.8), with: .color(ink)); for j in 0..<5 { l.fill(poly([(3.4 + Double(j) * 1.7, 1), (4.6 + Double(j) * 1.7, 1), (4 + Double(j) * 1.7, 2.7)]), with: .color(bone)) } } }; x += (95 + 80 * r.next()) * k; n += 1 }
        case .khonggian:
            g.fill(all, with: v([0x2A2560, 0x171540, 0x0B0A24], s)); g.drawLayer { g in g.addFilter(.blur(radius: 13 * k)); for i in 0..<60 { let z = (26 + 60 * r.next()) * k; g.fill(oval(r.next() * W, r.next() * H, z * 1.8, z * 0.42), with: .color(Color(hex: [0x7A4AD8, 0x2A6ED0, 0xD0488E, 0x3AA0C0][i % 4], 0.3))) } }; dots(1100, [0xFFFFFF, 0xBFD8FF, 0xFFE6B8], 0.3, 1.05, 0.75)
        default: history(g, s, &r)
        }
    }
}
