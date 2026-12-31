import AppKit
import UniformTypeIdentifiers

/// Menu chuột phải theo từng app: lấy lệnh từ thanh menu của chính app đó qua quyền Trợ năng, bấm vào thì app tự làm.
/// Menu riêng mà app gửi cho Dock của Apple thì macOS không cho app khác đọc.
enum AppMenu {
    struct Cmd { var title: String; var key: String; var enabled: Bool; var marked: Bool; var sub: AXUIElement?; var el: AXUIElement
        var line: Bool { title.isEmpty } }

    private static func kids(_ e: AXUIElement) -> [AXUIElement] { Apps.ax(e, kAXChildrenAttribute) ?? [] }
    /// Các menu trên thanh menu, bỏ menu Apple. Mục đầu là menu mang tên app.
    static func tops(_ pid: pid_t) -> [(title: String, menu: AXUIElement)] {
        guard AXIsProcessTrusted() else { return [] }
        let a = AXUIElementCreateApplication(pid); AXUIElementSetMessagingTimeout(a, 0.25)
        guard let bar: AXUIElement = Apps.ax(a, kAXMenuBarAttribute) else { return [] }
        return kids(bar).dropFirst().compactMap { i in guard let t: String = Apps.ax(i, kAXTitleAttribute), !t.isEmpty, let m = kids(i).first else { return nil }; return (t, m) }
    }
    static func items(_ menu: AXUIElement) -> [Cmd] {
        let want = [kAXTitleAttribute, kAXMenuItemCmdCharAttribute, kAXEnabledAttribute, kAXMenuItemMarkCharAttribute, kAXChildrenAttribute] as CFArray
        return kids(menu).prefix(120).compactMap { i in
            var v: CFArray?; guard AXUIElementCopyMultipleAttributeValues(i, want, [], &v) == .success, let a = v as? [Any], a.count == 5 else { return nil }
            return Cmd(title: a[0] as? String ?? "", key: a[1] as? String ?? "", enabled: a[2] as? Bool ?? true, marked: (a[3] as? String).map { !$0.isEmpty } ?? false, sub: (a[4] as? [AXUIElement])?.first, el: i)
        }
    }
    /// Lệnh hay dùng: tạo mới, cửa sổ mới, tab mới.
    static func quick(_ items: [Cmd]) -> [Cmd] {
        func low(_ c: Cmd) -> String { c.title.lowercased() }
        let new = items.filter { c in !c.line && c.enabled && c.sub == nil && (["N", "T"].contains(c.key.uppercased()) || ["new ", "mới", "tạo ", "cửa sổ mới", "tab mới"].contains { low(c).hasPrefix($0) }) }
        return Array(new.prefix(5))
    }

    struct Recent { var title: String; var path: String; var file: Bool; var el: AXUIElement }
    /// Tệp, thư mục mở gần đây, lấy từ menu "Mở gần đây" của app. Danh sách gốc của Dock thì macOS khoá, không đọc được.
    static func recents(_ items: [Cmd]) -> [Recent] {
        guard let m = items.first(where: { c in c.sub != nil && ["recent", "gần đây"].contains { c.title.lowercased().contains($0) } })?.sub else { return [] }
        return pick(self.items(m))
    }
    /// Bỏ các nhóm lệnh như Xoá menu, Thêm…, Mở lại tệp vừa đóng. Có cả thư mục lẫn tệp thì tệp đứng trước, như Dock.
    static func pick(_ all: [Cmd]) -> [Recent] {
        let command = { (c: Cmd) in let t = c.title.lowercased(); return !c.key.isEmpty || c.sub != nil || t.hasSuffix("…") || t.hasSuffix("...") || ["clear menu", "clear recent", "xoá menu", "xóa menu"].contains { t.hasPrefix($0) } }
        let groups = all.split(whereSeparator: \.line).map(Array.init).filter { !$0.contains(where: command) }
        func make(_ c: Cmd, _ later: Bool) -> Recent {
            // IntelliJ ghi thêm tên nhánh: "~/du-an  [main]".
            let p = c.title.replacingOccurrences(of: "\\s{2,}\\[[^\\]]*\\]$", with: "", options: .regularExpression), n = p.hasPrefix("~") || p.hasPrefix("/") ? (p as NSString).lastPathComponent : p
            return Recent(title: n, path: p, file: later || !(n as NSString).pathExtension.isEmpty, el: c.el)
        }
        guard let a = groups.first else { return [] }
        let files = groups.dropFirst().joined().filter(\.enabled).map { make($0, true) }, main = a.filter(\.enabled).map { make($0, false) }
        let f = files.prefix(max(3, 10 - main.count)); return Array(f) + main.prefix(10 - f.count)
    }
    /// Chỉ đoán theo đuôi tên, không đụng vào ổ đĩa để khỏi bị hỏi quyền xem thư mục.
    static func icon(_ r: Recent) -> NSImage {
        let i = NSWorkspace.shared.icon(for: r.file ? UTType(filenameExtension: (r.title as NSString).pathExtension) ?? .plainText : .folder).copy() as! NSImage
        i.size = NSSize(width: 16, height: 16); return i
    }
    static func isSettings(_ c: Cmd) -> Bool { c.key == "," && c.sub == nil && c.enabled }

    static func press(_ path: String, _ e: AXUIElement) {
        let a = Apps.shared.app(path); if a?.isHidden == true { a?.unhide() }; a?.activate()
        // Nhiều app chỉ cho bấm lệnh khi đã lên phía trước.
        func go(_ left: Int) {
            DispatchQueue.global(qos: .userInitiated).asyncAfter(deadline: .now() + 0.2) { if AXUIElementPerformAction(e, kAXPressAction as CFString) != .success, left > 0 { go(left - 1) } }
        }
        go(2)
    }
    static func add(_ c: Cmd, to m: NSMenu, _ path: String) {
        if c.line { if let l = m.items.last, !l.isSeparatorItem { m.addItem(.separator()) }; return }
        let t = c.title.count > 60 ? String(c.title.prefix(59)) + "…" : c.title
        if let s = c.sub { let i = NSMenuItem(title: t, action: nil, keyEquivalent: ""); i.submenu = LazyMenu { fill($0, s, path) }; m.addItem(i); return }
        let i = m.act(t, nil) { press(path, c.el) }; i.isEnabled = c.enabled; i.state = c.marked ? .on : .off
    }
    static func fill(_ m: NSMenu, _ menu: AXUIElement, _ path: String) {
        for c in items(menu) { add(c, to: m, path) }
        if m.items.last?.isSeparatorItem == true { m.removeItem(at: m.items.count - 1) }
        if m.items.isEmpty { m.act("Không có mục nào", nil) {}.isEnabled = false }
    }
}

/// Chỉ đọc menu con khi người dùng mở tới.
final class LazyMenu: NSMenu, NSMenuDelegate {
    private var load: ((NSMenu) -> Void)?
    convenience init(_ f: @escaping (NSMenu) -> Void) { self.init(title: ""); load = f; delegate = self; autoenablesItems = false }
    func menuNeedsUpdate(_ m: NSMenu) { load?(m); load = nil }
}
