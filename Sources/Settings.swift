import AppKit
import SwiftUI

enum Tab: String, CaseIterable, Identifiable { case look, dock, widgets, workspaces, general
    var id: String { rawValue }
    var title: String { switch self { case .look: "Giao diện"; case .dock: "Dock"; case .widgets: "Tiện ích"; case .workspaces: "Không gian"; case .general: "Chung" } }
    var symbol: String { switch self { case .look: "paintpalette"; case .dock: "dock.rectangle"; case .widgets: "square.grid.2x2"; case .workspaces: "square.stack"; case .general: "gearshape" } }
}
@Observable final class SettingsNav { var tab: Tab? = .look; var live = true }

struct SettingsView: Seen {
    @Bindable var nav: SettingsNav
    /// Đóng cửa sổ thì bỏ hết nội dung trước. AppKit còn giữ khung điều hướng một lúc lâu, để nguyên thì nó giữ theo mọi hình xem trước.
    var seen: some View { if nav.live { split } else { Color.clear } }
    private var split: some View {
        NavigationSplitView {
            List(Tab.allCases, selection: $nav.tab) { Label($0.title, systemImage: $0.symbol).tag($0) }.navigationSplitViewColumnWidth(170)
        } detail: {
            Group { switch nav.tab ?? .look { case .look: LookTab(); case .dock: DockTab(); case .widgets: WidgetTab(); case .workspaces: WorkspaceTab(); case .general: GeneralTab() } }
                .formStyle(.grouped).navigationTitle((nav.tab ?? .look).title)
        }.frame(minWidth: 720, minHeight: 520)
    }
}

struct ThemeSwatch: Seen {
    var id: ThemeID; var selected: Bool
    var seen: some View {
        let t = Theme.all[id]!, k = 0.86, W = 212.0, H = 56.0
        VStack(alignment: .leading, spacing: 8) {
            ZStack {
                LinearGradient(colors: [Color(hex: 0xC3D0D6), Color(hex: 0x8FA3AD)], startPoint: .top, endPoint: .bottom)
                ZStack(alignment: .bottomLeading) {
                    DockStrip(id: id, W: W, H: H, k: k)
                    HStack(spacing: 7) {
                        ForEach(Array(Store.shared.ws.apps.prefix(3)), id: \.self) { p in
                            let i = Apps.shared.icon(p)
                            Image(nsImage: t.pixel ? Apps.shared.pixelated(i) : i).resizable().interpolation(t.pixel ? .none : .high).saturation(t.icon == .mono ? 0 : 1).frame(width: 32, height: 32)
                        }
                        let l = t.look(.clock)
                        Text(VN.time(Date())).font(.system(size: 15, weight: .semibold)).foregroundStyle(id == .kinh ? .black : l.ink)
                            .frame(width: 64, height: 40).background { TileBack(theme: t, look: l, kind: .clock, k: 0.8, hovered: false) }
                    }.frame(width: W, height: H)
                }.padding(.top, id == .ben ? 25 : [.kinh, .kinhtrong, .suong].contains(id) ? 35 : -20)
            }.frame(height: 118).clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(selected ? Color.accentColor : .primary.opacity(0.1), lineWidth: selected ? 3 : 1))
            VStack(alignment: .leading, spacing: 1) { Text(t.name).font(.system(size: 13, weight: .semibold)); Text(t.note).font(.system(size: 11.5)).foregroundStyle(.secondary).lineLimit(2) }
        }.contentShape(Rectangle())
    }
}
struct ThemeGrid: Seen {
    var ids: [ThemeID]
    var seen: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 14, alignment: .top), GridItem(.flexible(), alignment: .top)], spacing: 16) {
            ForEach(ids) { t in
                Button { Store.shared.config.theme = t } label: { ThemeSwatch(id: t, selected: Store.shared.config.theme == t) }.buttonStyle(.plain)
                    .accessibilityLabel(Theme.all[t]!.name).accessibilityAddTraits(Store.shared.config.theme == t ? .isSelected : [])
            }
        }
    }
}

struct LookTab: Seen {
    @Bindable var s = Store.shared
    var seen: some View {
        Form {
            if s.config.theme == .ben { Section { Toggle(isOn: $s.config.showBoat) { Text("Thuyền trên mặt nước"); Text("Trôi từ trái sang phải trong một ngày. Khi hẹn giờ tập trung, thuyền đi theo phiên.") } } }
            Section {
                LabeledContent("Cỡ biểu tượng") { HStack { Slider(value: $s.config.iconSize, in: 32...72); Text("\(Int(s.config.iconSize)) pt").monospacedDigit().frame(width: 48, alignment: .trailing) } }
                Toggle("Phóng to khi rê chuột", isOn: $s.config.magnifyOn)
                if s.config.magnifyOn { LabeledContent("Mức phóng to") { HStack { Slider(value: $s.config.magnify, in: 1.1...2); Text("\(Int(s.config.magnify * 100))%").monospacedDigit().frame(width: 48, alignment: .trailing) } } }
                Toggle("Hiện thú nuôi trên dock", isOn: Binding(get: { !Pets.shared.hidden }, set: { Pets.shared.hidden = !$0 }))
                Toggle("Hiện tên khi rê chuột", isOn: $s.config.showLabels)
            } footer: { Text("Nếu dock dài hơn màn hình, Dock Studio tự thu nhỏ biểu tượng cho vừa.") }
            ForEach(ThemeGroup.allCases) { g in Section(g.rawValue) { ThemeGrid(ids: g.ids).padding(.vertical, 6) } }
        }
    }
}

struct ReplaceToggle: Seen {
    @Bindable var s = Store.shared
    var seen: some View {
        Toggle(isOn: Binding(get: { s.config.replaceDock }, set: { AppDelegate.shared.setReplace($0) })) {
            Text("Thay Dock của macOS"); Text("Dock cũ ẩn đi và Dock Studio mở cùng máy. Tắt mục này hoặc thoát Dock Studio thì Dock cũ trở lại như trước.")
        }.fixedSize(horizontal: false, vertical: true)
    }
}

/// Chừa chỗ cho dock khi luôn hiện.
struct RoomRow: Seen {
    @Bindable var s = Store.shared
    var seen: some View {
        Picker(selection: Binding(get: { s.config.room }, set: { s.config.room = $0; if $0 != .none, !AXIsProcessTrusted() { ask() } })) { ForEach(RoomMode.allCases, id: \.self) { Text($0.title).tag($0) } } label: { Text("Cửa sổ dừng ở đâu"); Text("Áp dụng cho cửa sổ phóng to hoặc xếp chạm đáy màn hình. Cửa sổ bạn tự kéo xuống thấp thì để yên.") }
        if s.config.room != .none { TimelineView(.periodic(from: .now, by: 2)) { _ in
            if !AXIsProcessTrusted() { HStack { Text("Cần quyền Trợ năng để co cửa sổ lại. Chưa cho phép thì cửa sổ vẫn nằm dưới dock.").font(.callout).foregroundStyle(.secondary); Spacer(); Button("Mở phần Trợ năng") { ask(); openPrivacy("Accessibility") } } }
        } }
    }
    private func ask() { AXIsProcessTrustedWithOptions([kAXTrustedCheckOptionPrompt.takeUnretainedValue(): true] as CFDictionary) }
}

struct DockTab: Seen {
    @Bindable var s = Store.shared
    var seen: some View {
        Form {
            Section { ReplaceToggle(); LoginToggle() }
            Section {
                Toggle(isOn: $s.config.quotaWarn) { Text("Nhắc khi hạn mức AI sắp hết"); Text("Thú nuôi ló lên ở mép dưới khi Claude hoặc Codex còn 20%, còn 5%, và khi dùng lại được. Cần có thẻ Hạn mức AI trên dock.") }
            }
            Section {
                Picker(selection: $s.config.hideMode) { ForEach(HideMode.allCases, id: \.self) { Text($0.title).tag($0) } } label: { Text("Ẩn hiện"); Text(s.config.hideMode.detail) }
                if s.config.hideMode == .always { RoomRow() }
                Picker(selection: $s.config.smooth) { ForEach(Smooth.allCases, id: \.self) { Text($0.title).tag($0) } } label: { Text("Độ mượt của cảnh"); Text("Tự động là 60 hình một giây, riêng máy Intel chạy không kịp thì xuống 30 cho đều.") }
                Toggle(isOn: $s.config.allScreens) { Text("Hiện trên mọi màn hình"); Text("Khi tắt, dock đi theo bạn: đưa chuột xuống mép dưới màn nào thì dock sang màn đó.") }
                Toggle("Hiện ứng dụng đang mở chưa ghim", isOn: $s.config.showOtherRunning)
            }
            Section {
                Toggle(isOn: Binding(get: { s.config.badges }, set: { v in
                    s.config.badges = v
                    if v && !AXIsProcessTrusted() { AXIsProcessTrustedWithOptions([kAXTrustedCheckOptionPrompt.takeUnretainedValue(): true] as CFDictionary) }
                    Apps.shared.setBadges(v)
                })) { Text("Số thông báo và danh sách cửa sổ"); Text("Cần quyền Trợ năng. Số lấy từ Dock macOS, danh sách cửa sổ nằm trong trình đơn chuột phải.") }
                if s.config.badges { TimelineView(.periodic(from: .now, by: 2)) { _ in
                    if !AXIsProcessTrusted() { HStack { Text("macOS chưa cho phép. Nếu Dock Studio đã có trong danh sách, xoá bằng nút trừ rồi thêm lại.").font(.callout).foregroundStyle(.secondary); Spacer(); Button("Mở phần Trợ năng") { openPrivacy("Accessibility") } } }
                    else { Label("Đã được phép", systemImage: "checkmark.circle").foregroundStyle(.secondary) }
                }
                    Toggle(isOn: $s.config.ring) { Text("Nhảy khi có thông báo mới"); Text("Dock đang ẩn thì riêng biểu tượng nhảy lên từ mép dưới. Bấm vào để mở app.") }
                }
            }
        }
    }
}

struct WorkspaceTab: Seen {
    @Bindable var s = Store.shared
    static let symbols = ["sun.max", "paintbrush.pointed", "chevron.left.forwardslash.chevron.right", "briefcase", "book", "music.note", "gamecontroller", "house", "camera", "film", "graduationcap", "moon", "leaf", "bolt", "heart", "star"]
    var seen: some View {
        Form {
            Section {
                Picker("Đang sửa", selection: $s.config.current) { ForEach(s.config.workspaces) { Label($0.name, systemImage: $0.symbol).tag($0.id) } }
                HStack {
                    Button("Thêm không gian") { let w = Workspace(name: "Không gian \(s.config.workspaces.count + 1)", symbol: "star", apps: [Store.finder], folders: [], widgets: [.music, .clock]); s.config.workspaces.append(w); s.config.current = w.id }
                    Button("Xoá không gian này", role: .destructive) { let i = s.wsIndex; let next = s.config.workspaces[i == 0 ? 1 : i - 1].id; let id = s.config.current; s.config.current = next; s.config.workspaces.removeAll { $0.id == id } }.disabled(s.config.workspaces.count < 2)
                }
            } footer: { Text("⌃⌥1 đến ⌃⌥9 chuyển thẳng, ⌃⌥W sang không gian kế tiếp. Lăn chuột trên biểu tượng đầu dock cũng được. ⌃⌥S chụp vùng, ⌃⌥R quay hoặc dừng quay, ⌃⌥M ghi âm.") }
            Section {
                TextField("Tên", text: Binding(get: { s.ws.name }, set: { s.ws.name = $0 }))
                LabeledContent("Biểu tượng") { LazyVGrid(columns: Array(repeating: GridItem(.fixed(32), spacing: 4), count: 8), spacing: 4) { ForEach(Self.symbols, id: \.self) { x in
                    Button { s.ws.symbol = x } label: { Image(systemName: x).frame(width: 32, height: 28).background(s.ws.symbol == x ? Color.accentColor.opacity(0.25) : .clear, in: RoundedRectangle(cornerRadius: 7)).contentShape(Rectangle()) }.buttonStyle(.plain) } } }
            }
            Section("Tiện ích") {
                LabeledContent(s.ws.widgets.isEmpty ? "Chưa có tiện ích nào" : s.ws.widgets.map(\.title).joined(separator: ", ")) { Button("Sắp xếp…") { AppDelegate.shared.openSettings(.widgets) } }
            }
            Section("Ứng dụng") {
                List { ForEach(s.ws.apps, id: \.self) { p in
                    HStack { Image(nsImage: Apps.shared.icon(p)).resizable().frame(width: 24, height: 24); Text(Apps.shared.name(p)); Spacer(); Button { s.ws.apps.removeAll { $0 == p } } label: { Image(systemName: "minus.circle") }.buttonStyle(.borderless).accessibilityLabel("Bỏ \(Apps.shared.name(p))") }
                }.onMove { s.ws.apps.move(fromOffsets: $0, toOffset: $1) } }.rows(s.ws.apps.count)
                HStack {
                    Button("Thêm ứng dụng…") { pick(apps: true) }
                    Button("Lấy từ Dock macOS") { let d = Store.systemDock().apps; s.ws.apps += d.filter { !s.ws.apps.contains($0) } }
                }
            }
            Section("Thư mục") {
                ForEach(s.ws.folders, id: \.self) { p in HStack { Image(nsImage: Apps.shared.icon(p)).resizable().frame(width: 24, height: 24); Text(Apps.shared.name(p)); Spacer(); Button { s.ws.folders.removeAll { $0 == p } } label: { Image(systemName: "minus.circle") }.buttonStyle(.borderless).accessibilityLabel("Bỏ \(Apps.shared.name(p))") } }
                Button("Thêm thư mục…") { pick(apps: false) }
            }
        }
    }
    private func pick(apps: Bool) {
        let o = NSOpenPanel(); o.allowsMultipleSelection = true; o.canChooseDirectories = !apps; o.canChooseFiles = apps; o.prompt = "Thêm"
        if apps { o.allowedContentTypes = [.application]; o.directoryURL = URL(fileURLWithPath: "/Applications") }
        guard o.runModal() == .OK else { return }
        for u in o.urls.map(\.path) { if apps { if !s.ws.apps.contains(u) { s.ws.apps.append(u) } } else if !s.ws.folders.contains(u) { s.ws.folders.append(u) } }
    }
}

struct GeneralTab: Seen {
    var seen: some View {
        Form {
            Section { LoginToggle() }
            UpdateSection()
            Section("Dữ liệu ra ngoài máy") {
                LabeledContent("Thời tiết", value: "Gửi toạ độ thành phố tới Open-Meteo")
                LabeledContent("Lời bài hát", value: "Gửi tên bài và ca sĩ tới LRCLIB khi bạn mở lời")
                LabeledContent("Cập nhật", value: "Hỏi GitHub xem có bản mới không")
                LabeledContent("Bài trên trình duyệt", value: "Hỏi YouTube, SoundCloud tên kênh và ảnh bìa")
                LabeledContent("Bìa đĩa Spotify", value: "Tải từ máy chủ ảnh của Spotify")
            }
            Section { Button("Thoát Dock Studio") { NSApp.terminate(nil) } }
        }
    }
}

struct WelcomeView: Seen {
    var done: () -> Void
    var seen: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Chào mừng tới Dock Studio").font(.system(size: 26, weight: .semibold))
                Text("Ứng dụng trong Dock của bạn đã có sẵn ở đây. Chọn một giao diện để bắt đầu.").font(.system(size: 14)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
            ThemeGrid(ids: Theme.featured)
            ReplaceToggle().toggleStyle(.switch).padding(14).background(.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 12))
            HStack { Text("Còn \(Theme.list.count - Theme.featured.count) giao diện nữa trong Cài đặt.").font(.system(size: 13)).foregroundStyle(.secondary); Spacer(); Button("Bắt đầu dùng", action: done).buttonStyle(.borderedProminent).controlSize(.large).keyboardShortcut(.defaultAction) }
        }.padding(26).frame(width: 540)
    }
}
