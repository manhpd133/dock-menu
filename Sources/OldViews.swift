import SwiftUI
import ServiceManagement

// Chỗ giao diện macOS 14 có mà macOS 12, 13 chưa có.

extension View {
    /// Gọi `f` lúc hiện ra và mỗi lần giá trị đổi, luôn với giá trị mới.
    @ViewBuilder func follow<V: Equatable>(_ v: V, _ f: @escaping (V) -> Void) -> some View {
        if #available(macOS 14, *) { onChange(of: v, initial: true) { _, n in f(n) } } else { onAppear { f(v) }.onChange(of: v, perform: f) }
    }
    /// Báo cỡ thật của khung nhìn.
    @ViewBuilder func sized(_ f: @escaping (CGSize) -> Void) -> some View {
        if #available(macOS 13, *) { onGeometryChange(for: CGSize.self, of: { $0.size }, action: f) }
        else { background(SwiftUI.GeometryReader { g in Color.clear.onAppear { f(g.size) }.onChange(of: g.size, perform: f) }) }
    }
    /// Đổi biểu tượng có chuyển động.
    @ViewBuilder func swapping() -> some View { if #available(macOS 14, *) { contentTransition(.symbolEffect(.replace)) } else { self } }
}

/// Biểu tượng `s` chỉ có từ macOS 13, máy cũ hơn dùng `old`.
func sign(_ s: String, _ old: String) -> String { if #available(macOS 13, *) { s } else { old } }

/// Mở cùng máy. macOS 13 trở lên có SMAppService; macOS 12 thì đặt một tệp LaunchAgent.
enum LoginItem {
    enum State { case off, on, waiting }
    private static var file: URL { FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/LaunchAgents/\(Bundle.main.bundleIdentifier ?? "app.dockstudio.mac").login.plist") }
    static var state: State {
        if #available(macOS 13, *) { switch SMAppService.mainApp.status { case .enabled: return .on; case .requiresApproval: return .waiting; default: return .off } }
        return FileManager.default.fileExists(atPath: file.path) ? .on : .off
    }
    static func set(_ on: Bool) throws {
        if #available(macOS 13, *) { if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }; return }
        guard on else { if state == .on { try FileManager.default.removeItem(at: file) }; return }
        let d: [String: Any] = ["Label": file.deletingPathExtension().lastPathComponent, "ProgramArguments": ["/usr/bin/open", Bundle.main.bundlePath], "RunAtLoad": true]
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try PropertyListSerialization.data(fromPropertyList: d, format: .xml, options: 0).write(to: file, options: .atomic)
    }
    static func open() { if #available(macOS 13, *) { SMAppService.openSystemSettingsLoginItems() } else { NSWorkspace.shared.open(URL(fileURLWithPath: "/System/Library/PreferencePanes/Accounts.prefPane")) } }
}

#if OLDOS

extension Animation {
    static func snappy(duration: Double = 0.35) -> Animation { .spring(response: duration, dampingFraction: 0.88) }
    static var snappy: Animation { .snappy(duration: 0.35) }
    static func spring(duration: Double, bounce: Double) -> Animation { .spring(response: duration, dampingFraction: 1 - bounce) }
}

enum GroupedForm { case grouped }
extension View {
    func formStyle(_ s: GroupedForm) -> some View { self }
    func navigationSplitViewColumnWidth(_ w: CGFloat) -> some View { frame(width: w) }
    /// Danh sách nằm trong trang cuộn thì phải có chiều cao riêng.
    func rows(_ n: Int) -> some View { frame(height: Double(max(1, n)) * 34 + 12) }
}

struct NavigationSplitView<A: View, B: View>: View {
    let side: A, main: B
    init(@ViewBuilder sidebar: () -> A, @ViewBuilder detail: () -> B) { side = sidebar(); main = detail() }
    var body: some View { HStack(spacing: 0) { side.listStyle(.sidebar); Divider(); main.frame(maxWidth: .infinity, maxHeight: .infinity) } }
}
struct Form<C: View>: View {
    let inner: C
    init(@ViewBuilder content: () -> C) { inner = content() }
    var body: some View { ScrollView { VStack(alignment: .leading, spacing: 20) { inner }.padding(20).frame(maxWidth: .infinity, alignment: .leading) } }
}
struct Section<C: View, F: View>: View {
    let title: String, inner: C, foot: F
    init(@ViewBuilder content: () -> C, @ViewBuilder footer: () -> F) { title = ""; inner = content(); foot = footer() }
    init(_ t: String = "", @ViewBuilder content: () -> C) where F == EmptyView { title = t; inner = content(); foot = EmptyView() }
    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            if !title.isEmpty { Text(title).font(.system(size: 13, weight: .semibold)) }
            VStack(alignment: .leading, spacing: 11) { inner }.padding(12).frame(maxWidth: .infinity, alignment: .leading).background(.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            foot.font(.system(size: 11.5)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        }
    }
}
struct LabeledContent<L: View, C: View>: View {
    let label: L, inner: C
    init(@ViewBuilder content: () -> C, @ViewBuilder label: () -> L) { inner = content(); self.label = label() }
    init(_ t: String, @ViewBuilder content: () -> C) where L == Text { label = Text(t); inner = content() }
    init(_ t: String, value: String) where L == Text, C == Text { label = Text(t); inner = Text(value) }
    var body: some View { HStack(spacing: 12) { VStack(alignment: .leading, spacing: 2) { Lines { label } }.layoutPriority(1); Spacer(minLength: 0); inner.multilineTextAlignment(.trailing) } }
}
struct Picker<V: Hashable, L: View, C: View>: View {
    @Binding var pick: V; let label: L, inner: C
    init(selection: Binding<V>, @ViewBuilder content: () -> C, @ViewBuilder label: () -> L) { _pick = selection; inner = content(); self.label = label() }
    init(_ t: String, selection: Binding<V>, @ViewBuilder content: () -> C) where L == Text { _pick = selection; inner = content(); label = Text(t) }
    var body: some View { HStack(spacing: 12) { VStack(alignment: .leading, spacing: 2) { Lines { label } }.fixedSize(horizontal: false, vertical: true); Spacer(minLength: 0); SwiftUI.Picker(selection: $pick) { inner } label: { label }.labelsHidden().fixedSize() } }
}
/// Nhãn hai dòng: dòng đầu cỡ thường, các dòng sau nhỏ và nhạt hơn, như Form của macOS 14.
struct Lines<L: View>: View {
    let inner: L
    init(@ViewBuilder _ l: () -> L) { inner = l() }
    var body: some View { _VariadicView.Tree(Rows()) { inner } }
    struct Rows: _VariadicView_MultiViewRoot {
        func body(children: _VariadicView.Children) -> some View { SwiftUI.ForEach(children) { c in if c.id == children.first?.id { c } else { c.font(.system(size: 11)).foregroundStyle(.secondary) } } }
    }
}
struct Toggle<L: View>: View {
    @Binding var on: Bool; let label: L
    init(isOn: Binding<Bool>, @ViewBuilder label: () -> L) { _on = isOn; self.label = label() }
    init(_ t: String, isOn: Binding<Bool>) where L == Text { _on = isOn; label = Text(t) }
    var body: some View { HStack(spacing: 12) { VStack(alignment: .leading, spacing: 2) { Lines { label } }.fixedSize(horizontal: false, vertical: true); Spacer(minLength: 0); SwiftUI.Toggle(isOn: $on) { label }.labelsHidden().toggleStyle(.switch) } }
}

#else

extension View { func rows(_ n: Int) -> some View { self } }

#endif
