import AppKit
import SwiftUI

// Mảnh hình cho Cyberpunk, Đế chế, Thảo nguyên, Khủng long, Không gian.

extension Art {
    /// Thú và vật Fluent Emoji: khung vuông cạnh 40, chân ở y = 0.
    static let castFrame = CGRect(x: -22, y: -44, width: 44, height: 48)
    static func cast(_ i: Ink, _ n: String, hue: Double = 0) { i.cast(n, 40, foot: 2.4, hue: hue) }

    // MARK: Cyberpunk

    static let megaFrame = CGRect(x: -22, y: -64, width: 44, height: 66)
    static let neon: [UInt32] = [0xFCEE0A, 0x00F0FF, 0xFF2A6D, 0xB967FF, 0x05FFA1]
    /// Toà nhà bê tông tối, ống dẫn, bảng hiệu neon.
    static func mega(_ i: Ink, _ n: Int) {
        let H = [58.0, 44, 52, 38, 60, 47][n % 6], W = [24.0, 32, 20, 36, 28, 26][n % 6], a = neon[n % 5], b = neon[(n + 1) % 5], x0 = -W / 2
        let p: Path = switch n % 3 {
        case 0: SVG.path("M\(x0) 1 L\(x0) \(-H * 0.72) L\(x0 + 5) \(-H) L\(-x0 - 3) \(-H) L\(-x0) \(-H * 0.86) L\(-x0) 1 Z")
        case 1: SVG.path("M\(x0) 1 L\(x0) \(-H * 0.6) L\(x0 + 7) \(-H * 0.6) L\(x0 + 7) \(-H) L\(-x0) \(-H) L\(-x0) 1 Z")
        default: SVG.path("M\(x0) 1 L\(x0) \(-H) L\(-x0) \(-H * 0.88) L\(-x0) 1 Z") }
        i.v(p, [0x3A3560, 0x1C1838, 0x0E0B20]); i.clip(p) {
            i.v(i.r(-x0 - W * 0.3, -H, W * 0.3, H + 1), [0x0A0818, 0x0A0818], [0.55, 0.3]); var y = -H + 3.0, r = 0
            while y < 0 { i.f(i.r(x0, y + 2.1, W, 0.5), 0x07060F, 0.6); var x = x0 + 1.6, q = 0; while x < -x0 - 1.4 { let z = hash(q + r * 19, n + 200); if z < 0.52 { i.f(i.r(x, y, 1.5, 1.4), z < 0.1 ? a : z < 0.2 ? b : z < 0.38 ? 0xFFC98A : 0x7C8CFF, z < 0.2 ? 1 : 0.75) }; x += 2.3; q += 1 }; y += 2.9; r += 1 }
            for q in 0..<3 { let x = x0 + W * hash(q, n + 7); i.l(x, -H * (0.4 + 0.5 * hash(q, n + 8)), x, 1, 0x4C4678, 0.9); i.l(x + 0.5, -H * 0.4, x + 0.5, 1, 0x07060F, 0.4) } }
        i.s(p, 0x6E64B0, 0.4, 0.7); i.c.setShadow(offset: .zero, blur: 7, color: CGColor(srgbRed: Double(a >> 16 & 255) / 255, green: Double(a >> 8 & 255) / 255, blue: Double(a & 255) / 255, alpha: 1))
        i.l(x0, -H * 0.58, x0, 0, a, 0.8); i.l(-x0, -H * 0.5, -x0, -4, b, 0.7)
        // Bảng dọc
        let t = ["PHỞ", "NET", "BAR", "CHIP", "MÌ", "24H"][n % 6], sx = -x0 - 6.4, sy = -H * 0.8; i.f(i.r(sx, sy, 6.2, Double(t.count) * 5.4 + 2, 0.8), 0x0A0818); i.s(i.r(sx, sy, 6.2, Double(t.count) * 5.4 + 2, 0.8), a, 0.7); for (j, ch) in t.enumerated() { i.text(String(ch), sx + 3.1, sy + 3.6 + Double(j) * 5.4, 5.2, a, .heavy) }
        if n % 2 == 0 { i.f(i.r(x0 + 2, -H * 0.42, W * 0.52, 8.6, 0.5), b, 0.92); i.c.setShadow(offset: .zero, blur: 0); for q in 0..<4 { i.f(i.r(x0 + 3, -H * 0.42 + 1.2 + Double(q) * 1.8, W * 0.52 * (0.35 + 0.5 * hash(q, n)), 0.9), 0x0A0818, 0.85) } } else { i.s(oval(x0 + 7, -H * 0.36, 3.6, 3.6), b, 0.9); i.f(poly([(x0 + 5.8, -H * 0.36 - 1.8), (x0 + 9, -H * 0.36), (x0 + 5.8, -H * 0.36 + 1.8)]), b) }
        i.c.setShadow(offset: .zero, blur: 0); i.l(2, -H, 2, -H - 5, 0x6E64B0, 0.6); i.l(4, -H, 4, -H - 3, 0x6E64B0, 0.5); i.f(oval(2, -H - 5, 0.8, 0.8), 0xFF2A6D); i.f(i.r(-4, -H - 2, 4, 2.2), 0x2A2550)
    }
    static let stallFrame = CGRect(x: -24, y: -32, width: 48, height: 34)
    /// Quầy mì đêm dưới gầm cao tốc.
    static func stall(_ i: Ink) {
        i.v(i.r(-19, -23, 38, 24, 1), [0x2A2550, 0x14102A]); i.v(i.r(-17, -19, 34, 9.6), [0xFFD48A, 0xE07A3A]); for j in 0..<9 { i.f(i.r(-16 + Double(j) * 3.6, -18, 2, 2.6, 0.4), [0xD8474A, 0xF7F3EE, 0x3E8F8A][j % 3]) }; i.l(-17, -15, 17, -15, 0x7A3A20, 0.7)
        i.f(oval(-4, -12, 2.2, 3), 0xF7F3EE); i.f(oval(-4, -15.6, 1.6, 1.7), 0xD9A67E); i.f(i.r(-6, -18.4, 4, 2, 0.6), 0xFF2A6D); i.v(i.r(4, -13, 6, 3.6, 0.6), [0xC4CAD4, 0x6A7284]); i.v(i.r(-20, -10, 40, 3, 0.5), [0x4C4678, 0x2A2550]); i.f(i.r(-19, -7, 38, 8), 0x1C1838)
        i.v("M-23 -20 L-20 -25.6 L20 -25.6 L23 -20 Z", [0xFF2A6D, 0x8E1245]); for j in 0..<6 { i.f(poly([(-19 + Double(j) * 7, -25.6), (-15.6 + Double(j) * 7, -25.6), (-15.4 + Double(j) * 7.4 - 2, -20), (-19.6 + Double(j) * 7.4 - 2, -20)]), 0x0A0818, 0.35) }
        i.f(i.r(-13, -31, 26, 5.6, 1), 0x0A0818); i.s(i.r(-13, -31, 26, 5.6, 1), 0x00F0FF, 0.7); i.text("PHỞ ĐÊM", 0, -28.2, 4.4, 0xFCEE0A, .heavy)
        for (x, c) in [(-13.0, UInt32(0x00F0FF)), (0, 0xFCEE0A), (12, 0xB967FF)] { i.l(x, -4, x, 0, 0x6A7284, 0.8); i.f(oval(x, -4.4, 2.2, 0.8), 0x9AA2B8); i.v(ribbon([(pt(x, -5), 1.8), (pt(x + 0.4, -11), 2.2), (pt(x + 0.6, -13), 1.2)]), [0x2E2A4E, 0x100D22]); i.f(oval(x + 0.6, -15.4, 1.7, 1.9), 0x3A2A3A); i.s(Path { $0.move(to: pt(x - 1, -16.6)); $0.addLine(to: pt(x + 2.2, -16.2)) }, c, 0.7); i.l(x - 1.6, -11.6, x - 1.4, -6, c, 0.4) }
    }
    static let motoFrame = CGRect(x: -24, y: -26, width: 50, height: 28)
    /// Mô tô đầu thấp, tay lái đội mũ kín.
    static func moto(_ i: Ink, _ c: UInt32) {
        for x in [-14.0, 14] { i.f(oval(x, -5.8, 5.8, 5.8), 0x0A0912); i.s(oval(x, -5.8, 4.4, 4.4), c, 1); i.s(oval(x, -5.8, 2.6, 2.6), 0x4C4678, 0.8); i.f(oval(x, -5.8, 1, 1), 0xC4CAD4) }
        i.v("M-19 -10 C-12 -15 -4 -13 0 -14 C6 -18.4 13 -17.6 17 -13 L20 -9 L10 -9.4 L6 -4 L-8 -3.6 L-10 -8 Z", [0x3A3560, 0x14102A]); i.s("M-19 -10 C-12 -15 -4 -13 0 -14 C6 -18.4 13 -17.6 17 -13 L20 -9", c, 0.8); i.f("M2 -13 L12 -14.6 L9 -10 L1 -9 Z", c); i.l(-7, -6, 5, -6.4, 0x00F0FF, 0.6)
        i.v(ribbon([(pt(-6, -13.6), 2.6), (pt(-3, -17.6), 2.8), (pt(2, -20.4), 2.2)]), [0x2E3352, 0x14152A]); i.f(ribbon([(pt(-6, -12.6), 1.9), (pt(0, -10.6), 1.7), (pt(-1.6, -5.4), 1.2)]), 0x14152A); i.f(ribbon([(pt(1, -19.6), 1.4), (pt(6, -16.4), 1.1), (pt(9.4, -16.4), 0.9)]), 0x2E3352); i.s("M-5.4 -16 C-3 -19.4 0 -21 2 -21.4", c, 0.6)
        i.v(oval(4.6, -22.4, 3.1, 3), [0x4C4678, 0x14102A]); i.f("M4.4 -24 L7.6 -23 L7.2 -21 L4.8 -21.4 Z", c); i.f(oval(20.4, -10.6, 1, 0.8), 0xFFFFFF); i.f(oval(-19.6, -10.4, 0.9, 0.7), 0xFF2A3A)
    }
    static let avFrame = CGRect(x: -20, y: -11, width: 40, height: 20)
    /// Xe bay.
    static func flyer(_ i: Ink, _ c: UInt32) {
        i.v("M-17 0 L-14 -4.6 L-4 -6 L1 -9 L9 -8.4 L14 -3.6 L18 -1.4 L17.4 2.4 L10 4 L-13 4 Z", [0x5A5490, 0x2A2550, 0x100D22]); i.v("M1.6 -8 L8.4 -7.6 L12.6 -3.8 L-1.4 -4.4 Z", [0x9AF4FF, 0x2A6E9A]); i.f("M-16 0.4 L17 -0.6 L17.2 0.7 L-15.4 1.7 Z", c); i.f(i.r(-12, 3.4, 7, 2.4, 0.8), 0x100D22); i.f(i.r(6, 3.4, 6, 2.4, 0.8), 0x100D22); i.f(i.r(-11, 5.4, 5, 0.9), 0x00F0FF); i.f(i.r(6.8, 5.4, 4.4, 0.9), 0x00F0FF); i.f("M-17 0 L-19.4 -5.4 L-15 -4.4 Z", 0x3A3560); i.f(oval(17.4, 0.6, 1, 1), 0xFFFFFF); i.f(oval(-16.8, 1, 0.9, 0.9), 0xFF2A3A)
    }
    static let punkFrame = CGRect(x: -9, y: -30, width: 20, height: 32)
    static func punk(_ i: Ink, _ n: Int, _ st: Double) {
        let c = neon[n % 5]; person(i, [0x2E2A4E, 0x3A2A3A, 0x24344A][n % 3], 0x14102A, step: st, skin: 0xC98F70); i.l(-2.8, -17, -2.6, -11, c, 0.6); i.l(2.8, -17, 2.6, -11, c, 0.6)
        if n % 3 == 0 { for j in 0..<5 { i.f(poly([(-2 + Double(j) * 0.9, -25), (-1.3 + Double(j) * 0.9, -28.6 + abs(Double(j) - 2) * 0.5), (-0.7 + Double(j) * 0.9, -25)]), 0xFF2A6D) } } else if n % 3 == 1 { i.f("M-3.2 -21 C-4 -27.4 4 -27.4 3.2 -21 L2.2 -22.6 L-2.2 -22.6 Z", 0x3A3560) } else { i.f(oval(0, -25, 2.8, 1.6), 0x05FFA1) }; i.l(0.2, -22.9, 2.8, -22.8, 0x00F0FF, 0.8)
    }

    // MARK: Đế chế

    static let hallFrame = CGRect(x: -52, y: -54, width: 104, height: 56)
    static func stones(_ i: Ink, _ p: Path, _ cs: [UInt32], _ s: Int) {
        let b = p.boundingRect; i.v(p, cs); i.clip(p) { var y = b.minY, r = 0; while y < b.maxY { var x = b.minX - 3 + (r % 2 == 0 ? 0 : 2); var q = 0; while x < b.maxX { let W = 3 + 2.4 * hash(q, r + s); let z = hash(q + 3, r * 7 + s); i.f(i.r(x + 0.15, y + 0.15, W - 0.3, 2.3, 0.5), z < 0.4 ? 0xFFF4DA : 0x4A3E30, z < 0.4 ? 0.16 : 0.13); x += W; q += 1 }; i.l(b.minX, y, b.maxX, y, 0x3E3428, 0.3, 0.45); y += 2.6; r += 1 } }
    }
    static func crenel(_ i: Ink, _ x: Double, _ y: Double, _ w: Double, _ c: UInt32) { let n = max(2, Int(w / 3.4)), q = w / (Double(n) * 2 - 1); for j in 0..<n { i.f(i.r(x + Double(j) * 2 * q, y - 2.6, q, 2.8), c) }; i.f(i.r(x, y - 0.6, w, 1.2), c) }
    /// Nhà chính: tường đá, khung gỗ, mái ngói, tháp canh hai bên.
    static func townHall(_ i: Ink, _ team: UInt32) {
        let st: [UInt32] = [0xD8C8A8, 0x9A8766]
        for d in [-1.0, 1] { i.at(d * 34, 0) { stones(i, i.r(-8.4, -32, 16.8, 33), st, 3 + Int(d)); i.v("M-10 -31 L-10 -35 L10 -35 L10 -31 L8.4 -29 L-8.4 -29 Z", [0xE8DABC, 0xA8946E]); crenel(i, -10, -35, 20, 0xE8DABC); i.arch(-1.8, -19, 3.6, 6.4, 0x2A2018, frame: 0xF0E4C8); i.v("M-9 -37 L0 -48 L9 -37 Z", [0x4A78B8, 0x22406E]); for r in 1..<5 { i.l(-9 + Double(r) * 1.8, -37 - Double(r) * 2.2, 9 - Double(r) * 1.8, -37 - Double(r) * 2.2, 0x16294A, 0.35, 0.6) }; i.l(0, -48, 0, -53, 0x5A4630, 0.7) } }
        stones(i, i.r(-26, -14, 52, 15), st, 11); i.v(i.r(-26, -24, 52, 10.4), [0xF6E8C8, 0xD4BE92]); for j in 0...8 { i.f(i.r(-26 + Double(j) * 6.35, -24, 1.2, 10.4), 0x6E4A2C) }; for j in [0, 2, 5, 7] { i.l(-25 + Double(j) * 6.35, -14, -20 + Double(j) * 6.35, -23.6, 0x6E4A2C, 0.9) }; i.f(i.r(-27, -14.6, 54, 1.6), 0x6E4A2C); for x in [-12.0, 0.8, 13.4] { i.f(i.r(x - 1.6, -21.4, 3.4, 4.6, 0.4), 0xFFD27A); i.s(i.r(x - 1.6, -21.4, 3.4, 4.6, 0.4), 0x4A3020, 0.5) }
        let r = SVG.path("M-30 -23.4 L-21 -40 L21 -40 L30 -23.4 Z"); i.v(r, [0x4A78B8, 0x22406E]); i.clip(r) { for q in 0..<9 { let y = -38.6 + Double(q) * 1.9; i.l(-31, y, 31, y, 0x16294A, 0.4, 0.6); for z in 0..<22 { i.l(-31 + Double(z) * 2.9 + (q % 2 == 0 ? 0 : 1.4), y, -31 + Double(z) * 2.9 + (q % 2 == 0 ? 0 : 1.4), y + 1.9, 0x16294A, 0.3, 0.5) } } }; i.f(i.r(-22, -41, 44, 1.6, 0.5), 0xD9A94E)
        i.v("M-10 -14 L-10 -26 L0 -36 L10 -26 L10 -14 Z", [0xF6E8C8, 0xD4BE92]); i.s("M-11.6 -25 L0 -37 L11.6 -25", 0x6E4A2C, 1.8); i.f(oval(0, -26, 3.4, 3.4), team); i.s(oval(0, -26, 3.4, 3.4), 0xD9A94E, 0.8); i.star(0, -26, 2, 0xFFE9A8)
        i.arch(-6, 1, 12, 13.6, 0x4A3020, frame: 0xF0E4C8); for x in [-3.6, -1.2, 1.2, 3.6] { i.l(x, 0, x, -10, 0x7A5434, 0.7) }; i.l(-5, -4, 5, -4, 0x2A2018, 0.7); for x in [-15.0, 13] { i.f(i.r(x - 1.6, -12, 5, 8.6), team); i.f(poly([(x - 1.6, -3.4), (x + 3.4, -3.4), (x + 0.9, -1.4)]), team); i.f(oval(x + 0.9, -8, 1.3, 1.3), 0xD9A94E) }
    }
    static let mineFrame = CGRect(x: -20, y: -18, width: 40, height: 20)
    static func mine(_ i: Ink, gold: Bool) {
        for (n, q) in [(-10.0, 9.0, 8.0), (6, 11, 10), (-1, 13, 12.6), (13, 7, 5.6)].enumerated() { let p = SVG.path("M\(q.0 - q.1 * 0.6) 1 L\(q.0 - q.1 * 0.5) \(-q.2 * 0.55) L\(q.0 - q.1 * 0.1) \(-q.2) L\(q.0 + q.1 * 0.35) \(-q.2 * 0.75) L\(q.0 + q.1 * 0.6) 1 Z"); i.v(p, gold ? [0xD8C49A, 0x8A7448] : [0xD8D4CC, 0x86807A]); i.f(poly([(q.0 - q.1 * 0.1, -q.2), (q.0 + q.1 * 0.35, -q.2 * 0.75), (q.0 + q.1 * 0.1, -q.2 * 0.3)]), 0xFFFFFF, 0.25); i.s(p, 0x4A3E30, 0.4, 0.7)
            for j in 0..<7 { let x = q.0 + (hash(j, n) - 0.5) * q.1 * 0.8, y = -q.2 * 0.7 * hash(j, n + 4); if gold { i.f(poly([(x - 1.2, y), (x, y - 1.6), (x + 1.2, y), (x, y + 0.9)]), 0xFFD23A); i.f(poly([(x - 1.2, y), (x, y - 1.6), (x, y + 0.2)]), 0xFFF3B0) } else { i.l(x, y, x + 1.6, y - 0.6, 0x5E5850, 0.4) } } }
    }
    static let workerFrame = CGRect(x: -12, y: -32, width: 28, height: 34)
    /// Dân làng vung cuốc, a là góc vung.
    static func worker(_ i: Ink, _ a: Double, _ shirt: UInt32) {
        person(i, shirt, 0x6E4A2C, step: 0.8, skin: 0xD9A07A); i.f(oval(0, -24.2, 2.7, 1.7), 0x5A3420); i.f(i.r(-3.2, -11.4, 6.4, 1.2), 0x3A2418)
        i.at(1.4, -16, rot: a) { i.l(0, 0, 11, -1.6, 0x8A6238, 1.1); i.s("M10 -6 Q12.6 -2 11 2.6", 0x9AA4AE, 1.3); i.f(ribbon([(pt(0, 0), 1.2), (pt(3, 0), 1), (pt(5.4, -0.6), 0.8)]), 0xD9A07A) }
    }
    static let catFrame = CGRect(x: -26, y: -22, width: 52, height: 24)
    static func catapult(_ i: Ink) {
        i.v(i.r(-20, -8, 38, 3, 0.6), [0xB07E4A, 0x6E4A2C]); i.l(-6, -7, 2, -19, 0x7A5434, 1.8); i.l(10, -7, 2, -19, 0x9A6E40, 1.8); i.f(i.r(-1, -20.4, 6, 2.2, 0.6), 0x5A3A22); for x in [-14.0, 13] { i.f(oval(x, -4.4, 4.8, 4.8), 0x5A3A22); i.f(oval(x, -4.4, 3.6, 3.6), 0xA87844); for a in 0..<4 { let q = dir(Double(a) * .pi / 4) * 3.6; i.l(x - q.x, -4.4 - q.y, x + q.x, -4.4 + q.y, 0x5A3A22, 0.7) }; i.f(oval(x, -4.4, 1.1, 1.1), 0x3A2418) }; i.f(i.r(-20, -6.4, 38, 0.6), 0x3A2418, 0.6)
    }
    static let armFrame = CGRect(x: -20, y: -4, width: 30, height: 8)
    static func arm(_ i: Ink, _ stone: Bool) { i.l(6, 0, -14, 0, 0x8A6238, 1.6); i.l(6, -0.4, -14, -0.4, 0xC89A60, 0.5); i.f("M-18.6 -1.6 C-18 1.6 -13 1.6 -12.6 -1.2 Z", 0x5A3A22); i.f(i.r(4, -1.6, 4, 3.4, 0.6), 0x6A727C); if stone { i.f(oval(-15.6, -2, 2.2, 2), 0x8E8A84); i.f(oval(-16.2, -2.6, 0.9, 0.8), 0xC8C4BC) } }
    static let knightFrame = CGRect(x: -24, y: -50, width: 48, height: 56)
    /// Kỵ sĩ cưỡi ngựa, quay trái như bộ hình gốc.
    static func knight(_ i: Ink, _ team: UInt32) {
        i.l(-15, -13, 5, -45, 0x7A5434, 0); i.cast("horse", 40, foot: 1); i.f("M-7 -26 L8 -26 L9 -15 L6 -17 L3 -14.6 L0 -17 L-3 -14.6 L-7 -17 Z", team); i.s("M-7 -26 L8 -26 L9 -15 L6 -17 L3 -14.6 L0 -17 L-3 -14.6 L-7 -17 Z", 0xF2C94C, 0.6); i.f(ribbon([(pt(1, -26), 2.2), (pt(-2, -21), 1.8), (pt(-1, -16), 1.5)]), 0x8E98A6)
        i.v(ribbon([(pt(1, -25), 3.2), (pt(0.6, -31), 3.6), (pt(0.4, -34), 2.4)]), [0xD8DEE6, 0x7E8896]); i.f(i.r(-2.6, -32, 6, 6, 1), team); i.star(0.4, -29, 1.8, 0xF2C94C); i.v(oval(0, -37.4, 2.9, 3.2), [0xEEF2F6, 0x8E98A6]); i.f(i.r(-3, -38, 3.4, 0.9), 0x1E232B); i.f("M1 -40 C4 -45 8 -43 7.4 -38.6 C6 -41 3.6 -41 1.4 -39.6 Z", 0xE5483A); i.l(4, -26, -22, -36, 0x8A6238, 1.1); i.f(poly([(-22, -37), (-24, -36.8), (-21.6, -35)]), 0xDDE3EA); i.f(oval(3.4, -29, 1.4, 1.4), 0x8E98A6)
    }
    static let warFrame = CGRect(x: -26, y: -60, width: 52, height: 64)
    /// Voi chiến có bành.
    static func warElephant(_ i: Ink, _ team: UInt32) {
        i.cast("elephant", 44, foot: 6); i.f("M-2 -31.4 L16 -31.4 L17 -16 L14 -18 L10.6 -15 L7 -18 L3.6 -15 L-1 -18 Z", team); i.s("M-2 -31.4 L16 -31.4 L17 -16 L14 -18 L10.6 -15 L7 -18 L3.6 -15 L-1 -18 Z", 0xF2C94C, 0.8); i.star(7.4, -24.6, 2.8, 0xF2C94C)
        i.v(i.r(-1, -40, 16, 8.4, 0.8), [0xB07E4A, 0x6E4A2C]); for j in 0..<6 { i.l(0.4 + Double(j) * 2.8, -40, 0.4 + Double(j) * 2.8, -31.6, 0x3A2418, 0.4) }; crenel(i, -1.6, -40, 17.2, 0x8A5E36); for (x, c) in [(3.0, UInt32(0x8E98A6)), (10, team)] { i.f(ribbon([(pt(x, -41), 2), (pt(x, -45), 2.2), (pt(x, -47), 1.4)]), c); i.f(oval(x, -49.4, 1.7, 1.9), 0xD9A07A); i.v("M\(x - 2.2) -49.6 C\(x - 2) -53 \(x + 2) -53 \(x + 2.2) -49.6 Z", [0xEEF2F6, 0x8E98A6]) }; i.s("M-1.6 -49.6 C-5 -46.6 -5 -42.6 -1.6 -40.2", 0x7A5434, 0.9); i.l(-1.6, -49.6, -1.6, -40.2, 0xF2EDE0, 0.3); i.l(3, -45, -6, -45, 0x8A6238, 0.5)
        i.l(15, -32, 15, -55, 0x5A3A22, 0.8); i.f("M15 -55 L24 -53 L15 -49 Z", team)
    }
    static let castleFrame = CGRect(x: -36, y: -56, width: 72, height: 58)
    static func keep(_ i: Ink) {
        let st: [UInt32] = [0xC8C0B4, 0x7E766C]
        stones(i, i.r(-26, -20, 52, 21), st, 21); crenel(i, -26, -20, 52, 0xD8D0C4); stones(i, i.r(-12, -40, 24, 41), st, 31); crenel(i, -13.4, -40, 26.8, 0xD8D0C4); for x in [-29.0, 29] { stones(i, i.r(x - 6, -30, 12, 31), st, Int(x) + 60); crenel(i, x - 7, -30, 14, 0xD8D0C4); i.arch(x - 1.2, -18, 2.4, 5.6, 0x2A2018) }
        for x in [-7.0, 0, 7] { i.arch(x - 1.3, -28, 2.6, 6, 0xFFC86A, frame: 0x4A4238) }; i.arch(-5, 1, 10, 13, 0x2A2018, frame: 0xD8D0C4); for x in stride(from: -4.0, to: 5, by: 1.8) { i.l(x, 0, x, -10.6, 0x5A5248, 0.6) }; for y in stride(from: -9.0, to: 0, by: 2) { i.l(-4.6, y, 4.6, y, 0x5A5248, 0.6) }; i.l(0, -42, 0, -55, 0x5A3A22, 0.9)
        for j in 0..<6 { bush(i, -24 + Double(j) * 9.6, 0.4, 1.7, 90 + j) }
    }

    // MARK: Thảo nguyên

    static let acaciaFrame = CGRect(x: -34, y: -52, width: 68, height: 54)
    static func acacia(_ i: Ink, _ s: Int) {
        let L = (hash(s, 3) - 0.5) * 8, tr: [UInt32] = [0x6E4226, 0x3A2014]; i.v(ribbon([(pt(0, 1), 2.3), (pt(L * 0.4, -14), 1.7), (pt(L, -24), 1.4)]), tr); for (x, y) in [(-18.0, -37.0), (-8, -40), (6, -41), (17, -37)] { i.v(ribbon([(pt(L, -23), 1.2), (pt(L + x * 0.5, -31), 0.9), (pt(L + x, y), 0.5)]), tr) }
        for (n, q) in [(-15.0, -36.0, 15.0), (13, -36.6, 16), (-2, -40.6, 19), (4, -44, 12)].enumerated() { i.f(oval(L + q.0, q.1 + 1, q.2, 3.4), 0x4E4A1E); for j in 0..<46 { let a = hash(j, s * 9 + n) * 2 * .pi, d = sqrt(hash(j, s * 9 + n + 40)), x = L + q.0 + cos(a) * d * q.2, y = q.1 + sin(a) * d * 3.6; i.f(oval(x, y, 1.7 + hash(j, 2), 1.1), y < q.1 - 0.8 ? 0xB4A046 : y < q.1 + 1 ? 0x7E7A2E : 0x565222) } }
    }
    static let baobabFrame = CGRect(x: -26, y: -50, width: 52, height: 52)
    static func baobab(_ i: Ink) {
        let c: [UInt32] = [0xB4805A, 0x6E4430]; i.v("M-9 1 C-7 -8 -8 -20 -6.4 -30 L6.4 -30 C8 -20 7 -8 9 1 Z", c); for x in [-4.0, -1, 2.4, 5] { i.s("M\(x) 0 C\(x + 0.8) -10 \(x - 0.8) -20 \(x) -29", 0x54301E, 0.4, 0.7) }
        for (x, y) in [(-19.0, -39.0), (-11, -44), (-3, -46), (6, -46), (13, -43), (20, -38)] { i.v(ribbon([(pt(x * 0.22, -28), 2), (pt(x * 0.6, -35), 1.2), (pt(x, y), 0.4)]), c); for j in 0..<9 { let a = hash(j, Int(x) + 40) * 2 * .pi, d = 4.4 * sqrt(hash(j, Int(x) + 41)); i.f(oval(x + cos(a) * d, y - 0.6 + sin(a) * d * 0.55, 1.7, 1.2), [0x7E8A34, 0x5C6A28, 0xA8AC4A][j % 3]) } }
    }
    static let moundFrame = CGRect(x: -10, y: -14, width: 20, height: 16)
    static func mound(_ i: Ink) { i.v("M-8 1 C-6 -6 -4 -5 -3 -11 C-2 -14 0.6 -13 1 -9 C2.4 -10.4 4 -9 4 -5 C6 -4 7 -2 8 1 Z", [0xD08A52, 0x7E4628]); for j in 0..<6 { i.f(oval(-4 + 8 * hash(j, 1), -7 * hash(j, 2), 0.5, 0.7), 0x4A2616) } }

    // MARK: Khủng long

    static let volcanoFrame = CGRect(x: -90, y: -54, width: 180, height: 56)
    static func volcano(_ i: Ink) {
        let p = SVG.path("M-88 1 C-52 -5 -30 -28 -14 -48 L-7 -45 L0 -47 L8 -45.4 L14 -48 C30 -28 52 -5 88 1 Z"); i.v(p, [0x8E5A5E, 0x54404E, 0x3E4A48]); i.clip(p) { for j in 0..<30 { let x = -60 + 120 * hash(j, 1), y = -46 * (1 - abs(x) / 70) * hash(j, 2); i.l(x, y, x + (x > 0 ? 5 : -5), y + 7, j % 2 == 0 ? 0x2E2430 : 0xB47E78, 0.7, 0.35) }; i.f("M4 -50 C20 -40 30 -20 66 2 L20 2 C16 -16 8 -30 4 -50 Z", 0x2A2030, 0.3)
            for q in ["M-3 -48 C-5 -38 -1 -32 -6 -24 C-10 -17 -6 -10 -14 -2", "M4 -47 C8 -39 6 -32 11 -25 C15 -20 14 -14 20 -8", "M-10 -47 C-15 -40 -17 -34 -23 -28"] { i.s(q, 0xB02A12, 3); i.s(q, 0xFF7A1F, 1.7); i.s(q, 0xFFE07A, 0.6) } }
        i.f(oval(0, -46.6, 12, 1.6), 0xFF7A1F); i.f(oval(0, -46.8, 9, 0.9), 0xFFE07A)
    }
    static let cycadFrame = CGRect(x: -20, y: -44, width: 40, height: 46)
    static func cycad(_ i: Ink, _ H: Double, _ s: Int) {
        i.v(ribbon([(pt(0, 1), 2.4), (pt(0.6, -H * 0.5), 1.9), (pt(0, -H), 1.6)]), [0x9A6E48, 0x54382A]); for j in 0..<Int(H / 2) { let y = -Double(j) * 2; i.s("M-2 \(y) L0 \(y - 1.2) L2 \(y)", 0x3E281C, 0.45) }
        for a in 0..<11 { let u = Double(a) / 10, ang = .pi * (1.12 * u - 0.06), R = 12 + 3 * hash(a, s), e = pt(cos(ang) * R, -H - sin(ang) * R * 0.62 + 5 * abs(cos(ang))), m = pt(cos(ang) * R * 0.5, -H - sin(ang) * R * 0.7 - 2); let c: UInt32 = [0x2F7A48, 0x4A9A54, 0x7CC468][a % 3]; for n in 1...9 { let v = Double(n) / 9, q = lerp(lerp(pt(0, -H), m, v), lerp(m, e, v), v); for d in [-1.0, 1] { i.l(q.x, q.y, q.x + d * 1.4 + cos(ang) * 1.6, q.y + 2.8 * (1 - v * 0.6), c, 0.75) } }; i.s(Path { $0.move(to: pt(0, -H)); $0.addQuadCurve(to: e, control: m) }, 0x9ADC7A, 0.4) }
    }
    static let fernFrame = CGRect(x: -14, y: -16, width: 28, height: 18)
    static func fern(_ i: Ink, _ s: Int) { for a in 0..<7 { let u = Double(a) / 6, x = -11 + 22 * u, e = pt(x, -11 * sin(.pi * (0.15 + 0.7 * u)) + 1), m = pt(x * 0.35, -13); let c: UInt32 = [0x3C8E4C, 0x5FB058, 0x2A6E44][(a + s) % 3]; for n in 1...8 { let v = Double(n) / 8, q = lerp(lerp(pt(0, 1), m, v), lerp(m, e, v), v), z = 2.6 * (1 - v * 0.8); i.l(q.x, q.y, q.x - z, q.y + z * 0.2, c, 0.7); i.l(q.x, q.y, q.x + z, q.y + z * 0.2, c, 0.7) } } }
    static let triFrame = CGRect(x: -26, y: -32, width: 54, height: 34)
    /// Khủng long ba sừng, tô khối bóng mềm cho hợp với bộ thú.
    static func triceratops(_ i: Ink) {
        let b: [UInt32] = [0xF2A65A, 0xE07E48, 0xA8504A], d: [UInt32] = [0xB4584A, 0x7A3448]
        i.v(ribbon([(pt(14, -13), 5), (pt(21, -9), 2.8), (pt(27, -4.6), 0.7)]), b); for x in [-1.0, 13] { i.v(i.r(x, -9, 5.6, 9.6, 2), d) }
        i.v("M-10 -10 C-10 -20 0 -24 8 -22.4 C16 -21 19.6 -15 18.4 -9 C17.6 -5 12 -4 4 -4 C-4 -4 -9.6 -5 -10 -10 Z", b); i.v(oval(3, -6.4, 9, 2.4), [0xFFD9A0, 0xF2B07A]); i.f(oval(4, -19.4, 6, 1.4), 0xFFE0B0, 0.55); for (x, y, r) in [(3.0, -15.0, 1.7), (8.6, -17.4, 1.4), (12.4, -13.4, 1.6), (7, -11.8, 1.1)] { i.f(oval(x, y, r, r * 0.8), 0xC05C48, 0.7) }
        for x in [-6.4, 7.6] { i.v(i.r(x, -9.6, 6.2, 10.2, 2.2), b); for q in 0..<3 { i.f(oval(x + 1.3 + Double(q) * 1.8, 0, 0.8, 0.7), 0xFFF0DC) } }
        i.v("M-8 -8 C-3 -10 -1.4 -18 -5 -25 C-8 -29.6 -14 -29 -16 -24 Z", [0xFFC070, 0xD8644C]); for a in 0..<7 { let q = pt(-9 + 8 * cos(2.0 - Double(a) * 0.42), -17.4 - 10 * sin(2.0 - Double(a) * 0.42)); i.f(oval(q.x, q.y, 1.4, 1.4), 0xFFE9C4) }; i.s("M-5 -11 C-3 -16 -4.4 -22 -8 -26", 0xC05C48, 0.6, 0.7)
        i.v("M-6 -10 C-6 -19 -14 -21.6 -18 -17 C-20.4 -14 -24.6 -12.4 -24.4 -9 C-24.2 -6.4 -20 -5.8 -16 -5.8 C-10 -5.6 -6 -6 -6 -10 Z", b); i.f("M-24.4 -9.4 C-25.6 -7.6 -24.6 -5 -22.6 -4.6 C-21.4 -6.6 -21.6 -8.6 -22 -10.6 Z", 0x7A5A48)
        for (x, y, X, Y) in [(-13.0, -18.6, -21.6, -27.4), (-9.6, -18, -16.6, -28.6)] { i.v(ribbon([(pt(x, y), 1.6), (pt((x + X) / 2 + 0.8, (y + Y) / 2 + 1), 1.1), (pt(X, Y), 0.25)]), [0xFFF9EC, 0xE0C8A0]) }; i.v(ribbon([(pt(-20.6, -12.6), 1.3), (pt(-22, -15), 0.9), (pt(-22.2, -17.6), 0.2)]), [0xFFF9EC, 0xE0C8A0]); i.f(oval(-14, -13, 1.2, 1.6), 0x2A1A24); i.f(oval(-14.4, -13.6, 0.4, 0.5), 0xFFFFFF); i.f(oval(-11, -9.6, 1.6, 0.9), 0xFF9A7A, 0.6); i.s("M-22 -7.4 C-19 -6.8 -16 -7.2 -14.4 -8.4", 0x7A3448, 0.5)
    }
    static let pteroFrame = CGRect(x: -22, y: -18, width: 44, height: 36)
    static func ptero(_ i: Ink, _ ph: Double) {
        let u = sin(ph) * 11; for (d, c) in [(1.0, [UInt32(0x7E4A78), 0x4E2E58]), (-1.0, [0xD88AB4, 0x8E4A84])] { let o = d * 1.4; i.v(SVG.path("M\(-3 + o) -1 C\(-1 + o) \(-3 - u * 0.5) \(4 + o) \(-5 - u) \(13 + o * 2) \(-4 - u * 1.25) C\(10 + o) \(-1 - u * 0.7) \(9 + o) \(1 - u * 0.4) \(9 + o) \(2 - u * 0.3) C\(6 + o) \(0 - u * 0.2) \(4 + o) 2 \(2 + o) 3 Z"), c) }
        i.v(ribbon([(pt(9, 1.6), 0.3), (pt(4, 1), 1.6), (pt(-3, 0), 2.1), (pt(-8, -2), 1.1)]), [0xF2A8C8, 0x9A4E88]); i.v("M-7 -3.8 C-9 -5.8 -12 -4.6 -13 -3 L-21 0 L-12.6 -0.4 C-10 0 -7.6 -1 -7 -2.4 Z", [0xF2A8C8, 0xC0689A]); i.f("M-9 -4.8 L-2 -9 L-6.6 -3 Z", 0xF2B23C); i.f(oval(-10.2, -3, 0.8, 0.9), 0x2A1A24); i.l(-20, -0.2, -12.6, -1.4, 0x7E3A68, 0.4)
    }
    static let nestFrame = CGRect(x: -12, y: -14, width: 24, height: 16)
    static func nest(_ i: Ink) { for (x, c) in [(-4.6, UInt32(0xBFE6D8)), (4.4, 0xF6D9C0), (0, 0xFFF3DC)] { i.v(oval(x, -5, 3.4, 4.6), [0xFFFFFF, c]); for j in 0..<6 { i.f(oval(x - 2 + 4 * hash(j, Int(x) + 9), -8 + 5 * hash(j, Int(x) + 10), 0.6, 0.5), 0x5E9A86, 0.8) } }; for j in 0..<40 { let x = -10 + 20 * hash(j, 3), y = -3.4 + 4 * hash(j, 4); i.l(x - 2, y, x + 2.4, y + 1.6 * (hash(j, 5) - 0.5), [0x9A7040, 0xD0A25C, 0x6E4A2C][j % 3], 0.6) } }

    // MARK: Không gian

    static let astroFrame = CGRect(x: -14, y: -34, width: 30, height: 36)
    static func astronaut(_ i: Ink, _ st: Double = 0, flag: Bool = false) {
        let s: [UInt32] = [0xFFFFFF, 0xC4CEDE], dk: UInt32 = 0x8E9AB4
        i.v(i.r(-8, -21, 6, 11.6, 1.6), [0xB4BED0, 0x6E7A94]); i.v(ribbon([(pt(-1.8, -9), 2.5), (pt(-2.2 + st, -4.6), 2.2), (pt(-2 + st * 1.6, -1), 2.2)]), s); i.v(ribbon([(pt(1.8, -9), 2.5), (pt(2.2 - st, -4.6), 2.2), (pt(2.2 - st * 1.6, -1), 2.2)]), s); for x in [-1.8 + st * 1.6, 2.4 - st * 1.6] { i.v(i.r(x - 2.4, -1.8, 5.4, 2.6, 1), [0x7E8AA4, 0x4A5470]) }
        i.v(i.r(-4.6, -19.6, 9.4, 11.6, 3), s); i.f(i.r(-2.6, -16.4, 5.4, 4, 0.8), 0x4A5470); for (x, c) in [(-1.6, UInt32(0xFF6A5A)), (0.2, 0xFFD15C), (2, 0x5AD0A0)] { i.f(oval(x, -14.4, 0.6, 0.6), c) }; i.l(-4.4, -9.6, 4.6, -9.6, dk, 0.7); i.v(ribbon([(pt(-4, -17.4), 2), (pt(-6.6, -13.6 + st), 1.8), (pt(-6, -10.4 + st), 1.5)]), s); i.v(ribbon(flag ? [(pt(4, -17.4), 2), (pt(7.4, -17), 1.8), (pt(9.4, -20), 1.5)] : [(pt(4, -17.4), 2), (pt(6.8, -14 - st), 1.8), (pt(7, -10.6 - st), 1.5)]), s); i.f(i.r(-6.4, -17, 3, 0.9), 0xFF6A3A)
        i.v(oval(0.4, -25, 6, 6), s); i.v(i.r(-3.2, -28.6, 9, 7, 3.2), [0x3A4E8E, 0x101A3A]); i.s(i.r(-3.2, -28.6, 9, 7, 3.2), 0xF2B84A, 0.7); i.f(oval(3.6, -27, 1.4, 0.8), 0xFFFFFF, 0.85); i.f(oval(-0.6, -23.8, 1.4, 0.6), 0x7EC4FF, 0.5)
        if flag { i.l(9.6, 0, 9.6, -32, 0xD8DEE8, 0.8); i.f(i.r(9.6, -32, 5.6, 3.8), 0xDA251D); i.star(12.4, -30.1, 1.3, 0xFFEB3B) }
    }
    static let landerFrame = CGRect(x: -22, y: -36, width: 44, height: 38)
    static func lander(_ i: Ink) {
        for (x, X) in [(-8.0, -17.0), (8, 17)] { i.l(x, -12, X, -1, 0xC8A24A, 1.3); i.l(x, -7, X, -1, 0x8A6A2A, 0.8); i.v(oval(X, -0.4, 3.4, 1), [0xE8EEF6, 0x7E8AA4]) }; i.v("M-11 -7 L-13 -11 L-11 -17 L11 -17 L13 -11 L11 -7 Z", [0xFFE08A, 0xC08A2A]); i.clip(i.r(-13, -17, 26, 10)) { for j in 0..<24 { let x = -13 + 26 * hash(j, 1), y = -17 + 10 * hash(j, 2); i.f(poly([(x, y), (x + 3, y + 1), (x + 1, y + 3)]), j % 2 == 0 ? 0xFFF3C0 : 0x8E5E1A, 0.5) } }; i.v("M-4 -7 L4 -7 L6 -3 L-6 -3 Z", [0x7E8AA4, 0x3A445E])
        i.v("M-8 -17 L-10 -23 L-6 -29 L6 -29 L10 -23 L8 -17 Z", [0xFFFFFF, 0xA8B4C8]); i.f("M-6 -26 L-1.4 -26 L-2.4 -22 L-7 -22 Z", 0x1E2C54); i.f("M6 -26 L1.4 -26 L2.4 -22 L7 -22 Z", 0x1E2C54); i.l(-5, -25.4, -4, -22.6, 0xFFFFFF, 0.5, 0.6); i.f(i.r(-2, -20.6, 4, 3.6, 0.4), 0x7E8AA4); i.l(4, -29, 6, -34, 0xB4BED0, 0.6); i.s("M3.6 -34.6 Q6.4 -31.6 9 -34.4", 0xE8EEF6, 0.9); i.f(i.r(-6, -30.4, 4, 1.6), 0x7E8AA4)
    }
    static let domeFrame = CGRect(x: -34, y: -26, width: 68, height: 28)
    static func dome(_ i: Ink) {
        i.v(i.r(-6, -7, 30, 8, 2), [0xD8E0EC, 0x7E8AA4]); for (x, r) in [(-14.0, 17.0), (22, 11)] { let p = Path { $0.addArc(center: pt(x, 0), radius: r, startAngle: .degrees(180), endAngle: .degrees(360), clockwise: false); $0.closeSubpath() }; i.v(p, [0xBFF0FF, 0x5A9AC8, 0x2A5080], [0.85, 0.8, 0.9]); i.clip(p) { i.f(i.r(x - r, -3.4, r * 2, 4), 0x2A5A44); for j in 0..<Int(r) { bush(i, x - r * 0.8 + Double(j) * 1.7, -2.4, 1.9 + 2 * hash(j, 3), 60 + j, [0x2F7A48, 0x4A9A54, 0x8AD070]) }; i.f(oval(x - r * 0.4, -r * 0.62, r * 0.4, r * 0.16), 0xFFFFFF, 0.5) }; for a in [30.0, 60, 90, 120, 150] { let q = dir(a * .pi / 180) * r; i.l(x, 0, x + q.x, -abs(q.y), 0xF2F8FF, 0.45, 0.8) }; i.s(p, 0xF2F8FF, 0.9) }
        i.v(i.r(-32, -2, 66, 3, 1), [0xE8EEF6, 0x7E8AA4]); i.f(i.r(3, -6, 6, 7, 1), 0x3A445E); i.f(i.r(4, -5, 4, 3, 0.6), 0xFFE0A0)
    }
    static let roverFrame = CGRect(x: -16, y: -20, width: 34, height: 22)
    static func rover(_ i: Ink) { for x in [-9.0, 0, 9] { i.f(oval(x, -3, 3, 3), 0x3A445E); i.s(oval(x, -3, 1.9, 1.9), 0xB4BED0, 0.7) }; i.v(i.r(-12, -10, 24, 4.6, 1.4), [0xFFFFFF, 0x9AA6BE]); i.f(i.r(-12, -7.4, 24, 1), 0xFF7A3A); i.v("M-13 -13 L5 -13 L7 -11 L-11 -11 Z", [0x3A5AA8, 0x1A2A5E]); for j in 0..<6 { i.l(-11 + Double(j) * 3, -13, -9.6 + Double(j) * 3, -11, 0x8EB4FF, 0.3) }; i.l(8, -10, 8, -17, 0xB4BED0, 0.9); i.f(i.r(5.6, -19.4, 6, 3, 0.8), 0xE8EEF6); i.f(oval(10.4, -18, 1, 1), 0x1E2C54); i.l(12, -8, 16, -4, 0xB4BED0, 0.8) }
    static let worldFrame = CGRect(x: -26, y: -26, width: 52, height: 52)
    /// Hành tinh: 0 xanh có mây, 1 đỏ cam nhiều dải, 2 băng tím.
    static func world(_ i: Ink, _ n: Int) {
        let c = oval(0, 0, 22, 22); i.v(c, [[0x5AC0F0, 0x2A6EC0, 0x142A6A], [0xFFD9A0, 0xE0844A, 0x7A2E3A], [0xE4C8FF, 0x9A7AE0, 0x3A2A7A]][n]); i.clip(c) {
            switch n { case 0: for (j, q) in ["M-20 -8 C-14 -16 -4 -14 -3 -8 C-2 -3 -10 -4 -10 2 C-10 8 -16 6 -20 2 Z", "M2 -2 C8 -8 18 -4 20 2 C20 8 14 8 12 13 C8 16 4 10 5 6 C2 4 0 2 2 -2 Z", "M-8 12 C-4 10 2 14 0 20 L-8 20 Z", "M4 -18 C10 -18 14 -14 10 -12 C6 -11 2 -14 4 -18 Z"].enumerated() { i.f(q, j % 2 == 0 ? 0x6CC46A : 0x86D07A) }; for (x, y, w) in [(-10.0, -12.0, 9.0), (6, -9, 8), (-4, 5, 11), (10, 11, 7)] { i.f(oval(x, y, w, 1.5), 0xFFFFFF, 0.75); i.f(oval(x + 3, y - 1.4, w * 0.6, 1.3), 0xFFFFFF, 0.6) }
            case 1: for j in 0..<11 { let y = -20 + Double(j) * 4; i.s("M-24 \(y) C-10 \(y + 2) 8 \(y - 2) 24 \(y + 1)", j % 3 == 0 ? 0xFFF0D0 : j % 3 == 1 ? 0xB4502E : 0xF2A060, 1.2 + 1.6 * hash(j, 3), 0.6) }; i.f(oval(7, 6, 5, 2.8), 0xC0402A); i.s(oval(7, 6, 6.2, 3.8), 0xFFE0B0, 0.5)
            default: for j in 0..<9 { let x = -16 + 32 * hash(j, 1), y = -16 + 32 * hash(j, 2), r = 1.6 + 3.4 * hash(j, 3); i.f(oval(x, y, r, r * 0.9), 0x6A4EB8, 0.6); i.f(oval(x - 0.4, y - 0.5, r * 0.8, r * 0.7), 0xB49AF0, 0.7) } }
            i.f(Path { p in p.addRect(CGRect(x: -26, y: -26, width: 52, height: 52)); p.addArc(center: CGPoint(x: -7, y: -7), radius: 24, startAngle: .zero, endAngle: .degrees(360), clockwise: true) }, 0x060818, 0.45) }; i.glow(-8, -9, 12, 0xFFFFFF, 0.3)
    }
}
