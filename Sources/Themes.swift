import SwiftUI

extension Color {
    init(hex: UInt32, _ a: Double = 1) {
        self.init(.sRGB, red: Double(hex >> 16 & 255) / 255, green: Double(hex >> 8 & 255) / 255, blue: Double(hex & 255) / 255, opacity: a)
    }
}

/// Màu nước theo giờ, nội suy giữa các mốc trong ngày.
enum River {
    private static let stops: [(Double, UInt32, UInt32)] = [
        (0, 0x1B2A50, 0x0A1229), (4.5, 0x22335F, 0x0E1836), (5.6, 0x5A5C8E, 0x2A2F5C), (6.6, 0xCB837F, 0x4A4C80),
        (8, 0x4BA0AC, 0x1D6078), (12, 0x3795B8, 0x135A80), (15.5, 0x3D90A6, 0x1B5872), (17.3, 0xD17C52, 0x733B5C),
        (18.4, 0x74497C, 0x2E2654), (20, 0x2B3767, 0x121A3C), (24, 0x1B2A50, 0x0A1229),
    ]
    static var hour: Double {
        if let s = ProcessInfo.processInfo.environment["BEN_HOUR"], let h = Double(s) { return h }
        let c = Calendar.current.dateComponents([.hour, .minute], from: Date())
        return Double(c.hour!) + Double(c.minute!) / 60
    }
    private static func mix(_ a: UInt32, _ b: UInt32, _ t: Double) -> Color {
        func ch(_ s: UInt32) -> Double { let x = Double(a >> s & 255), y = Double(b >> s & 255); return (x + (y - x) * t) / 255 }
        return Color(.sRGB, red: ch(16), green: ch(8), blue: ch(0), opacity: 1)
    }
    static func colors(_ h: Double) -> (top: Color, bottom: Color) {
        let i = max(0, (stops.lastIndex { $0.0 <= h } ?? 0)), j = min(i + 1, stops.count - 1)
        let a = stops[i], b = stops[j], t = b.0 > a.0 ? (h - a.0) / (b.0 - a.0) : 0
        return (mix(a.1, b.1, t), mix(a.2, b.2, t))
    }
    static func isNight(_ h: Double) -> Bool { h < 5.8 || h > 18.2 }
}

/// Mặt nước một chiều: con trỏ khuấy, sóng lan rồi tắt.
final class Water {
    static let n = 180
    var h = [Double](repeating: 0, count: n), v = [Double](repeating: 0, count: n)
    var time = 0.0
    private var acc = 0.0
    var restless = false

    func poke(_ u: Double, _ force: Double, width: Double = 4) {
        guard u > 0, u < 1 else { return }
        let c = u * Double(Self.n - 1)
        for i in max(1, Int(c - width * 3))...min(Self.n - 2, max(1, Int(c + width * 3))) {
            let d = (Double(i) - c) / width
            v[i] += force * exp(-d * d)
        }
        restless = true
    }
    func step(_ dt: Double) {
        time += dt
        guard restless else { return }
        acc = min(acc + dt, 0.1)
        while acc >= 1 / 120.0 {
            acc -= 1 / 120.0
            var energy = 0.0
            for i in 1..<Self.n - 1 { v[i] = (v[i] + 0.10 * (h[i - 1] + h[i + 1] - 2 * h[i]) - 0.0016 * h[i]) * 0.985 }
            for i in 1..<Self.n - 1 { h[i] = max(-6, min(6, h[i] + v[i])); energy = max(energy, abs(h[i]), abs(v[i]) * 8) }
            if energy < 0.06 { restless = false }
        }
    }
    /// Độ cao mặt nước tại u (0...1), dương là lên.
    func height(_ u: Double, _ width: Double) -> Double {
        let x = u * width, edge = min(1, min(u, 1 - u) * width / 46)
        let f = u * Double(Self.n - 1), i = min(Self.n - 2, max(0, Int(f))), t = f - Double(i)
        let sim = h[i] * (1 - t) + h[i + 1] * t
        return (1.5 * sin(x * 0.021 + time * 0.7) + 0.9 * sin(x * 0.053 - time * 1.05) + sim) * edge
    }
}

struct RiverSurface: Seen {
    var water: Water
    var frame: Int           // đổi mỗi khung hình để vẽ lại
    var hour: Double
    var radius: Double
    var k = 1.0

    private func body(_ s: CGSize, top: Double, lift: Double, phase: Double) -> Path {
        var p = Path(); let w = s.width, h = s.height, r = radius, tr = radius
        p.move(to: CGPoint(x: 0, y: top + tr))
        p.addQuadCurve(to: CGPoint(x: tr, y: top), control: CGPoint(x: 0, y: top))
        var x = tr
        while x < w - tr {
            let u = x / w
            p.addLine(to: CGPoint(x: x, y: top - water.height(u, w) * lift - (phase == 0 ? 0 : 1.6 * sin(x * 0.034 + water.time * 0.5 + phase) * min(1, min(u, 1 - u) * w / 46))))
            x += 4
        }
        p.addLine(to: CGPoint(x: w - tr, y: top))
        p.addQuadCurve(to: CGPoint(x: w, y: top + tr), control: CGPoint(x: w, y: top))
        p.addLine(to: CGPoint(x: w, y: h - r))
        p.addArc(center: CGPoint(x: w - r, y: h - r), radius: r, startAngle: .zero, endAngle: .degrees(90), clockwise: false)
        p.addLine(to: CGPoint(x: r, y: h))
        p.addArc(center: CGPoint(x: r, y: h - r), radius: r, startAngle: .degrees(90), endAngle: .degrees(180), clockwise: false)
        p.closeSubpath()
        return p
    }

    var seen: some View {
        Canvas { g, s in
            _ = frame
            let c = River.colors(hour), top = 10.0
            let back = body(s, top: top - 2, lift: 0.5, phase: 1.7)
            g.fill(back, with: .color(c.top.opacity(0.55)))
            let main = body(s, top: top, lift: 1, phase: 0)
            g.fill(main, with: .linearGradient(Gradient(colors: [c.top, c.bottom]), startPoint: CGPoint(x: 0, y: top), endPoint: CGPoint(x: 0, y: s.height)))
            g.drawLayer { l in
                l.clip(to: main)
                l.drawLayer { m in m.opacity = 0.26; Shore.draw(m, s.width, top + 2, k, hour, mirror: true) }
                // Vệt sáng của mặt trời hoặc mặt trăng, vị trí ngang là giờ trong ngày.
                let night = River.isNight(hour)
                let light: Color = night ? Color(hex: 0xDDE6FF) : Color(hex: 0xFFE9BE)
                let cx = s.width * (night ? (hour < 12 ? hour + 24 - 18 : hour - 18) / 12 : (hour - 6) / 12).clamped(0.04, 0.96)
                for k in 0..<9 {
                    let y = top + 6 + Double(k) * (s.height - top) / 9.5
                    let half = (7 + Double(k) * 2.6) * (0.75 + 0.25 * sin(water.time * 0.9 + Double(k) * 1.9))
                    let dx = 3 * sin(water.time * 0.6 + Double(k) * 2.3)
                    l.fill(Path(roundedRect: CGRect(x: cx + dx - half, y: y, width: half * 2, height: 1.8), cornerRadius: 1), with: .color(light.opacity(0.42 - Double(k) * 0.03)))
                }
                // Hai lớp nước sâu hơn.
                for (k, a) in [(0.0, 0.10), (1.0, 0.14)] {
                    var p = Path(); let y0 = top + (s.height - top) * (0.46 + 0.24 * k)
                    p.move(to: CGPoint(x: 0, y: s.height)); var x = 0.0
                    while x <= s.width + 8 { p.addLine(to: CGPoint(x: x, y: y0 + 3 * sin(x * 0.016 + water.time * (0.35 + 0.2 * k) + k * 2) + 1.5 * sin(x * 0.041 - water.time * 0.4))); x += 8 }
                    p.addLine(to: CGPoint(x: s.width, y: s.height)); p.closeSubpath()
                    l.fill(p, with: .color(c.bottom.opacity(a * 3)))
                }
            }
            // Mép nước bắt sáng.
            var crest = Path(); var x = radius; var first = true
            while x < s.width - radius {
                let pt = CGPoint(x: x, y: top - water.height(x / s.width, s.width) + 0.6)
                if first { crest.move(to: pt); first = false } else { crest.addLine(to: pt) }
                x += 4
            }
            g.stroke(crest, with: .color(.white.opacity(0.5)), lineWidth: 1.1)
        }
    }
}

extension Comparable { func clamped(_ a: Self, _ b: Self) -> Self { min(max(self, a), b) } }

/// Thuyền buồm nâu. Khung thiết kế 40 x 40, đáy nằm ở mép dưới.
struct Boat: Seen {
    var lantern: Bool
    var seen: some View { Canvas { g, s in let z = s.width / 52; Art.put(g, "junk\(lantern)", Art.junkFrame, s.width / 2, s.height - 5 * z, z) { Art.junk($0, lantern: lantern) } } }
}

struct RNG { var s: UInt64; mutating func next() -> Double { s = s &* 6364136223846793005 &+ 1442695040888963407; return Double(s >> 33) / Double(UInt64(1) << 31) } }
