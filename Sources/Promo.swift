import AppKit
import SwiftUI

/// Xuất hình thật của dock, tiện ích và thú, nền trong suốt, để làm ảnh giới thiệu.
/// `Ben --promo out.png caurong 624 137 3 a:Safari,a:Mail,-,w:clock:2,t`  dock dài ít nhất 624 điểm, cảnh ở giây 137, nét gấp 3
/// `Ben --promo-tile out.png sonmai music:3 8`   `Ben --promo-pet out.png corgi sit 8`
@MainActor enum Promo {
    static func sample() {
        let w = Weather.shared, st = SystemStats.shared
        w.temp = 24; w.code = 2; w.hours = (0..<6).map { .init(id: $0, label: "\(9 + $0)h", temp: 24 + Double($0), code: [2, 0, 0, 2, 3, 61][$0], night: false) }; w.days = [.init(id: 0, label: "", lo: 21, hi: 29, code: 2, rain: 0)]
        st.cpu = 0.24; st.memUsed = st.memTotal * 0.58; st.diskFree = 54; st.diskTotal = 100; st.history = (0..<40).map { 0.3 + 0.2 * sin(Double($0) * 0.5) + 0.1 * Ben.hash($0) }
        Music.shared.title = "Mưa hiên"; Music.shared.artist = "Nhạc mẫu"; Music.shared.playing = true; Quota.shared.sample(); Clipboard.shared.clips = [.init(text: "Họp nhóm thiết kế 9 giờ sáng thứ hai")]
    }
    /// Độ cao 0...1 của biểu tượng `n:Mail:3` đang nhảy.
    static var hop = 0.0
    /// `Ben --promo-film <thư mục> hanoi 900 137 4 2 <các mục>`: 4 giây phim, 30 hình mỗi giây, từng khung là một PNG nền trong.
    static func film(_ dir: String, _ id: ThemeID, _ minW: Double, _ t: Double, _ secs: Double, _ z: Double, _ spec: String) {
        for i in 0..<Int(secs * 30) { autoreleasepool { let e = Double(i) / 30; hop = Bell.lift(e - 0.6); dock("\(dir)/\(String(format: "%04d", i)).png", id, minW, t + e, z, spec) } }
    }
    static func save(_ v: some View, _ path: String, _ z: Double) {
        let r = Snap(v, z)
        if let c = r.cgImage { try? NSBitmapImageRep(cgImage: c).representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path)) }
    }
    static func dock(_ path: String, _ id: ThemeID, _ minW: Double, _ t: Double, _ z: Double, _ spec: String) {
        sample(); Store.shared.config.theme = id; let th = Theme.all[id]!, h = 68.0, items = spec.isEmpty ? [] : spec.split(separator: ",").map(String.init)
        let app = { (n: String) in ["/System/Applications/\(n).app", "/System/Cryptexes/App/System/Applications/\(n).app", "/System/Applications/Utilities/\(n).app", "/Applications/\(n).app", "/System/Library/CoreServices/\(n).app"].first { FileManager.default.fileExists(atPath: $0) } ?? n }
        let row = HStack(alignment: .center, spacing: 0) {
            ForEach(Array(items.enumerated()), id: \.offset) { i, s in
                let p = s.split(separator: ":").map(String.init)
                switch p[0] {
                case "n": icon(Apps.shared.icon(app(p[1])), th).overlay(alignment: .topTrailing) { Text(p[2]).font(.system(size: 11, weight: .bold)).foregroundStyle(.white).frame(minWidth: 18, minHeight: 18).background(Color(hex: 0xE5372B), in: Capsule()).offset(x: -1, y: 9) }.offset(y: -26 * hop)
                case "a": icon(Apps.shared.icon(app(p[1])), th).overlay(alignment: .bottom) { if p.count > 2 { DockShape(radius: th.pixel ? 0 : 2).fill(p[2] == "f" ? th.accent : th.ink.opacity(0.75)).frame(width: p[2] == "f" ? 12 : 4, height: 4).padding(.bottom, 4) } }
                case "w": let k = WidgetKind(rawValue: p[1])!, n = Int(p[2])!; WidgetTile(kind: k, theme: th, k: 1, span: n).frame(width: WidgetKind.width(n), height: h - 14).padding(.horizontal, 3)
                case "t": icon(Trash.shared.empty, th)
                default: Rectangle().fill(th.separator).frame(width: 1, height: h * 0.5).frame(width: 15)
                }
            }
        }.fixedSize()
        let m = NSHostingView(rootView: row).fittingSize.width, W = max(minW, m + 20)
        let v = ZStack(alignment: .bottom) { Scene(theme: th, w: W, h: h, k: 1, x0: 0.001, t: t, cursor: 0.5, pull: 0.3, playing: true, cars: 7); row.frame(height: h) }.frame(width: W, height: h + Scene.head).padding(.top, 24).padding(.horizontal, 14).padding(.bottom, 4)
        save(v.environment(\.colorScheme, th.scheme ?? .light), path, z)
    }
    private static func icon(_ i: NSImage, _ th: Theme) -> some View {
        Image(nsImage: th.pixel ? Apps.shared.pixelated(i) : i).resizable().interpolation(th.pixel ? .none : .high).saturation(th.icon == .mono ? 0 : 1).frame(width: 46, height: 46).frame(width: 54, height: 68)
    }
    static func tile(_ path: String, _ id: ThemeID, _ spec: String, _ z: Double) {
        sample(); Store.shared.config.theme = id; let th = Theme.all[id]!, p = spec.split(separator: ":").map(String.init), n = Int(p[1])!
        save(WidgetTile(kind: WidgetKind(rawValue: p[0])!, theme: th, k: 1, span: n).frame(width: WidgetKind.width(n), height: 54).environment(\.colorScheme, th.scheme ?? .light), path, z)
    }
    static func pet(_ path: String, _ k: PetKind, _ pose: String, _ z: Double) {
        let p = Pose.Kind.allCases.first { "\($0)" == pose } ?? .allCases[0]
        save(Canvas { g, _ in g.translateBy(x: 48, y: 74); Critter(kind: k, pose: .make(p, k), t: 1.3, phase: 0.3, mouth: pose == "happy" ? 1 : 0, shadow: false, res: z * Critter.unit * 1.2).draw(g) }.frame(width: 96, height: 78), path, z)
    }
}
