import SwiftUI

// Cảnh của nhóm Lịch sử Việt Nam, xếp theo dòng thời gian.

extension Pen {
    // MARK: Dùng chung

    /// Quầng sáng dẹt bớt khi chạm mép trên cửa sổ, để không bị xén.
    func halo(_ x: Double, _ y: Double, _ r: Double, _ col: UInt32, _ a: Double, _ gg: GraphicsContext? = nil) {
        let ry = min(r, max(4 * k, y - 0.5)); if ry >= r { glow(x, y, r, col, a, gg); return }
        (gg ?? g).scoped { l in l.translateBy(x: x, y: y); l.scaleBy(x: 1, y: ry / r); l.fill(oval(0, 0, r, r), with: .radialGradient(Gradient(colors: [Color(hex: col, a), Color(hex: col, 0)]), center: .zero, startRadius: 0, endRadius: r)) }
    }
    /// Cùng cảnh nhưng thu vào khoảng (a...b) của dock, để núi tự thấp dần ở hai mép khoảng đó.
    func part(_ a: Double, _ b: Double, _ f: (Pen) -> Void) { g.scoped { l in l.translateBy(x: a * w, y: 0); f(Pen(g: l, w: (b - a) * w, h: h, k: k, t: t, cursor: cursor - a * w, pull: pull, playing: playing, cars: cars, groups: groups, shape: shape)) } }

    /// Thân rồng uốn theo các điểm cho trước, đầu ở điểm đầu tiên. `z` là cỡ tính bằng điểm ảnh.
    func dragon(_ key: String, _ q: [P], _ z: Double, _ cs: [UInt32], _ fin: [UInt32], _ line: UInt32, right: Bool, alpha: Double = 1) {
        let n = q.count; guard n > 4 else { return }
        g.scoped { l in l.opacity = alpha
            func wide(_ j: Int) -> Double { let u = Double(j) / Double(n - 1); return z * 4.9 * (u < 0.12 ? 0.8 + 1.7 * u : 1) * (1 - 0.9 * pow(u, 2.4)) }
            func up(_ j: Int) -> P { let d = q[max(0, j - 1)] - q[min(n - 1, j + 1)], m = max(0.001, len(d)); let v = pt(-d.y / m, d.x / m); return v.y > 0 ? v * -1 : v }
            // Chân bốn móng
            for (a, s) in [(0.2, 1.0), (0.26, -1), (0.6, 1), (0.66, -1)] { let j = Int(a * Double(n)), p = q[j], sw = 2.2 * sin(t * 2.2 + a * 20), h = right ? 1.0 : -1; let e = p + pt((-2 + sw * s) * z * h, 7.4 * z), f = e + pt(3.4 * z * h, 3.4 * z); l.fill(ribbon([(p, 2.3 * z), (e, 1.6 * z), (f, 0.9 * z)]), with: c(cs[1])); var cl = Path(); for r in [-0.7, 0, 0.7, 1.4] { cl.move(to: f); cl.addLine(to: f + pt((2.8 - 0.6 * abs(r)) * z * h, (0.6 + r * 1.5) * z)) }; l.stroke(cl, with: c(0xFFF6D8), lineWidth: 0.7 * z) }
            // Vây lưng
            var fp = Path(); for j in 1..<n - 2 { let v = up(j), a = q[j] + v * wide(j) * 0.7, b = q[j + 1] + up(j + 1) * wide(j + 1) * 0.7, m = lerp(a, b, 0.8) + v * (wide(j) * 0.5 + 1.8 * z); fp.move(to: a); fp.addLine(to: m); fp.addLine(to: b); fp.closeSubpath() }; l.fill(fp, with: c(fin[0])); l.stroke(fp, with: c(line, 0.5), lineWidth: 0.35 * z)
            let e = q[n - 1], d = e - q[n - 3], m = max(0.001, len(d)), f = d * (1 / m), s = pt(-f.y, f.x); for (a, L) in [(-0.7, 10.0), (0, 14), (0.7, 10)] { let tip = e + f * (L * z) + s * (a * 8 * z); l.fill(Path { $0.move(to: e + s * (1.4 * z)); $0.addQuadCurve(to: tip, control: e + f * (L * 0.5 * z) + s * ((a * 9 + 2) * z)); $0.addQuadCurve(to: e - s * (1.4 * z), control: e + f * (L * 0.4 * z) + s * ((a * 5 - 2) * z)) }, with: c(fin[a == 0 ? 0 : 1])) }
            let body = ribbon(q.indices.map { (q[$0], wide($0)) }), b = body.boundingRect; l.fill(body, with: .linearGradient(Gradient(colors: cs.map { Color(hex: $0) }), startPoint: pt(0, b.minY), endPoint: pt(0, b.maxY)))
            // Bụng sáng, vảy
            var be = Path(), s1 = Path(), s2 = Path(); for j in 0..<n { let v = up(j), w = wide(j); let p1 = q[j] - v * w * 0.62, p2 = q[j] + v * w * 0.1, p3 = q[j] + v * w * 0.52; if j == 0 { be.move(to: p1); s1.move(to: p2); s2.move(to: p3) } else { be.addLine(to: p1); s1.addLine(to: p2); s2.addLine(to: p3) } }
            l.stroke(be, with: c(0xFFF4D0, 0.75), style: StrokeStyle(lineWidth: 2 * z, dash: [1.7 * z, 0.6 * z])); l.stroke(s1, with: c(line, 0.32), style: StrokeStyle(lineWidth: 2.2 * z, dash: [0.8 * z, 1.8 * z])); l.stroke(s2, with: c(0xFFFFFF, 0.34), style: StrokeStyle(lineWidth: 1.5 * z, dash: [1 * z, 1.6 * z], dashPhase: 1.3 * z)); l.stroke(body, with: c(line, 0.75), lineWidth: 0.55 * z)
            let r = q[0] - q[2], a = atan2(r.y, right ? r.x : -r.x) * (right ? 1 : -1); Art.put(l, "ly\(key)", Art.lyHead, q[0].x, q[0].y, z, flip: !right, rot: a * 0.7) { Art.dragonLy($0, cs, fin, line) } }
    }
    /// Các điểm dọc thân rồng đang bơi hoặc bay: đầu ở (x, y).
    func coil(_ x: Double, _ y: Double, _ L: Double, _ amp: Double, _ waves: Double, _ right: Bool, _ sp: Double = 1.6, n: Int = 34) -> [P] {
        (0..<n).map { j in let u = Double(j) / Double(n - 1), a = amp * (0.35 + 0.65 * min(1, u * 3)) * (1 - 0.35 * u); return pt(x - (right ? 1 : -1) * u * L * k, y + a * sin(t * sp - u * waves * 2 * .pi) * k) }
    }
    /// Đàn chim bay ngang trời.
    func flock(_ n: Int, _ y: Double, _ z: Double, _ col: UInt32, _ line: UInt32, _ sec: Double, _ off: Double = 0, alpha: Double = 1) {
        let W = w + (160 + 50 * z * Double(n)) * k, u = frac(t / sec + off); for j in 0..<n { let x = -80 * k + u * W - Double(j) * 50 * z * k, Y = y + ((j % 2 == 0 ? 0 : 11 * z) + 2 * sin(t * 0.8 + Double(j))) * k, f = Int(frac(t * 0.62 + Double(j) * 0.17) * 10), a = edge(x) * alpha; if a > 0 { put("lac\(col)-\(f)", Art.lacFrame, x, Y, z, alpha: a) { Art.lac($0, 0.15 + 0.85 * cos(Double(f) / 10 * 2 * .pi), col, line) } } }
    }
    /// Ngọn lửa cháy tại chỗ.
    func blaze(_ x: Double, _ y: Double, _ z: Double, smoke: Bool = true) {
        if smoke { stream(3.2, 2.6) { m, u, _ in let r = (4 + 9 * u) * z * k; puff(.ash, m, x + (6 * u + 3 * sin(t + Double(m))) * z * k, max(r * 0.9, y - (10 + 26 * u) * z * k), r * 1.1, r, hash(m, 2), 0.5 * min(1, u * 5) * (1 - u)) } }
        halo(x, y - 5 * z * k, 20 * z * k, 0xFF8A2A, 0.45 + 0.1 * sin(t * 17 + x))
        stream(15, 0.8) { m, u, _ in let r = (4.6 - 2.6 * u) * z * k, X = x + ((hash(m, 1) - 0.5) * 9 * (1 - 0.6 * u) + 1.2 * sin(t * 9 + Double(m))) * z * k, Y = y - (2 + 17 * u) * z * k, a = min(1, u * 8) * pow(1 - u, 0.7); g.scoped { l in l.blendMode = .plusLighter; puff(u < 0.45 ? .core : .flame, m, X, Y, r * 1.1, r * 1.5, 0, a, l) } }
    }
    /// Luồng lửa phụt ngang.
    func jet(_ x: Double, _ y: Double, _ d: Double, _ L: Double, _ z: Double, _ a: Double = 1) {
        halo(x + d * L * 0.45 * k, y, L * 0.6 * k, 0xFF7A1A, 0.32 * a)
        stream(30, 0.6) { m, u, _ in let s = (1 - exp(-2.4 * u)) / 0.909, r = (1.6 + 6.4 * pow(u, 0.8)) * z * k * (0.7 + 0.5 * hash(m, 3)), X = x + d * L * s * k * (0.8 + 0.3 * hash(m, 1)), Y = y + ((hash(m, 2) - 0.5) * 9 * s - 7 * u * u) * z * k, e = min(1, u * 10) * pow(1 - u, 0.6) * a; g.scoped { l in if u < 0.6 { l.blendMode = .plusLighter }; puff(u < 0.3 ? .core : u < 0.7 ? .flame : .dying, m, X, Y, r * 1.5, r, 0, e, l) } }
    }
    /// Loạt tên bay từ (x0, y0), rơi cách `d` điểm. `u` từ 0 tới 1.
    func volley(_ x0: Double, _ y0: Double, _ d: Double, _ H: Double, _ u: Double, _ n: Int, _ col: UInt32, fire: Bool = false) {
        var sh = Path(), tip = Path(), v = [P]()
        for j in 0..<n { let s = u * 1.25 - 0.25 * hash(j, 3); guard s > 0, s < 1 else { continue }; let D = d * (0.78 + 0.3 * hash(j, 4)), A = H * (0.8 + 0.4 * hash(j, 5)) * k, q = pt(x0 + D * s, y0 - 4 * A * s * (1 - s) + (top - y0) * s), e = pt(D, -4 * A * (1 - 2 * s) + top - y0), m = e * (1 / max(1, len(e))); sh.move(to: q); sh.addLine(to: q - m * (8 * k)); tip.move(to: q + m * (1.6 * k)); tip.addLine(to: q - m * (1.4 * k)); v.append(q) }
        g.stroke(sh, with: c(col), lineWidth: 0.9 * k); g.stroke(tip, with: c(fire ? 0xFFB04A : 0xFFE9B0), lineWidth: 1.5 * k); if fire { for q in v { halo(q.x, q.y, 6 * k, 0xFF8A2A, 0.8) } }
    }
    func tufts(_ a: UInt32, _ b: UInt32, _ H: Double = 3.4, _ x0: Double = 0, _ x1: Double = 1) {
        var p = [Path(), Path()]; let L = max(shape.radius * 0.8, x0 * w), R = min(w - shape.radius * 0.8, x1 * w); guard R > L else { return }
        for i in 0..<Int((R - L) / (4 * k)) { let x = L + (Double(i) + hash(i, 1)) * 4 * k, e = (1.6 + H * hash(i, 2)) * k; p[i % 2].move(to: pt(x, top + 1)); p[i % 2].addLine(to: pt(x + 1.4 * k * sin(t * 1.2 + x * 0.02), top - e)) }
        g.stroke(p[0], with: c(a), lineWidth: 0.9 * k); g.stroke(p[1], with: c(b), lineWidth: 0.9 * k)
    }
    func troops(_ key: String, _ n: Int, _ x: Double, _ gap: Double, _ z: Double, left: Bool, alpha: Double = 1, sp: Double = 1, _ f: @escaping (Ink, Int, Double) -> Void) {
        for j in 0..<n { let q = gait(Double(j) * 0.31, sp), X = x + Double(j) * gap * k * (left ? 1 : -1); put("\(key)\(j % 4)-\(q.0)", Art.troopFrame, X, top - 0.8 * k - 0.5 * k * abs(q.1), z, flip: left, alpha: alpha * edge(X)) { f($0, j % 4, 1.4 * q.1) } }
    }

    // MARK: Lạc Long Quân và Âu Cơ

    func laclong() {
        let y = top - 1 * k, cx = w * 0.5
        // Bên biển, bên núi
        part(0.42, 1) { p in p.range("ll1", 1.3, 58, [0x7FA8A8, 0xC6DCC4]); p.range("ll2", 1.9, 36, [0x4E8A72, 0xA0C890]) }; haze(6, 8, 34, 0xFFF0E0, 0.55)
        inside { l in ripples(l, 110, 0xD8FFFA, 0.22) }
        if !small { for (x, z, s) in [(0.09, 0.5, 2), (0.31, 0.42, 3)] { put("karstL\(s)", Art.karstFrame, x * w, top + 1 * k, z) { Art.karst($0, s, far: [0x7FB0B8, 0xB8D8D8], near: [0x7E9A98, 0x456A6A], leaf: [0x2F6B4A, 0x43885A, 0x7ABF7A], lit: false) } } }
        // Rồng cha bơi dưới biển
        let s = pace(small ? 0.2 : 0.2, small ? 0.22 : 0.4, 34, 0.2), right = !s.flip, hx = s.x, hy = top - (20 + 5 * sin(t * 0.7)) * k
        g.scoped { l in l.clip(to: box(0, 0, w, top + 2 * k)); var p = self; p.g = l; p.dragon("bien", p.coil(hx, hy, small ? 80 : 150, 15, 1.7, right), (small ? 0.56 : 0.86) * k, [0x9AF0DC, 0x2AA6A8, 0x0E5E7E], [0xFFD25A, 0xF08A3A], 0x0A3A4E, right: right) }
        // Sóng bạc đầu dọc nửa biển
        for r in 0..<2 { var p = Path(), cr = Path(); let L = shape.radius * 0.7, R = w * 0.455; p.move(to: pt(L, top + 1 * k)); var x = L; while x < R { let e = min(1, min(x - L, R - x) / (30 * k)), q = pt(x, top + (Double(r) * 1.4 - 1 - 3.4 * e * pow(0.5 + 0.5 * sin(x / k * 0.09 + t * (1.3 - 0.5 * Double(r)) + Double(r) * 2), 2.2)) * k); p.addLine(to: q); if x == L { cr.move(to: q) } else { cr.addLine(to: q) }; x += 3 }; p.addLine(to: pt(R, top + 1 * k)); p.closeSubpath(); g.fill(p, with: c([0x2E8E9E, 0x4AB4B8][r], 0.96)); g.stroke(cr, with: c(0xE8FFFA, 0.7), lineWidth: 0.8 * k) }
        if !small { for (x, H, n) in [(0.63, 34.0, 1), (0.655, 28, 2), (0.76, 36, 3), (0.93, 30, 1), (0.955, 36, 4)] { put("treeL\(n)", CGRect(x: -20, y: -36, width: 40, height: 38), x * w, y, H / 34) { Art.tree($0, 0, 32, n + 60, [0x2F6B3E, 0x4E9450, 0x9AC868]) } }; put("sanA", Art.sanFrame, w * 0.845, y, 0.8) { Art.san($0, 0) } }
        // Bọc trứng ở giữa, cha mẹ hai bên
        halo(cx, y - 18 * k, (34 + 4 * sin(t * 1.4)) * k, 0xFFF0B8, 0.75); for j in 0..<10 { let a = Double(j) / 10 * 2 * .pi + t * 0.12; line([(cx + cos(a) * 21 * k, y - 18 * k + sin(a) * 17 * k), (cx + cos(a) * 33 * k, y - 18 * k + sin(a) * 27 * k)], c(0xFFF6D0, 0.4), 1.2 * k) }
        put("eggs", Art.eggFrame, cx, y, small ? 0.86 : 1.02, rot: 0.012 * sin(t * 2.2), Art.eggs)
        put("lq", Art.longFrame, cx - 42 * k, y, 0.94, Art.longQuan); put("ac", Art.auFrame, cx + 42 * k, y - 0.6 * k * sin(t * 1.1), 1, flip: true, rot: 0.02 * sin(t * 1.1), Art.auCo); if small { return }
        // Năm mươi con theo cha xuống biển, năm mươi con theo mẹ lên núi
        for j in 0..<16 { let left = j % 2 == 0, u = frac(t / 46 + Double(j) / 16 + 0.03 * hash(j, 1)), x = left ? cx - (62 + u * (w * 0.5 / k - 62 - w * 0.36 / k)) * k : cx + (62 + u * (w * 0.45 / k - 62)) * k, q = gait(hash(j, 2), 1.3), a = min(1, u * 9) * min(1, (1 - u) * 9) * edge(x); put("kid\(j % 12)-\(q.0)", Art.kidFrame, x, y - 1.6 * k * abs(q.1), 0.78 + 0.12 * hash(j, 3), flip: left, alpha: a) { Art.kid($0, j % 12, 1.3 * q.1) } }
        flock(5, 17 * k, 0.42, 0xFFFFFF, 0x9AB8B8, 52)
    }

    // MARK: Trống đồng

    func trongdong() {
        let y = top - 1 * k, cx = w / 2, gold: UInt32 = 0xF6CE7A, dk: UInt32 = 0x5A4420; rim(0xF6D48A, 0.7, 1.3)
        // Mặt trống nhô lên như mặt trời, xoay chậm
        let R = small ? 42.0 : 50, z = R / 50; g.scoped { l in l.clip(to: box(0, 0, w, top + 1)); halo(cx, top, R * 2.1 * k, 0xFFC860, 0.6, l)
            for j in 0..<28 { let a = Double(j) / 28 * 2 * .pi + t * 0.02; guard sin(a) > 0.02 else { continue }; line([(cx + cos(a) * (R + 2.6) * k, top - sin(a) * (R + 2.6) * k), (cx + cos(a) * (R + 8 + 4 * sin(t * 1.2 + Double(j))) * k, top - sin(a) * (R + 8 + 4 * sin(t * 1.2 + Double(j))) * k)], c(0xFFE3A0, 0.34), 1.6 * k, l) }
            Art.put(l, "face", Art.faceFrame, cx, top, z * k, rot: t * 0.045, Art.drumFace) }
        // Vòng sáng lan theo nhịp trống
        let b = frac(t / 2.4); g.scoped { l in l.clip(to: box(0, 0, w, top)); for d in [0.0, 0.22] { let u = b - d; if u > 0 { l.stroke(oval(cx, top, (R + 60 * u) * k, (R + 12 * u) * k), with: c(0xFFE9B0, 0.5 * max(0, 1 - u * 1.4)), lineWidth: 1.6 * k) } } }
        if small { return }
        for (x, z, n) in [(0.045, 0.72, 0), (0.105, 0.92, 1), (0.895, 0.92, 0), (0.955, 0.72, 1)] { put("san\(n)", Art.sanFrame, x * w, y, z) { Art.san($0, n) } }
        for (n, x) in [0.17, 0.83].enumerated() { let q = frac(t / 1.2 + Double(n) * 0.5), hit = q < 0.18 ? sin(q / 0.18 * .pi) : 0; put("drum", Art.drumFrame, x * w, y, 0.92, Art.drum); halo(x * w, y - 20 * k, 13 * k, 0xFFE9A8, 0.6 * hit); for d in [-1.0, 1] { let X = x * w + d * 19 * k,  a = d > 0 ? hit : (q > 0.5 && q < 0.68 ? sin((q - 0.5) / 0.18 * .pi) : 0); put("danh", Art.troopFrame, X, y, 0.86, flip: d > 0) { Art.troop($0, 0xA85A34, 0xC98F68, .feather, .none, step: 0.6) }; line([(X - d * 2.4 * k, y - 11 * k), (x * w + d * 5 * k, y - (20 + 9 * (1 - a)) * k)], c(0xE8C078), 1.1 * k) } }
        // Đoàn người múa đội lông chim
        for n in 0..<12 { let left = n < 6, j = n % 6, x = left ? w * 0.225 + Double(j) * 25 * k : w * 0.775 - Double(j) * 25 * k, q = gait(Double(j) * 0.16, 0.7); guard abs(x - cx) > (R + 12) * k else { continue }; put("mua\(j % 3)-\(q.0)", Art.troopFrame, x, y - 1.8 * k * abs(q.1), 0.92, flip: !left, rot: 0.06 * q.1) { Art.troop($0, [0xC2703A, 0x9A4A2A, 0xD8923E][j % 3], 0xC98F68, .feather, [.axe, .none, .spear][j % 3], step: 1.5 * q.1) } }
        // Thuyền chiến lướt dọc mép
        for (n, o) in [0.12, 0.62].enumerated() { let u = frac(t / 64 + o), x = -50 * k + u * (w + 100 * k), st = Int(frac(t * 0.7 + o) * 10); put("pir\(st)", Art.pirogueFrame, x, top + (3.4 + 0.7 * sin(t * 1.3 + Double(n))) * k, 0.74, alpha: edge(x), rot: 0.02 * sin(t * 1.1 + Double(n))) { Art.pirogue($0, sin(Double(st) / 10 * 2 * .pi)) } }
        flock(5, 13 * k, 0.56, gold, dk, 44); flock(3, 24 * k, 0.46, gold, dk, 58, 0.5, alpha: 0.85)
    }

    // MARK: Thánh Gióng

    func giong() {
        let y = top - 1 * k; range("gi1", 0.8, 56, [0x9AB8A8, 0xE8DCA8]); range("gi2", 1.6, 30, [0x7AA06A, 0xD0D084]); haze(5, 6, 26, 0xFFF0C8, 0.5); rim(0xF6E08A, 0.45)
        if !small {
            for (n, q) in [(0.03, 0.96), (0.062, 0.84), (0.205, 0.9), (0.3, 0.76)].enumerated() { put("tre\(n % 3)", Art.treFrame, q.0 * w, y, q.1, rot: 0.02 * sin(t * 0.8 + Double(n))) { Art.tre($0, 54, n % 3, false) } }
            put("farm", Art.farmFrame, w * 0.128, y, 0.92, Art.farm)
            // Dân làng góp gạo thổi cơm
            for (n, x) in [0.158, 0.172, 0.186].enumerated() { put("pot", Art.potFrame, x * w, y, 0.86, Art.pot); smokeUp(x * w, y - 11 * k, 4, 14, 0xFFFFFF, 0.5, 0.25 + 0.03 * Double(n), 1, 4) }
            for (n, q) in [(0.147, false), (0.1965, true)].enumerated() { put("nau\(n)", Art.troopFrame, q.0 * w, y, 0.84, flip: q.1) { Art.troop($0, [0x7A4E2C, 0xB4583A][n], 0x3A2A22, .non, .none, step: 0.3) } }
            // Tre đằng ngà nhuốm lửa hoá vàng
            for (n, q) in [(0.9, 0.86), (0.935, 1.0), (0.968, 0.84)].enumerated() { put("treV\(n)", Art.treFrame, q.0 * w, y, q.1, rot: 0.02 * sin(t * 0.8 + Double(n) + 3)) { Art.tre($0, 54, n + 5, true) } }
        } else { put("treV1", Art.treFrame, w * 0.9, y, 0.8) { Art.tre($0, 54, 6, true) } }
        // Ngựa sắt phi, phun lửa; giặc Ân chạy trước
        let s = small ? (x: w * 0.4, flip: false, a: 1.0) : pace(0.27, 0.7, 26, 0.1), d = s.flip ? -1.0 : 1, p = t * 9, hop = abs(sin(p)), z = small ? 0.84 : 1.0, X = s.x, Y = y - 5 * k * hop
        for j in 0..<5 { let v = frac(t * 1.5 + Double(j) / 5), r = (2 + 6 * v) * k; g.fill(oval(X - d * (12 + 34 * v) * k, y - (1 + 5 * v) * k, r * 1.4, r), with: c(0xF0E0B0, 0.55 * (1 - v) * s.a)) }
        if !small { troops("an", 4, X + d * 96 * k, 15, 0.86, left: !s.flip ? false : true, alpha: s.a, sp: 1.9) { Art.troop($0, 0x3E4A6E, 0x23283E, .helm, [.spear, .shield, .none, .sword][$1], step: $2 * 1.2, belt: 0x8E9AB0) } }
        jet(X + d * 25 * k, Y - 26 * z * k, d, 46, 1.25, s.a); halo(X, y - 22 * k, 40 * k, 0xFFB04A, 0.3)
        put("giong", Art.giongFrame, X, Y, z, flip: !s.flip, alpha: s.a, rot: 0.075 * sin(p) * -d, Art.giong)
        tufts(0x7A9A3A, 0xE0C85A, 5)
    }

    // MARK: Âu Lạc

    func aulac() {
        let y = top - 1 * k; range("au1", 1.1, 50, [0x9AAE9A, 0xE6D6A8]); range("au2", 1.8, 26, [0x7E9A5E, 0xCCC07E]); haze(5, 6, 24, 0xFFF2D0, 0.5); rim(0xE8C080, 0.55)
        put("loa", Art.loaFrame, w * (small ? 0.42 : 0.31), y, small ? 0.72 : 1, Art.coLoa); let px = w * (small ? 0.42 : 0.31), pz = small ? 0.72 : 1.0; pennon(px + 4 * pz * k, y - 55 * pz * k, 0xD8322A)
        // Loạt tên đồng từ nỏ thần
        let nx = w * (small ? 0.8 : 0.5), u = frac(t / 5), loaded = u > 0.55 || u < 0.03, kick = u < 0.08 ? sin(u / 0.08 * .pi) * 2.4 : 0
        if !small { volley(nx + 20 * k, y - 21 * k, w * 0.2 - 20 * k, 20, min(1, u / 0.42), 16, 0x8A5E2E) ; if u > 0.03, u < 0.42 { halo(nx + 22 * k, y - 21 * k, 16 * k, 0xFFE9A0, 0.7 * (1 - u / 0.42)) } }
        put(loaded ? "noL" : "no", Art.noFrame, nx - kick * k, y, small ? 0.8 : 1.06) { Art.no($0, loaded) }; if small { return }
        put("cl", Art.troopFrame, nx - 23 * k, y, 0.96) { Art.troop($0, 0x8A3A24, 0xC98F68, .feather, .none, step: 0.8) }
        // Rùa vàng Kim Quy bên giếng Ngọc
        troops("trieu", 5, w * 0.66 + 34 * k * frac(t / 5), 14, 0.86, left: true, alpha: min(1, 6 * min(frac(t / 5), 1 - frac(t / 5))), sp: 1.8) { Art.troop($0, 0x3E4A6E, 0x23283E, .helm, [.spear, .shield, .none, .sword][$1], step: $2 * 1.2, belt: 0x8E9AB0) }
        let gx = w * 0.572; halo(gx, y - 12 * k, (26 + 3 * sin(t * 1.6)) * k, 0xFFF0B0, 0.6); put("quy", Art.castFrame, gx, y + 1 * k, 0.8, flip: true, rot: 0.02 * sin(t * 0.9)) { $0.cast("turtle", 40, foot: 1, tone: 0xFFC83A, 0.85) }
        for (x, z, n) in [(0.045, 0.86, 0), (0.1, 1.0, 1), (0.9, 1.0, 1), (0.955, 0.82, 0)] { put("san\(n)", Art.sanFrame, x * w, y, z) { Art.san($0, n) } }
        for (x, H, n) in [(0.013, 0.8, 1), (0.142, 0.9, 2), (0.745, 0.9, 4), (0.86, 0.96, 1), (0.99, 0.8, 2)] { put("treeA\(n)", CGRect(x: -20, y: -36, width: 40, height: 38), x * w, y, H) { Art.tree($0, 0, 32, n + 80, [0x4E7A34, 0x729A40, 0xB4C45E]) } }
        put("drum", Art.drumFrame, w * 0.79, y, 1, Art.drum); let h = frac(t / 1.4), a = h < 0.2 ? sin(h / 0.2 * .pi) : 0; for d in [-1.0, 1] { put("danhA", Art.troopFrame, w * 0.79 + d * 20 * k, y, 0.92, flip: d > 0) { Art.troop($0, 0x9A4A2A, 0xC98F68, .feather, .none, step: 0.6) }; line([(w * 0.79 + d * 17.4 * k, y - 11.6 * k), (w * 0.79 + d * 5 * k, y - (21.5 + 8 * (d > 0 ? 1 - a : a)) * k)], c(0xE8C078), 1.1 * k) }; halo(w * 0.79, y - 21 * k, 12 * k, 0xFFE9A8, 0.5 * a)
        // Quân Lạc Việt tuần quanh thành
        let s = pace(0.13, 0.47, 70, 0.3); troops("lv", 6, s.x, 15, 0.9, left: s.flip, alpha: s.a) { Art.troop($0, [0xA85A34, 0x8A3A24, 0xC2703A, 0x7A4A2A][$1], 0xC98F68, .feather, [.spear, .shield, .axe, .bow][$1], step: $2) }
        tufts(0x6E8E34, 0xB8B04E, 3.6); flock(3, 12 * k, 0.42, 0xFFF6E0, 0xA8885A, 60, 0.3)
    }

    // MARK: Hai Bà Trưng

    func haibatrung() {
        let y = top - 1 * k; range("hb1", 1.0, 60, [0x8E6A9A, 0xE8A89A]); range("hb2", 1.7, 36, [0x6E4E86, 0xCC8A92]); haze(6, 6, 30, 0xFFD8C0, 0.5); rim(0xFFD9A0, 0.55)
        if !small { for (x, z, n) in [(0.04, 0.9, 1), (0.075, 1.0, 2), (0.93, 1.0, 3), (0.965, 0.86, 1)] { put("treH\(n)", Art.treFrame, x * w, y, z * 0.92, rot: 0.018 * sin(t * 0.8 + x * 20)) { Art.tre($0, 50, n + 20, false) } }; for (x, n) in [(0.125, 0), (0.88, 1)] { put("sanH\(n)", Art.sanFrame, x * w, y, 0.86) { Art.san($0, n) } } }
        // Cờ hai hàng, trống đồng giục quân
        if !small { for j in 0..<10 { let x = w * (0.17 + 0.073 * Double(j)); line([(x, y), (x, y - 47 * k)], c(0x6E3A24), 1.1 * k); pennon(x, y - 46 * k, j % 2 == 0 ? 0xE8A92E : 0xC8282A) } }
        // Hai bà cưỡi voi, cờ lệnh và lọng vàng
        let v = small ? (x: w * 0.36, flip: false, a: 1.0) : pace(0.3, 0.68, 80, 0.15), d = v.flip ? -1.0 : 1
        for n in 0..<2 { let X = v.x + d * (n == 0 ? 0 : (small ? 88 : 92)) * k, p = t * 2.4 + Double(n) * 1.3; halo(X, y - 40 * k, 34 * k, 0xFFE9B0, 0.3 * v.a); put("ba\(n)", Art.voiFrame, X, y - 1 * k * abs(sin(p)), small ? 0.7 : 0.86, flip: !v.flip, alpha: v.a, rot: 0.024 * sin(p)) { Art.voi($0, n == 0 ? 0xC8282A : 0x2E6E8A, 0xFFD05A) { i in i.at(-3, -4, 0.94) { i.arm(.parasol, -1.6, 0) }; Art.seat(i, n == 0 ? 0xFFC93A : 0xF2704A, n == 0 ? 0xE09A1E : 0xB8402E, .vanh, .sword, skin: 0xF0C49E, belt: 0xB3261E) } }
            if !small { put("qt\(n)", Art.troopFrame, X + d * 34 * k, y, 0.86, flip: v.flip, alpha: v.a) { Art.troop($0, 0x7A2E4A, 0x2E2436, .dau, .spear, step: 0.8) } } }
        if small { return }
        troops("nq", 7, v.x - d * 44 * k, 15, 0.9, left: v.flip, alpha: v.a) { Art.troop($0, [0xD8503A, 0x8A3A6A, 0xE8A03A, 0x5E4A8A][$1], 0x33283E, [.vanh, .non, .khan, .vanh][$1], [.spear, .bow, .shield, .sword][$1], step: $2) }
        troops("nt", 5, v.x + d * 200 * k, 15, 0.9, left: v.flip, alpha: v.a) { Art.troop($0, [0xE8A03A, 0xD8503A, 0x5E4A8A, 0x8A3A6A][$1], 0x33283E, [.khan, .vanh, .vanh, .non][$1], [.spear, .shield, .spear, .axe][$1], step: $2) }
        for (n, x) in [0.215, 0.79].enumerated() { let h = frac(t / 0.9 + Double(n) * 0.5), a = h < 0.25 ? sin(h / 0.25 * .pi) : 0; put("warD", Art.warDrum, x * w, y, 0.95, Art.trong); put("danhH", Art.troopFrame, x * w - 17 * k, y, 0.9) { Art.troop($0, 0x8A3A6A, 0x33283E, .vanh, .none, step: 0.7) }; line([(x * w - 14.6 * k, y - 10 * k), (x * w - (9 - 4 * a) * k, y - (22 - 6 * a) * k)], c(0xF2D8A0), 1.3 * k); halo(x * w, y - 15 * k, 16 * k, 0xFFE9A8, 0.4 * a) }
        petals(70, [0xFFC93A, 0xF2704A, 0xFFE9B0], 0.38, "M0 6 C-4 2 -4 -3 0 -6 C4 -3 4 2 0 6 Z")
    }

    // MARK: Bạch Đằng

    func bachdang() {
        range("bd1", 1.2, 44, [0x5E7E92, 0xB8C4BC]); haze(7, 4, 30, 0xF0E8D8, 0.55)
        // Nước ròng theo nhịp chậm: cọc nhô lên rồi lại khuất
        let low = 0.5 - 0.5 * cos(t / 40 * 2 * .pi), rise = 1.5 + 17 * low
        for (x, z, s) in small ? [(0.9, 0.5, 2)] : [(0.065, 0.62, 2), (0.3, 0.4, 3), (0.94, 0.7, 5)] { put("karstB\(s)", Art.karstFrame, min(w - shape.radius - 78 * z * k, max(shape.radius + 78 * z * k, x * w)), top + 1 * k, z) { Art.karst($0, s, far: [0x7F98A6, 0xAEC2C4], near: [0x7E8E8A, 0x40565A], leaf: [0x2F5B4A, 0x43785A, 0x6B9F6F], lit: false) } }
        inside { l in ripples(l, 130, 0xE0F2EC, 0.24); ripples(l, 50, 0x0A2230, 0.4) }; rim(0xCFE4E0, 0.3)
        func stake(_ x: Double, _ n: Int, _ z: Double, _ back: Bool) { let r = (hash(n, 3) - 0.35) * 0.42; g.scoped { l in l.clip(to: box(0, 0, w, top + 3 * k)); Art.put(l, "coc\(n % 4)", Art.cocFrame, x, top + (28 - rise * (0.8 + 0.4 * hash(n, 4))) * k, z * k, alpha: back ? 0.8 : 1, rot: r) { Art.coc($0, n % 4) } }; let u = frac(t * 0.5 + hash(n, 5)); if rise > 3 { g.stroke(oval(x, top + 1.6 * k, (3 + 5 * u) * k, (0.9 + 1.2 * u) * k), with: c(0xF0FFFA, 0.6 * (1 - u)), lineWidth: 0.8 * k) } }
        let A = small ? 0.22 : 0.4, B = small ? 0.86 : 0.9, nS = small ? 7 : 26; for n in 0..<nS where n % 2 == 0 { stake(w * (A + (B - A) * (Double(n) + 0.5 * hash(n, 1)) / Double(nS)), n, 0.8, true) }
        // Thuyền giặc mắc cọc, nghiêng và cháy khi nước xuống
        for (n, q) in ((small ? [(0.56, 0.74, 1)] : [(0.53, 0.86, -1), (0.665, 1, 1), (0.81, 0.88, -1)]) as [(Double, Double, Double)]).enumerated() { let tilt = q.2 * 0.17 * low, bob = (1 - low) * sin(t * 0.9 + Double(n)), X = q.0 * w, torn = n != 1
            g.scoped { l in l.clip(to: box(0, 0, w, top + 3.4 * k)); Art.put(l, "lau\(torn)", Art.lauFrame, X, top + (1.4 + 0.8 * bob - 1.5 * low) * k, q.1 * 0.92 * k, flip: true, rot: tilt + 0.014 * bob) { Art.lau($0, torn) } }; g.fill(oval(X, top + 3 * k, 36 * q.1 * k, 1.3 * k), with: c(0xF0FFFA, 0.34)); if low > 0.35 { let a = min(1, (low - 0.35) * 3); if n != 1 || small { blaze(X + 12 * k, top - 21 * q.1 * k, 0.9 * a) }; blaze(X - 16 * k * q.2, top - 13 * q.1 * k, 0.66 * a, smoke: false) } }
        for n in 0..<nS where n % 2 == 1 { stake(w * (A + (B - A) * (Double(n) + 0.5 * hash(n, 1)) / Double(nS)), n, 0.95, false) }
        if small { return }
        // Thuyền nhẹ đổ ra đánh úp
        for n in 0..<4 { let s = pace(0.1 + 0.03 * Double(n), 0.36 + 0.045 * Double(n), 44 + 6 * Double(n), 0.1 + 0.27 * Double(n)), st = Int(frac(t * 0.9 + Double(n) * 0.3) * 10), Y = top + (1.6 + 0.8 * sin(t * 1.3 + Double(n) * 2)) * k; put("nhe\(st)", Art.nheFrame, s.x, Y, 0.84, flip: s.flip, alpha: s.a, rot: 0.02 * sin(t * 1.2 + Double(n))) { Art.nhe($0, sin(Double(st) / 10 * 2 * .pi)) }; g.scoped { l in l.opacity = s.a; var p = self; p.g = l; p.pennon(s.x + (s.flip ? 18.5 : -18.5) * k, Y - 22.5 * k, 0xE0322A) }; g.fill(oval(s.x - (s.flip ? -1 : 1) * 26 * k, top + 2.6 * k, 9 * k, 1.2 * k), with: c(0xF0FFFA, 0.4 * s.a)) }
        let u = frac(t / 4.6); if u < 0.6 { volley(w * 0.34, top - 12 * k, w * 0.27, 26, u / 0.6, 13, 0x5E3E24, fire: true) }
        // Bờ cao: Ngô Quyền phất cờ lệnh
        let hx = w * 0.205; put("mo", CGRect(x: -34, y: -16, width: 68, height: 18), hx, top + 1 * k, 1) { i in i.v("M-32 2 C-26 -8 -14 -13 0 -14 C14 -13 26 -8 32 2 Z", [0x8AA05A, 0x4E6E4A]); for j in 0..<9 { Art.bush(i, -26 + 52 * hash(j, 2), 0.6 - 5 * hash(j, 3), 2, 30 + j) } }
        line([(hx + 7 * k, top - 13 * k), (hx + 7 * k, top - 54 * k)], c(0x6E4426), 1.3 * k); wavyFlag(hx + 7 * k, top - 53 * k, 22, 13, [0xE83A2E, 0xB81E1C, 0xF0503A], 0xF2C94C); put("ngo", Art.troopFrame, hx - 3 * k, top - 13 * k, 0.94) { Art.troop($0, 0xC2302A, 0x4A2420, .helm, .sword, step: 0.7, belt: 0xF2C94C) }; for (n, d) in [-17.0, 19].enumerated() { put("canh\(n)", Art.troopFrame, hx + d * k, top - 8 * k, 0.8, flip: n == 1) { Art.troop($0, 0x8A4A2A, 0x3A2A24, .khan, n == 0 ? .spear : .bow, step: 0.6) } }
    }
    /// Cờ vuông tua răng cưa.
    func wavyFlag(_ x: Double, _ y: Double, _ W: Double, _ H: Double, _ cs: [UInt32], _ edgeC: UInt32) {
        func q(_ u: Double, _ v: Double) -> P { pt(x + u * W * k, y + v * H * k + 1.7 * k * u * sin(t * 4 - u * 6)) }
        var p = Path(); p.move(to: q(0, 0)); for j in 1...10 { p.addLine(to: q(Double(j) / 10, j % 2 == 1 ? -0.1 : 0)) }; for j in 0...6 { p.addLine(to: q(j % 2 == 1 ? 1.1 : 1, Double(j) / 6)) }; for j in (0...10).reversed() { p.addLine(to: q(Double(j) / 10, j % 2 == 1 ? 1.1 : 1)) }; p.closeSubpath()
        g.fill(p, with: c(edgeC)); var i = Path(); i.move(to: q(0, 0.1)); for j in 1...8 { i.addLine(to: q(Double(j) / 8 * 0.9, 0.1)) }; for j in (0...8).reversed() { i.addLine(to: q(Double(j) / 8 * 0.9, 0.9)) }; i.closeSubpath(); g.fill(i, with: .linearGradient(Gradient(colors: cs.map { Color(hex: $0) }), startPoint: pt(x, 0), endPoint: pt(x + W * k, 0)))
    }

    // MARK: Thăng Long

    func thanglong() {
        let y = top - 1.2 * k; range("tl1", 0.9, 44, [0xC8A8B8, 0xFFDCB8]); haze(8, 6, 40, 0xFFF0DC, 0.75, 6)
        inside { l in ripples(l, 90, 0xF4FFF0, 0.2) }; rim(0xF6F0C8, 0.4)
        // Rồng vàng bay lên từ sông Hồng
        let L = small ? 110.0 : 230, s = small ? (x: w * 0.72, flip: false, a: 1.0) : pace(0.24, 0.98, 56, 0.35), hy = (small ? 30 : 21) * k + 3 * k * sin(t * 0.5)
        halo(s.x - (s.flip ? -1 : 1) * 40 * k, hy, 90 * k, 0xFFE9A0, 0.35 * s.a)
        if !small { put("dien", Art.dienFrame, w * 0.5, y, 1.02, Art.dienLy); put("bao", Art.baoThien, w * 0.335, y, 0.98, Art.thapBao); for (x, f) in [(0.415, false), (0.585, true)] { put("dienN", Art.dienFrame, x * w, y, 0.5, flip: f, Art.dienLy) } }
        // Hồ sen và Liên Hoa Đài
        let hx = w * (small ? 0.3 : 0.735); inside { l in mirror(l, "lien", Art.motCot, hx, small ? 0.86 : 1, 0.34, Art.lienHoa) }; put("lien", Art.motCot, hx, top + 0.6 * k, small ? 0.86 : 1.08, Art.lienHoa)
        for j in 0..<(small ? 5 : 15) { let x = hx + (Double(j) - (small ? 2 : 7)) * 12.5 * k + 5 * k * hash(j, 1), z = 0.62 + 0.4 * hash(j, 2); guard abs(x - hx) > 9 * k else { continue }; g.fill(oval(x + 5 * k, top + 1.6 * k, 6 * k, 1.6 * k), with: c(0x4E9A6A)); if j % 3 != 2 { put("sen\(j % 2)", Art.hoadang, x, top - (2 + 5 * hash(j, 5)) * k, z, rot: 0.05 * sin(t + Double(j))) { Art.lotus($0, j % 2 == 0 ? 0xFF8AB0 : 0xFFC0D4) }; line([(x, top - (2 + 5 * hash(j, 5)) * k), (x + 1 * k, top + 1 * k)], c(0x4E9A6A), 0.9 * k) } }
        if !small {
            for (x, H, n) in [(0.02, 0.86, 1), (0.055, 1.0, 2), (0.27, 0.9, 3), (0.655, 0.9, 1), (0.86, 1.0, 2), (0.945, 0.92, 3), (0.985, 0.8, 1)] { put("treeT\(n)", CGRect(x: -20, y: -36, width: 40, height: 38), x * w, y, H) { Art.tree($0, 0, 32, n + 90, [0x4E8A52, 0x78B060, 0xD8D47A]) } }
            for (x, z) in [(0.125, 0.62), (0.205, 0.46), (0.9, 0.56)] { put("dienN2", Art.dienFrame, x * w, y, z, Art.dienLy) }
            for n in 0..<6 { let q = pace(0.08, 0.64, 150 + 14 * Double(n), 0.21 * Double(n)), f = gait(Double(n) * 0.3, 0.8); put("ly\(n % 3)-\(f.0)", Art.troopFrame, q.x, y, 0.86, flip: q.flip, alpha: q.a) { Art.troop($0, [0xE8A03A, 0xB8483A, 0x5E8AA8][n % 3], 0xF6EFE0, [.vanh, .canh, .none][n % 3], [.none, .none, .parasol][n % 3], step: 1.2 * f.1, skin: 0xE0B48C, dress: true, belt: 0xF6E0A0) } }
        }
        g.scoped { l in l.clip(to: box(0, 0, w, top)); var p = self; p.g = l; p.dragon("vang", p.coil(s.x, hy, L, small ? 6 : 10, small ? 2 : 3.2, !s.flip, 1.5, n: small ? 34 : 54), (small ? 0.62 : 0.78) * k, [0xFFF2B0, 0xFFC53A, 0xD8841A], [0xF0603A, 0xFFB04A], 0x8A4210, right: !s.flip, alpha: s.a) }
        if !small { let d = s.flip ? -1.0 : 1, bx = s.x + d * 40 * k, by = hy + 2 * k * sin(t * 2); halo(bx, by, 12 * k, 0xFFF6D0, 0.9 * s.a); g.fill(oval(bx, by, 3 * k, 3 * k), with: c(0xFFFFFF, s.a)) }; haze(4, 44, 54, 0xFFFFFF, 0.3, 9)
    }

    // MARK: Chăm Pa

    func champa() {
        let y = top - 1 * k, cx = w * (small ? 0.4 : 0.5); g.scoped { l in l.clip(to: box(0, 0, w, top)); let sx = w * (small ? 0.78 : 0.655); halo(sx, 35 * k, 34 * k, 0xFFE0A0, 0.8, l); l.fill(oval(sx, 35 * k, 11 * k, 11 * k), with: c(0xFFF4CC, 0.95)) }
        range("cp1", 1.0, 40, [0x9A88B8, 0xF6BE9A]); haze(5, 4, 22, 0xFFE4C4, 0.5); range("cp2", 0.7, 17, [0xF2B878, 0xD88A50]); rim(0xFFD9A0, 0.5)
        // Quần tháp trên đồi
        for (key, x, z, f) in small ? [("cM", 0.4, 0.94, Art.chamMain)] : [("cF", 0.5 + 64 * k / w, 0.98, Art.chamFire), ("cG", 0.5 + 118 * k / w, 0.96, Art.chamGate), ("cG", 0.5 - 62 * k / w, 0.72, Art.chamGate), ("cM", 0.5, 1.0, Art.chamMain)] as [(String, Double, Double, (Ink) -> Void)] { put(key, Art.chamFrame, x * w, y, z, f) }
        halo(cx, y - 9 * k, 12 * k, 0xFFB04A, 0.4 + 0.12 * sin(t * 6)); if small { let a = Int(frac(t * 0.3) * 16); put("aps\(a)", Art.apsaraFrame, w * 0.76, y, 0.98) { Art.apsara($0, sin(Double(a) / 16 * 2 * .pi)) }; return }
        smokeUp(cx + 64 * k, y - 34 * k, 6, 18, 0xFFFFFF, 0.4, 0.12)
        for (x, H, L) in [(0.03, 50.0, 3.0), (0.055, 42, -3), (0.93, 46, 3), (0.965, 52, -4)] { put("palmC\(Int(H))", CGRect(x: -24, y: -58, width: 48, height: 60), x * w, y, 0.94) { Art.palm($0, H, L) } }
        for (x, n) in [(0.085, 1), (0.345, 2), (0.69, 3), (0.9, 4)] { put("xr\(n)", Art.xrFrame, x * w, y, 0.84) { Art.cactus($0, n) } }
        // Vũ điệu Apsara
        for (n, x) in [0.15, 0.187, 0.224, 0.261, 0.298].enumerated() { let a = Int(frac(t * 0.3 + Double(n) * 0.06) * 16), v = sin(Double(a) / 16 * 2 * .pi); put("aps\(a)", Art.apsaraFrame, x * w + 5 * k * sin(t * 0.6), y - 1.4 * k * abs(sin(t * 1.9 + Double(n) * 0.38)), n == 2 ? 1.06 : 0.94, rot: 0.04 * v) { Art.apsara($0, v) } }
        for (n, x) in [0.115, 0.372].enumerated() { let q = Int(frac(t * 1.3 + Double(n) * 0.5) * 8); put("gin\(q)", Art.ginangFrame, x * w, y, 1, flip: n == 1) { Art.ginang($0, sin(Double(q) / 8 * 2 * .pi)) } }
        // Đoàn rước lễ Katê lên tháp
        let s = pace(0.72, 0.9, 80, 0.2); for n in 0..<6 { let q = gait(Double(n) * 0.29, 0.8), X = s.x + Double(n) * 17 * k * (s.flip ? 1 : -1); put("kate\(n % 3)-\(q.0)", Art.troopFrame, X, y, 0.92, flip: s.flip, alpha: s.a * edge(X)) { i in Art.troop(i, [0xFFFDF6, 0xD8463A, 0x3E8A7A][n % 3], 0xF6F0E4, .none, n % 3 == 0 ? .parasol : .none, step: 1.2 * q.1, skin: 0xB87E56, dress: true, belt: 0xC2302A); i.f("M-2.3 -21.6 C-3 -26 3 -26 2.9 -22.4 C1 -23 -0.8 -22.6 -2.3 -21.6 Z", 0xFFFDF6); i.l(-2.2, -22.4, 2.8, -23.2, 0xC2302A, 0.6); if n % 3 == 1 { i.v("M-3.4 -26 C-4.4 -30 -2 -31 -2 -33 L2.4 -33 C2.4 -31 4.8 -30 3.8 -26 Z", [0xD88A54, 0x8A4424]); i.l(-3.4, -29, 3.8, -29, 0xF6DDB0, 0.5) } } }
        // Cát bay
        for i in 0..<26 { let u = frac(t * (0.05 + 0.04 * hash(i, 1)) + hash(i)), x = u * w, Y = top - (1 + 13 * hash(i, 2) + 2 * sin(t + Double(i))) * k; g.fill(oval(x, Y, 0.7 * k, 0.5 * k), with: c(0xFFE9C0, 0.7 * edge(x))) }
    }

    // MARK: Triều Nguyễn

    func trieunguyen() {
        let y = top - 1.2 * k; range("tn3", 0.8, 34, [0xB8A0B8, 0xFFD9B0]); haze(5, 10, 34, 0xFFF0D8, 0.6); rim(0xB3261E, 0.8, 1.4)
        let cx = w / 2; if small { g.scoped { l in Art.put(l, "thai", Art.thaiFrame, cx, y, 0.82 * k, Art.thaiHoa) }; put("vua", Art.vuaFrame, cx, y, 0.8, Art.vua) } else {
            for (n, x) in [0.02, 0.05, 0.09, 0.91, 0.95, 0.98].enumerated() { put("pt\(n % 3 + 1)", Art.thong, x * w, y, [0.7, 0.92, 0.76, 0.76, 0.92, 0.7][n]) { Art.pineTall($0, [48.0, 52, 44][n % 3], n % 3 + 1) } }
            put("thai", Art.thaiFrame, cx, y, 1.12, Art.thaiHoa)
            for d in [-1.0, 1] { for (n, o) in [112.0, 126].enumerated() { let X = cx + d * o * k; line([(X, y), (X, y - 48 * k)], c(0xA82A1E), 1.3 * k); wavyFlag(X, y - 48 * k, 17, 11, n == 0 ? [0xFFD24A, 0xE8A01E, 0xFFE07A] : [0xE8483A, 0xB3261E, 0xF0604A], n == 0 ? 0xD8322A : 0xFFD96A) } }
        }
        halo(cx, y - 24 * k, 34 * k, 0xFFF0B0, 0.4 + 0.06 * sin(t * 1.3)); if !small { put("vua", Art.vuaFrame, cx, y, 0.98, Art.vua) }
        // Bá quan hai hàng: văn bên trái, võ bên phải, lần lượt vái theo hàng
        let cs: [(UInt32, UInt32)] = [(0x8E3AA0, 0x5A2270), (0x2E6EB0, 0x1C4478), (0x2E8A66, 0x1C5844), (0xC8402E, 0x86241C), (0x3E4E9A, 0x262F66)]
        for d in [-1.0, 1] { for j in 0..<(small ? 2 : 12) { let X = cx + d * (small ? 36 + 22 * Double(j) : 146 + 21 * Double(j) + 20 * Double(j / 3)) * k, u = frac(t / 9 - Double(j) * 0.012), b = u < 0.3 ? pow(sin(u / 0.3 * .pi), 0.7) : 0, f = Int((b * 8).rounded()), q = cs[(j / 3) % 5]; guard abs(X - cx) < w / 2 - (small ? 0 : 108 * k) else { continue }
            put("quan\((j / 3) % 5)-\(f)", Art.quanFrame, X, y, 0.96, flip: d > 0) { Art.quan($0, q.0, q.1, Double(f) / 8) } } }
        if small { return }
        for d in [-1.0, 1] {
            for (n, o) in [209.0, 292, 375].enumerated() { let X = cx + d * o * k; guard abs(X - cx) < w / 2 - 108 * k else { continue }; put("dinh", Art.dinhFrame, X, y + 0.6 * k, 0.9, Art.dinh); smokeUp(X, y - 14 * k, 6, 26, 0xFFFFFF, 0.42, 0.12 + 0.01 * Double(n), 1.2, 4.6) }
            // Voi, ngựa chầu ở hai đầu sân
            let X = cx + d * min(w / 2 / k - 76, 478) * k, p = t * 1.1 + d; put("voiN", Art.voiFrame, X, y, 0.72, flip: d < 0, rot: 0.012 * sin(p)) { Art.voi($0, 0xF2B62E, 0xB3261E) { i in Art.seat(i, 0xC8322A, 0x5A1A16, .dau, .parasol) } }
        }
        for n in 0..<4 { let s = pace(n % 2 == 0 ? 0.06 : 0.62, n % 2 == 0 ? 0.36 : 0.94, 90 + 10 * Double(n), 0.3 * Double(n)), f = gait(Double(n) * 0.3, 0.8); put("linh\(n % 2)-\(f.0)", Art.troopFrame, s.x, y + 1.2 * k, 0.8, flip: s.flip, alpha: s.a) { Art.troop($0, 0xD8402E, 0xF6EFE0, .dau, n % 2 == 0 ? .parasol : .spear, step: 1.2 * f.1, belt: 0xF2C94C) } }
    }

    // MARK: Quang Trung

    func quangtrung() {
        let y = top - 1 * k; range("qt1", 1.1, 46, [0x4A2A3E, 0x8E3A34]); range("qt2", 1.8, 24, [0x3A1E2E, 0x6E2A28]); haze(6, 6, 30, 0xFF9A5A, 0.32); rim(0xFFB05A, 0.5)
        // Đồn giặc bốc cháy
        let fx = w * (small ? 0.78 : 0.86); halo(fx, y - 16 * k, 92 * k, 0xFF7A2A, 0.42 + 0.06 * sin(t * 9)); put("don", Art.donFrame, fx, y, small ? 0.66 : 1, Art.don); for (n, d) in ((small ? [-12, 14] : [-34, -14, 12, 33]) as [Double]).enumerated() { blaze(fx + d * k, y - [36.0, 13, 22, 36][n] * (small ? 0.6 : 1) * k, [1, 0.8, 0.9, 1.05][n] * (small ? 0.7 : 1)) }
        // Vua Quang Trung thúc voi giữa rừng cờ đào
        let s = small ? (x: w * 0.3, flip: false, a: 1.0) : pace(0.3, 0.5, 60, 0.2), X = s.x, p = t * 2.8
        if !small {
            for (n, q) in [(0.03, 0.86), (0.075, 1.0), (0.115, 0.84)].enumerated() { put("dao\(n % 3)", CGRect(x: -20, y: -36, width: 40, height: 38), q.0 * w, y, q.1 * 1.05) { Art.tree($0, 0, 32, n + 10, [0xD85A86, 0xF58AB0, 0xFFD0E0]) } }
            for j in 0..<11 { let x = X - 118 * k + Double(j) * 24 * k + 2 * k * sin(t * 2 + Double(j)); guard edge(x) > 0.3 else { continue }; line([(x, y), (x, y - (46 + 5 * hash(j, 2)) * k)], c(0x5E2A1A), 1.1 * k); wavyFlag(x, y - (46 + 5 * hash(j, 2)) * k, 15, 10, [0xF03A2E, 0xC0201C, 0xFF5A44], 0xFFC83A) }
            troops("ts", 9, X - 38 * k, 14.5, 0.92, left: false, sp: 1.5) { Art.troop($0, [0x7A3A24, 0xA8482E, 0x5E3424, 0x8E3A2A][$1], 0x2E2430, .khan, [.sword, .spear, .shield, .spear][$1], step: $2 * 1.1, belt: 0xE8A92E) }
        }
        halo(X, y - 46 * k, 40 * k, 0xFFD080, 0.4); put("vqt", Art.voiFrame, X, y - 1.4 * k * abs(sin(p)), small ? 0.8 : 0.92, flip: true, rot: 0.03 * sin(p)) { Art.voi($0, 0xC8282A, 0xFFD05A) { i in i.f("M-3 -8 C-9 -6 -11 0 -14 3 C-8 4 -4 2 -2.6 -1 Z", 0xF0483A); Art.seat(i, 0xD8483A, 0x3A1E1A, .khan, .sword, belt: 0xFFD05A); for r in 0..<3 { for q in 0..<3 { i.f(oval(-1.4 + Double(q) * 1.4, -7 + Double(r) * 1.5, 0.55, 0.5), 0xFFD96A, 0.9) } } } }
        if small { return }
        // Đội khiêng ván rơm và hoả hổ xung trận
        for n in 0..<2 { let q = gait(Double(n) * 0.4, 1.4), x = X + (74 + 62 * Double(n)) * k; put("moc\(q.0)", Art.mocFrame, x, y - 0.8 * k * abs(q.1), 0.94) { Art.moc($0, 1.4 * q.1) } }
        for n in 0..<3 { let q = gait(Double(n) * 0.3, 1.5), x = X + (174 + 17 * Double(n)) * k; put("hh-\(q.0)", Art.troopFrame, x, y, 0.92) { i in Art.troop(i, 0x8E3A2A, 0x2E2430, .khan, .none, step: 1.2 * q.1, belt: 0xE8A92E); i.at(0.6, -11.4, 1, rot: -0.12) { i.v(i.r(-6, -1.4, 17, 2.8, 1), [0xC89A5A, 0x6E4420]); i.f(i.r(10, -1.8, 1.6, 3.6), 0x3A2418) } }; if n != 1 { jet(x + 11 * k, y - 12 * k, 1, 32, 0.9) } }
        let u = frac(t / 4.2); if u < 0.55 { volley(X + 160 * k, y - 20 * k, max(60 * k, fx - X - 190 * k), 24, u / 0.55, 14, 0xD8A878, fire: true) }
        // Tàn lửa lẫn cánh đào
        for i in 0..<40 { let v = frac(t * (0.1 + 0.08 * hash(i, 1)) + hash(i)), x = w * (0.55 + 0.45 * hash(i, 2)) - 40 * v * k, Y = top - (4 + 52 * v) * k; g.fill(oval(x, Y, (0.5 + 0.8 * hash(i, 3)) * k, (0.5 + 0.8 * hash(i, 3)) * k), with: c(i % 2 == 0 ? 0xFFC04A : 0xFF7A2A, 0.9 * (1 - v) * edge(x))) }
        petals(50, [0xF58AB0, 0xFFC0D4, 0xF06A9A], 0.42, "M0 6 C-4.6 2 -4.4 -3.4 0 -6 C4.4 -3.4 4.6 2 0 6 Z")
    }
}

extension Backdrop {
    /// Nền trong dock của nhóm Lịch sử Việt Nam.
    func history(_ g: GraphicsContext, _ s: CGSize, _ r: inout RNG) {
        let all = box(0, 0, s.width, s.height), H = s.height, W = s.width
        func col(_ x: UInt32, _ a: Double = 1) -> GraphicsContext.Shading { .color(Color(hex: x, a)) }
        func shade(_ x: UInt32, _ a: Double, from: Double = 0.3) { g.fill(all, with: .linearGradient(Gradient(colors: [Color(hex: x, 0), Color(hex: x, a)]), startPoint: pt(0, H * from), endPoint: pt(0, H))) }
        func grain(_ n: Int, _ cs: [UInt32], _ a: Double) { for i in 0..<n { g.fill(oval(r.next() * W, r.next() * H, (0.4 + r.next()) * k, (0.4 + 0.7 * r.next()) * k), with: col(cs[i % cs.count], a)) } }
        func band(_ y: Double, _ hh: Double, _ step: Double, _ f: (Path) -> Void, _ one: (Double) -> Path) { var p = Path(), x = 0.0; while x < W { p.addPath(one(x)); x += step }; f(p) }
        /// Mây xoắn kiểu gấm.
        func cloud(_ x: Double, _ y: Double, _ z: Double, _ c: UInt32, _ a: Double) { var p = Path(); for (dx, R, d) in [(-6.0, 3.4, 1.0), (0, 4.8, 1), (6, 3.4, -1)] { for j in 0...22 { let u = Double(j) / 22, A = d > 0 ? .pi - u * 4.6 : u * 4.6, q = pt(x + (dx + cos(A) * R * (1 - 0.72 * u)) * z, y + (-sin(A) * R * (1 - 0.72 * u)) * z); if j == 0 { p.move(to: q) } else { p.addLine(to: q) } } }; p.move(to: pt(x - 9.4 * z, y + 1 * z)); p.addQuadCurve(to: pt(x + 9.4 * z, y + 1 * z), control: pt(x, y + 3.4 * z)); g.stroke(p, with: col(c, a), style: StrokeStyle(lineWidth: 0.95 * z, lineCap: .round)) }
        /// Sóng vảy cá.
        func scales(_ R: Double, _ y0: Double, _ c: UInt32, _ a: Double) { var p = Path(), n = 0, y = y0; while y < H + R { var x = n % 2 == 0 ? 0 : R; while x < W + R { for q in [1.0, 0.68, 0.36] { p.addArc(center: pt(x, y), radius: R * q, startAngle: .degrees(180), endAngle: .degrees(360), clockwise: false); p.move(to: pt(x + 2 * R * 0 + R * 0.68, y)) }; x += 2 * R }; y += R * 0.62; n += 1 }; g.stroke(p, with: col(c, a), lineWidth: 0.8 * k) }
        switch id {
        case .laclong: g.fill(all, with: v([0x2E8E9E, 0x14607A, 0x0A3850], s)); scales(15 * k, 6 * k, 0xBFF4E8, 0.2); for _ in 0..<70 { let z = (0.8 + 1.8 * r.next()) * k; g.stroke(oval(r.next() * W, r.next() * H, z, z), with: col(0xE8FFFA, 0.4), lineWidth: 0.7 * k) }; shade(0x062838, 0.5)
        case .trongdong: // các vành hoa văn trên tang trống
            g.fill(all, with: v([0xB08A46, 0x7E5E2C, 0x4A381C], s)); for _ in 0..<150 { let z = (6 + 26 * r.next()) * k; g.fill(oval(r.next() * W, r.next() * H, z * 1.5, z * 0.5), with: col(r.next() < 0.6 ? 0x4E8A72 : 0x2E2412, 0.1)) }
            let gd: UInt32 = 0xF6D48A; for y in [7.0, 15, 46, 54] where y * k < H { g.fill(box(0, y * k, W, 0.8 * k), with: col(gd, 0.6)); g.fill(box(0, (y + 0.9) * k, W, 0.7 * k), with: col(0x2A1E0C, 0.45)) }
            band(0, 0, 3 * k, { g.stroke($0, with: col(gd, 0.45), lineWidth: 0.7 * k) }) { x in Path { $0.move(to: pt(x, 1.5 * k)); $0.addLine(to: pt(x, 6 * k)) } }
            for y in [11.4, 50.4] where y * k < H - 2 * k { band(0, 0, 7.4 * k, { g.stroke($0, with: col(gd, 0.55), lineWidth: 0.7 * k) }) { x in var p = oval(x + 3 * k, y * k, 2.5 * k, 2.5 * k); p.addPath(oval(x + 3 * k, y * k, 0.8 * k, 0.8 * k)); p.move(to: pt(x + 5 * k, y * k - 1.6 * k)); p.addLine(to: pt(x + 8.2 * k, y * k + 1.6 * k)); return p } }
            var x = 30 * k; while x < W { Art.put(g, "lacNen", Art.lacFrame, x, 31 * k, 0.94 * k, alpha: 0.3) { Art.lac($0, 0.7, gd, 0x4A381C) }; x += 62 * k }; shade(0x20160A, 0.42)
        case .giong: // phên tre đan
            g.fill(all, with: v([0xC8B054, 0x8E8236, 0x565A22], s)); let b = 9 * k; var y = 0.0, n = 0; while y < H + b { var x = 0.0, m = 0; while x < W { let up = (m + n) % 2 == 0, q = up ? CGRect(x: x + 0.5, y: y - b * 0.42, width: b - 1, height: b * 1.84) : CGRect(x: x - b * 0.42, y: y + 0.5, width: b * 1.84, height: b - 1); if up { g.fill(Path(q), with: .linearGradient(Gradient(colors: [Color(hex: 0x7E7A30), Color(hex: 0xC4B45A), Color(hex: 0x7E7A30)]), startPoint: pt(q.minX, 0), endPoint: pt(q.maxX, 0))) } else { g.fill(Path(q), with: .linearGradient(Gradient(colors: [Color(hex: 0xB8A248), Color(hex: 0x8A7E34)]), startPoint: pt(0, q.minY), endPoint: pt(0, q.maxY))) }; x += b; m += 1 }; y += b; n += 1 }; g.fill(all, with: col(0x2E3A14, 0.34)); shade(0x1C260C, 0.62)
        case .aulac: // luỹ đất nện, lẫn mũi tên đồng và mảnh gốm
            g.fill(all, with: v([0xB4794A, 0x8A5434, 0x563222], s)); var y = 0.0, n = 0; while y < H { let hh = (5 + 5 * r.next()) * k; g.fill(box(0, y, W, hh), with: col([0xD8A066, 0x6A3E26, 0xB4784A][n % 3], 0.24)); g.fill(box(0, y, W, 0.7 * k), with: col(0x3A1E10, 0.3)); y += hh; n += 1 }; grain(1500, [0xE8BC84, 0x3E2214, 0xC08A58], 0.34)
            var x = 26 * k, i = 0; while x < W { let Y = H * (0.2 + 0.64 * r.next()); g.scoped { l in l.translateBy(x: x, y: Y); l.rotate(by: .radians(r.next() * 6)); l.scaleBy(x: k * 1.1, y: k * 1.1); if i % 3 != 2 { l.fill(SVG.path("M0 -7 L2.6 1 L0.9 0.4 L0.9 6 L-0.9 6 L-0.9 0.4 L-2.6 1 Z"), with: col(0x7EB09A, 0.72)); l.stroke(Path { $0.move(to: pt(0, -6)); $0.addLine(to: pt(0, 5)) }, with: col(0xE8D08A, 0.7), lineWidth: 0.6) } else { l.fill(SVG.path("M-7 -3 C-3 -5 4 -5 7 -2 L4 4 L-5 3 Z"), with: col(0xE0A878, 0.6)); for q in [-1.4, 0.8] { l.stroke(Path { $0.move(to: pt(-5, q)); $0.addLine(to: pt(5, q)) }, with: col(0x5A2E1A, 0.6), lineWidth: 0.6) } } }; x += (44 + 50 * r.next()) * k; i += 1 }; shade(0x24120A, 0.52)
        case .haibatrung: g.fill(all, with: v([0xB83E52, 0x7E2448, 0x431634], s)); var n = 0, y = 9 * k; while y < H + 8 * k { var x = (n % 2 == 0 ? 14 : 38) * k; while x < W { cloud(x, y, 1.02 * k, 0xFFD27A, 0.27); x += 48 * k }; y += 15 * k; n += 1 }; shade(0x260A1E, 0.5)
        case .bachdang: // lòng sông và bãi cọc
            g.fill(all, with: v([0x4E8088, 0x24505E, 0x0E2A38], s)); for _ in 0..<26 { let x = r.next() * W, b = (20 + 50 * r.next()) * k; g.fill(poly([(x, 0), (x + b, 0), (x + b - 34 * k, H), (x - 60 * k, H)]), with: .linearGradient(Gradient(colors: [Color(hex: 0xE0FFF4, 0.1), .clear]), startPoint: .zero, endPoint: pt(0, H))) }
            var x = 6 * k; while x < W { let hh = H * (0.46 + 0.36 * r.next()), z = (1.9 + 1.3 * r.next()) * k, d = (r.next() - 0.35) * 22 * k, a = 0.22 + 0.3 * r.next(); g.fill(poly([(x - z, H), (x + d - z * 0.86, H - hh + 11 * k), (x + d, H - hh), (x + d + z * 0.86, H - hh + 11 * k), (x + z, H)]), with: .linearGradient(Gradient(colors: [Color(hex: 0xC0A87E, a), Color(hex: 0x4A3A28, a)]), startPoint: pt(0, H - hh), endPoint: pt(0, H))); g.fill(poly([(x + d - z * 0.86, H - hh + 11 * k), (x + d, H - hh), (x + d + z * 0.86, H - hh + 11 * k)]), with: col(0xDCE8EC, a * 1.1)); x += (17 + 30 * r.next()) * k }; shade(0x08202C, 0.55, from: 0.4)
        case .thanglong: // men ngọc rạn
            g.fill(all, with: v([0x9ED0B4, 0x5E9E86, 0x33695E], s)); var p = Path(); for _ in 0..<520 { var q = pt(r.next() * W, r.next() * H), a = r.next() * 6.28; p.move(to: q); for _ in 0..<4 { a += (r.next() - 0.5) * 1.5; q = q + pt(cos(a), sin(a)) * ((5 + 12 * r.next()) * k); p.addLine(to: q) } }; g.stroke(p, with: col(0x1E4A40, 0.17), lineWidth: 0.6 * k)
            var x = 30 * k, n = 0; while x < W { let d = n % 2 == 0 ? 1.0 : -1, Y = H * 0.5; var q = Path(); q.move(to: pt(x - 38 * k, Y - d * 9 * k)); q.addQuadCurve(to: pt(x, Y), control: pt(x - 19 * k, Y - d * 27 * k)); q.addQuadCurve(to: pt(x + 38 * k, Y + d * 9 * k), control: pt(x + 19 * k, Y + d * 27 * k)); g.stroke(q, with: col(0xE8FFF0, 0.2), lineWidth: 1.3 * k); for a in stride(from: -1.2, through: 1.2, by: 0.4) { g.scoped { l in l.translateBy(x: x, y: Y + d * 6 * k); l.rotate(by: .radians(a)); l.scaleBy(x: k, y: k); l.stroke(SVG.path("M0 0 C-3.6 -4 -3 -9 0 -13 C3 -9 3.6 -4 0 0 Z"), with: col(0xE8FFF0, 0.26), lineWidth: 0.9) } }; x += 76 * k; n += 1 }; shade(0x143E38, 0.6)
        case .champa: // gạch nung, gờ hoa văn
            g.fill(all, with: v([0xC4683E, 0x964428, 0x5A2618], s)); let rh = 7.6 * k; var y = 0.0, n = 0; while y < H { var x = -(n % 2 == 0 ? 0 : 11) * k; while x < W { let u = r.next(); g.fill(box(x + 0.6 * k, y + 0.6 * k, 20.8 * k, rh - 1.2 * k), with: col(u < 0.4 ? 0xF0A070 : 0x3E160C, 0.06 + 0.16 * r.next())); x += 22 * k }; g.fill(box(0, y, W, 0.8 * k), with: col(0x3A140A, 0.34)); y += rh; n += 1 }
            var x = 12 * k; while x < W { for (Y, d) in [(5.4, 1.0), (H / k - 5.4, -1)] { g.scoped { l in l.translateBy(x: x, y: Y * k); l.scaleBy(x: k, y: k * d); l.stroke(SVG.path("M-9 3 C-6 -4 -1 -4 0 2 C1 -4 6 -4 9 3 M-3 3 C-2 0 2 0 3 3"), with: col(0xFFD09A, 0.4), lineWidth: 1) } }; x += 18 * k }; shade(0x2E100A, 0.55)
        case .quangtrung: g.fill(all, with: v([0x8E2A26, 0x561A28, 0x260E1E], s)); g.drawLayer { g in g.addFilter(.blur(radius: 12 * k)); for i in 0..<46 { let x = r.next() * W, z = (30 + 60 * r.next()) * k; g.fill(oval(x, H * (0.2 + 0.7 * r.next()), z, z * 0.26), with: .color(Color(hex: i % 3 != 0 ? 0xFF7A3A : 0x14060F, 0.2))) } }; for i in 0..<130 { let x = r.next() * W, Y = r.next() * H; if i % 2 == 0 { g.fill(oval(x, Y, (0.5 + r.next()) * k, (0.5 + r.next()) * k), with: col(0xFFC04A, 0.55)) } else { g.scoped { l in l.translateBy(x: x, y: Y); l.rotate(by: .radians(r.next() * 6)); l.scaleBy(x: k * 0.62, y: k * 0.62); l.fill(SVG.path("M0 6 C-4.6 2 -4.4 -3.4 0 -6 C4.4 -3.4 4.6 2 0 6 Z"), with: col(0xF58AB0, 0.45)) } } }; shade(0x14060F, 0.5)
        case .trieunguyen: // gấm hoàng triều viền sơn son, thuỷ ba ở chân
            g.fill(all, with: v([0xF6CC5A, 0xEBB440, 0xD8982C], s)); var n = 0, y = 12 * k; while y < H { var x = (n % 2 == 0 ? 10 : 32) * k; while x < W { cloud(x, y, 0.92 * k, 0xB4701A, 0.26); x += 44 * k }; y += 13 * k; n += 1 }
            let wb: [UInt32] = [0x2E6EA0, 0xF6F0DC, 0xD8402E, 0x2E8A66, 0xF2C94C]; var x = 0.0, i = 0; while x < W { for (q, R) in [6.4, 5, 3.6, 2.2].enumerated() { g.fill(Path { $0.addArc(center: pt(x, H - 1 * k), radius: R * k, startAngle: .degrees(180), endAngle: .degrees(360), clockwise: false) }, with: col(wb[(q + i) % 5], 0.8)) }; x += 9.4 * k; i += 1 }; g.fill(box(0, 0, W, 3.6 * k), with: col(0xA8241C)); g.fill(box(0, 3.6 * k, W, 0.9 * k), with: col(0xFFE9A0)); g.fill(box(0, H - 1.6 * k, W, 1.6 * k), with: col(0xA8241C))
        default: break
        }
    }
}
