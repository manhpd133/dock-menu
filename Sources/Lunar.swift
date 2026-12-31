import Foundation

/// Âm lịch Việt Nam (giờ GMT+7) theo thuật toán của Hồ Ngọc Đức, dùng cho macOS trước 26 vì chưa có sẵn lịch này.
enum Lunar {
    private static func sinD(_ d: Double) -> Double { sin(d * .pi / 180) }
    /// Ngày Julius của lần sóc thứ `k` kể từ 1/1/1900.
    private static func newMoon(_ n: Int) -> Int {
        let k = Double(n), T = k / 1236.85, T2 = T * T, T3 = T2 * T
        let jd1 = 2415020.75933 + 29.53058868 * k + 0.0001178 * T2 - 0.000000155 * T3 + 0.00033 * sinD(166.56 + 132.87 * T - 0.009173 * T2)
        let M = 359.2242 + 29.10535608 * k - 0.0000333 * T2 - 0.00000347 * T3, Q = 306.0253 + 385.81691806 * k + 0.0107306 * T2 + 0.00001236 * T3, F = 21.2964 + 390.67050646 * k - 0.0016528 * T2 - 0.00000239 * T3
        var c = (0.1734 - 0.000393 * T) * sinD(M) + 0.0021 * sinD(2 * M) - 0.4068 * sinD(Q) + 0.0161 * sinD(2 * Q) - 0.0004 * sinD(3 * Q)
        c += 0.0104 * sinD(2 * F) - 0.0051 * sinD(M + Q) - 0.0074 * sinD(M - Q) + 0.0004 * sinD(2 * F + M) - 0.0004 * sinD(2 * F - M)
        c += -0.0006 * sinD(2 * F + Q) + 0.0010 * sinD(2 * F - Q) + 0.0005 * sinD(2 * Q + M)
        let dt = T < -11 ? 0.001 + 0.000839 * T + 0.0002261 * T2 - 0.00000845 * T3 - 0.000000081 * T * T3 : -0.000278 + 0.000265 * T + 0.000262 * T2
        return Int((jd1 + c - dt + 0.5 + 7.0 / 24).rounded(.down))
    }
    /// Cung hoàng đạo 0...11 của mặt trời lúc nửa đêm đầu ngày.
    private static func sun(_ day: Int) -> Int {
        let T = (Double(day) - 2451545.5 - 7.0 / 24) / 36525, T2 = T * T, M = 357.52910 + 35999.05030 * T - 0.0001559 * T2 - 0.00000048 * T * T2, L0 = 280.46645 + 36000.76983 * T + 0.0003032 * T2
        let d = (1.914600 - 0.004817 * T - 0.000014 * T2) * sinD(M) + (0.019993 - 0.000101 * T) * sinD(2 * M) + 0.000290 * sinD(3 * M), L = (L0 + d - 360 * ((L0 + d) / 360).rounded(.down)) / 30
        return Int(L) % 12
    }
    private static func jd(_ d: Int, _ m: Int, _ y: Int) -> Int { let a = (14 - m) / 12, Y = y + 4800 - a, M = m + 12 * a - 3; return d + (153 * M + 2) / 5 + 365 * Y + Y / 4 - Y / 100 + Y / 400 - 32045 }
    private static func month11(_ y: Int) -> Int { let k = Int((Double(jd(31, 12, y) - 2415021) / 29.530588853).rounded(.down)), n = newMoon(k); return sun(n) >= 9 ? newMoon(k - 1) : n }
    private static func leapOffset(_ a: Int) -> Int { let k = Int(((Double(a) - 2415021.076998695) / 29.530588853 + 0.5).rounded(.down)); var i = 1, last = 0, arc = sun(newMoon(k + i)); repeat { last = arc; i += 1; arc = sun(newMoon(k + i)) } while arc != last && i < 14; return i - 1 }

    static func of(day d: Int, month m: Int, year y: Int) -> (day: Int, month: Int, leap: Bool) {
        let n = jd(d, m, y), k = Int(((Double(n) - 2415021.076998695) / 29.530588853).rounded(.down)); var start = newMoon(k + 1); if start > n { start = newMoon(k) }; if start > n { start = newMoon(k - 1) }
        var a = month11(y), b = a; if a >= start { a = month11(y - 1) } else { b = month11(y + 1) }
        let diff = Int((Double(start - a) / 29).rounded(.down)); var month = diff + 11, leap = false
        if b - a > 365 { let o = leapOffset(a); if diff >= o { month = diff + 10; leap = diff == o } }
        if month > 12 { month -= 12 }
        return (n - start + 1, month, leap)
    }
}
