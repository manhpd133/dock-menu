import AppKit
import AVFoundation
import Observation
import ScreenCaptureKit
import SwiftUI

/// Nơi cất tệp. Khi thử nghiệm với BEN_HOME thì ghi vào thư mục thử.
enum Media {
    static func dir(_ d: FileManager.SearchPathDirectory) -> URL {
        let base = ProcessInfo.processInfo.environment["BEN_HOME"] != nil ? Store.dir : FileManager.default.urls(for: d, in: .userDomainMask)[0]
        return base.appendingPathComponent("Dock Studio")
    }
    static let shots = dir(.picturesDirectory), voices = dir(.musicDirectory)
    static func new(_ prefix: String, _ ext: String, _ dir: URL) throws -> URL {
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let f = DateFormatter(); f.locale = Locale(identifier: "en_US_POSIX"); f.dateFormat = "yyyy-MM-dd HH.mm.ss"
        let name = "\(prefix) \(f.string(from: Date()))"
        var u = dir.appendingPathComponent("\(name).\(ext)"), i = 2
        while FileManager.default.fileExists(atPath: u.path) { u = dir.appendingPathComponent("\(name) (\(i)).\(ext)"); i += 1 }
        return u
    }
    static func recent(_ dir: URL, _ n: Int) -> [URL] {
        let l = (try? FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: [.creationDateKey], options: .skipsHiddenFiles)) ?? []
        func date(_ u: URL) -> Date { (try? u.resourceValues(forKeys: [.creationDateKey]))?.creationDate ?? .distantPast }
        return Array(l.map { ($0, date($0)) }.sorted { $0.1 > $1.1 }.prefix(n).map(\.0))
    }
}

// MARK: - Ghi âm

@Observable final class Voice: NSObject, AVAudioPlayerDelegate {
    static let shared = Voice()
    var since: Date?
    var levels = [Double](repeating: 0, count: 48)
    var files: [URL] = []
    var playing: URL?
    var error = ""
    var starting = false
    var quiet = false
    var memos = false          // Voice Memos đang ghi thay
    @ObservationIgnored private var oldInput: String?
    @ObservationIgnored private var rec: SoundRecorder?
    @ObservationIgnored private var file: URL?
    @ObservationIgnored private var player: AVAudioPlayer?
    @ObservationIgnored private var timer: Timer?
    var on: Bool { since != nil }
    var denied: Bool { [.denied, .restricted].contains(AVCaptureDevice.authorizationStatus(for: .audio)) }

    func reload() { files = Media.recent(Media.voices, 5) }
    func toggle() { on ? stop() : start() }
    private var cfg: Config { Store.shared.config }
    /// Báo lỗi thì mở bảng ra, vì có thể người dùng bấm ngay trên dock hoặc bằng phím tắt.
    private func fail(_ e: String) { starting = false; error = e; AppDelegate.shared.recordingChanged(); AppDelegate.shared.show(.voice) }
    func start() {
        guard !on, !starting else { return }
        play(nil); error = ""; quiet = false; Memos.shared.note = ""
        let env = ProcessInfo.processInfo.environment
        guard cfg.voiceMemos, cfg.voiceMic, !cfg.voiceSystem, env["BEN_HOME"] == nil || env["BEN_MEMOS"] != nil else { own(); return }
        starting = true
        Task { @MainActor in
            await Memos.shared.check()
            guard Memos.shared.ready else { starting = false; own(); return }
            if !cfg.micID.isEmpty { oldInput = AudioIO.shared.useInput(cfg.micID) }
            guard await Memos.shared.start() else { restoreInput(); fail("Voice Memos chưa ghi được. Nếu macOS hỏi quyền cho phím tắt, chọn Always Allow rồi thử lại."); return }
            memos = true; starting = false; since = Date(); AppDelegate.shared.recordingChanged()
        }
    }
    private func restoreInput() { if let o = oldInput { _ = AudioIO.shared.useInput(o); oldInput = nil } }
    /// Dock Studio tự ghi vào thư mục Nhạc.
    private func own() {
        if cfg.voiceSystem, !Machine.hears { fail("Ghi tiếng của máy cần macOS 13 trở lên."); return }
        guard cfg.voiceMic || cfg.voiceSystem else { fail("Chọn đầu vào hoặc đầu ra để ghi."); return }
        if cfg.voiceSystem, !ScreenAccess.shared.ask() { fail("Để ghi tiếng của máy, Dock Studio cần quyền Ghi màn hình."); return }
        starting = true
        guard cfg.voiceMic else { begin(); return }
        // macOS hoãn hộp thoại xin quyền nếu ứng dụng không ở phía trước.
        if AVCaptureDevice.authorizationStatus(for: .audio) == .notDetermined { front() }
        AVCaptureDevice.requestAccess(for: .audio) { ok in DispatchQueue.main.async { ok ? self.begin() : self.fail("Dock Studio chưa được dùng micro.") } }
    }
    private func begin() {
        Task { @MainActor in
            var made: URL?
            do {
                let mic = cfg.voiceMic ? AudioIO.shared.mic(cfg.micID) : nil
                if cfg.voiceMic, mic == nil { fail("Không tìm thấy micro nào."); return }
                let u = try Media.new("Ghi âm", "m4a", Media.voices); made = u
                let r = try SoundRecorder(u, mic: mic, system: cfg.voiceSystem)
                r.onBreak = { [weak self] m in guard let self, self.rec === r else { return }; self.stop(); self.fail(m) }
                do { try await r.start() } catch { _ = await r.stop(); throw error }
                rec = r; file = u; starting = false; since = Date(); levels = levels.map { _ in 0 }
                let t = Timer(timeInterval: 0.1, repeats: true) { [weak self] _ in
                    guard let self, let r = self.rec, let s = self.since else { return }
                    self.levels = self.levels.dropFirst() + [pow(10, r.level / 34).clamped(0, 1)]
                    let q = Date().timeIntervalSince(s) > 3 && !r.hasSound; if q != self.quiet { self.quiet = q }
                }
                RunLoop.main.add(t, forMode: .common); timer = t
                AppDelegate.shared.recordingChanged()
            } catch { if let made { try? FileManager.default.removeItem(at: made) }; fail("Không ghi được: \(error.localizedDescription)") }
        }
    }
    func stop(_ done: (() -> Void)? = nil) {
        if memos {
            guard !starting else { done?(); return }
            starting = true
            Task { @MainActor in
                let ok = await Memos.shared.stop(); memos = false; since = nil; starting = false; restoreInput(); AppDelegate.shared.recordingChanged()
                Memos.shared.note = ok ? "Đã lưu vào Voice Memos." : "Không dừng được từ đây. Mở Voice Memos để kiểm tra bản ghi."
                if !ok, done == nil { AppDelegate.shared.show(.voice) }
                done?()
            }
            return
        }
        guard let r = rec else { done?(); return }
        timer?.invalidate(); timer = nil; rec = nil; since = nil; quiet = false; starting = true
        AppDelegate.shared.recordingChanged()
        Task { @MainActor in
            let ok = await r.stop(); starting = false; reload()
            if !ok { fail("Bản ghi trống, thiết bị không gửi tiếng nào.") }
            else if cfg.voiceMemos, !cfg.voiceSystem { Memos.shared.note = "Bản ghi đang ở thư mục Nhạc. Thêm phím tắt để lần sau ghi thẳng vào Voice Memos." }
            done?()
        }
    }
    func play(_ u: URL?) {
        player?.stop(); player = nil
        guard let u, u != playing else { playing = nil; return }
        player = try? AVAudioPlayer(contentsOf: u); player?.delegate = self
        playing = player?.play() == true ? u : nil
    }
    func audioPlayerDidFinishPlaying(_ p: AVAudioPlayer, successfully f: Bool) { DispatchQueue.main.async { self.playing = nil } }
    func remove(_ u: URL) { if playing == u { play(nil) }; NSWorkspace.shared.recycle([u]) { _, _ in DispatchQueue.main.async { self.reload() } } }
}

// MARK: - Quyền ghi màn hình

@Observable final class ScreenAccess {
    static let shared = ScreenAccess()
    var missing = ProcessInfo.processInfo.environment["BEN_NOACCESS"] != nil      // để thử màn xin quyền
    var granted: Bool { ProcessInfo.processInfo.environment["BEN_NOACCESS"] == nil && CGPreflightScreenCaptureAccess() }
    @ObservationIgnored private var timer: Timer?
    /// Trả về true khi đã có quyền. Chưa có thì xin, rồi chờ người dùng bật.
    func ask() -> Bool {
        missing = !granted
        if missing { front(); CGRequestScreenCaptureAccess(); wait() }
        return !missing
    }
    func open() { openPrivacy("ScreenCapture"); wait() }
    /// Quyền này chỉ có hiệu lực khi mở lại app. Hỏi bằng một tiến trình mới, thấy đã bật thì tự mở lại.
    func wait() {
        guard timer == nil, !fake else { return }
        let end = Date().addingTimeInterval(600)
        let t = Timer(timeInterval: 2, repeats: true) { [weak self] t in
            guard Date() < end else { t.invalidate(); self?.timer = nil; return }
            let p = Process(); p.executableURL = Bundle.main.executableURL; p.arguments = ["--can-capture"]
            p.terminationHandler = { p in if p.terminationStatus == 0 { DispatchQueue.main.async { guard let self, self.timer != nil, !Voice.shared.on, !Capture.shared.on else { return }; self.timer?.invalidate(); self.timer = nil; AppDelegate.shared.relaunch("capture") } } }
            try? p.run()
        }
        RunLoop.main.add(t, forMode: .common); timer = t
    }
    private let fake = ProcessInfo.processInfo.environment["BEN_HOME"] != nil
}

struct AccessNote: Seen {
    var seen: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Dock Studio cần quyền ghi màn hình (Screen & System Audio Recording). Bật công tắc cạnh tên Dock Studio, app sẽ tự mở lại để dùng được ngay.").font(.system(size: 13)).fixedSize(horizontal: false, vertical: true)
            Button("Mở phần Ghi màn hình") { ScreenAccess.shared.open() }
        }.onAppear { ScreenAccess.shared.wait() }
    }
}

// MARK: - Chụp và quay màn hình

enum ShotMode { case region, window, full }

@Observable final class Capture: NSObject, SCStreamDelegate {
    static let shared = Capture()
    var since: Date?
    var starting = false
    var files: [URL] = []
    var error = ""
    @ObservationIgnored private var stream: SCStream?
    @ObservationIgnored private var output: Reel?
    @ObservationIgnored private var url: URL?
    @ObservationIgnored private var failed = false
    @ObservationIgnored private var waiters: [() -> Void] = []
    private var cfg: Config { Store.shared.config }
    var on: Bool { since != nil }

    func reload() { files = Media.recent(Media.shots, 8) }
    private func allowed() -> Bool { let ok = ScreenAccess.shared.ask(); if !ok { present() }; return ok }
    /// Mở lại bảng để thấy kết quả, không giành bàn phím của ứng dụng đang dùng.
    private func present() { reload(); AppDelegate.shared.show(.capture) }

    func shot(_ mode: ShotMode) {
        guard !starting else { return }
        Popup.shared.close(); error = ""
        guard allowed() else { return }
        starting = true
        Countdown.run(cfg.shotDelay) {
            guard let u = try? Media.new("Ảnh", "png", Media.shots) else { self.starting = false; self.error = "Không tạo được tệp trong thư mục Ảnh."; self.present(); return }
            let p = Process(); p.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
            switch mode {
            case .region: p.arguments = ["-i", u.path]
            case .window: p.arguments = ["-i", "-W", "-o", u.path]
            case .full: // chụp đúng màn hình đang có con trỏ
                let i = NSScreen.screens.firstIndex { NSMouseInRect(NSEvent.mouseLocation, $0.frame, false) } ?? 0
                p.arguments = ["-D", "\(i + 1)", u.path]
                if let r = ProcessInfo.processInfo.environment["BEN_SHOTRECT"] { p.arguments = ["-x", "-R", r, u.path] }   // chỉ để thử
            }
            p.terminationHandler = { _ in DispatchQueue.main.async {
                self.starting = false
                guard FileManager.default.fileExists(atPath: u.path) else { return }   // bấm Esc
                if self.cfg.shotCopy, let img = NSImage(contentsOf: u) { let b = NSPasteboard.general; b.clearContents(); b.writeObjects([img]) }
                self.present()
            } }
            do { try p.run() } catch { self.starting = false; self.error = "Không chụp được."; self.present() }
        }
    }

    func record(_ mode: ShotMode) {
        guard !on, !starting else { return }
        Popup.shared.close(); error = ""
        if mode == .window {
            if #available(macOS 14, *), !Machine.old { WindowPicker.shared.show(); return }       // bảng chọn của macOS, tự cấp quyền cho đúng cửa sổ được chọn
            guard allowed() else { return }; WindowMenu.show(); return
        }
        guard allowed() else { return }
        let screen = NSScreen.screens.first { NSMouseInRect(NSEvent.mouseLocation, $0.frame, false) } ?? NSScreen.screens[0]
        if mode == .region { RegionPicker.pick { s, r in if let s, let r { self.recordRegion(s, r) } } } else { recordRegion(screen, nil) }
    }
    /// `r` tính theo điểm, gốc ở góc trên trái của màn hình.
    func recordRegion(_ s: NSScreen, _ r: CGRect?) {
        guard let id = s.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? CGDirectDisplayID else { return }
        starting = true
        Countdown.run(cfg.shotDelay) { Task { @MainActor in
            do {
                let c = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true)
                guard let d = c.displays.first(where: { $0.displayID == id }) else { throw CocoaError(.featureUnsupported) }
                try await self.begin(SCContentFilter(display: d, excludingWindows: []), r?.size ?? s.frame.size, s.backingScaleFactor, r)
            } catch { self.fail(error) }
        } }
    }
    /// Đã chọn được cửa sổ để quay.
    fileprivate func chosen(_ f: SCContentFilter, _ size: CGSize, _ scale: Double) {
        guard !on, !starting else { return }; starting = true
        Countdown.run(cfg.shotDelay) { Task { @MainActor in do { try await self.begin(f, size, scale, nil) } catch { self.fail(error) } } }
    }

    @MainActor private func begin(_ f: SCContentFilter, _ size: CGSize, _ scale: Double, _ r: CGRect?) async throws {
        if cfg.recMic { if AVCaptureDevice.authorizationStatus(for: .audio) == .notDetermined { front() }; guard await AVCaptureDevice.requestAccess(for: .audio) else { throw NSError(domain: "ben", code: 1, userInfo: [NSLocalizedDescriptionKey: "Dock Studio chưa được dùng micro. Chọn Không ghi ở Đầu vào hoặc cấp quyền trong Cài đặt hệ thống."]) } }
        let c = SCStreamConfiguration()
        c.width = max(2, Int(size.width * scale) / 2 * 2); c.height = max(2, Int(size.height * scale) / 2 * 2)
        if let r { c.sourceRect = r }
        c.minimumFrameInterval = CMTime(value: 1, timescale: 60); c.showsCursor = cfg.recCursor
        let hears = cfg.recSystemAudio && Machine.hears; if #available(macOS 13, *) { c.capturesAudio = hears }
        let u = try Media.new("Quay", "mp4", Media.shots)
        let out = try Reels.make(ReelSetup(url: u, width: c.width, height: c.height, system: hears, mic: cfg.recMic ? AudioIO.shared.mic(cfg.micID) : nil, hevc: c.width > 4096 || c.height > 2304,
            done: { [weak self] in guard let self, self.url == u else { return }; self.finish() }, broke: { [weak self] e in guard let self, self.url == u, self.stream != nil else { return }; self.fail(e) }), c)
        let s = SCStream(filter: f, configuration: c, delegate: self)
        try out.attach(s)
        stream = s; output = out; url = u; failed = false
        try await s.startCapture(); try await out.rolling()
        starting = false; since = Date(); AppDelegate.shared.recordingChanged()
    }
    func stop(_ done: (() -> Void)? = nil) {
        if let done { waiters.append(done) }
        guard let s = stream, on else { flush(); return }
        since = nil; starting = true; AppDelegate.shared.recordingChanged()
        let o = output; s.stopCapture { _ in o?.close() }
        // Phòng khi hệ thống không báo xong.
        DispatchQueue.main.asyncAfter(deadline: .now() + 6) { if self.stream === s { self.finish() } }
    }
    private func finish() {
        guard stream != nil else { return }
        stream = nil; output = nil; since = nil; starting = true; AppDelegate.shared.recordingChanged()
        Task { @MainActor in
            if let u = url { await Mixer.flatten(u) }
            starting = false; if waiters.isEmpty { present() }
            flush()
        }
    }
    private func flush() { let w = waiters; waiters = []; DispatchQueue.main.async { w.forEach { $0() } } }
    fileprivate func fail(_ e: Error) {
        failed = true; error = (e as NSError).domain == "ben" ? e.localizedDescription : "Không quay được: \(e.localizedDescription)"
        stream = nil; output = nil; since = nil; starting = false; AppDelegate.shared.recordingChanged(); present(); flush()
    }
    /// Người dùng dừng từ thanh menu của macOS, hoặc cửa sổ đang quay bị đóng.
    func stream(_ s: SCStream, didStopWithError e: Error) { DispatchQueue.main.async { guard self.stream === s else { return }; self.output?.close(); self.since = nil; AppDelegate.shared.recordingChanged(); DispatchQueue.main.asyncAfter(deadline: .now() + 2) { if self.stream === s { self.finish() } } } }
    func remove(_ u: URL) { NSWorkspace.shared.recycle([u]) { _, _ in DispatchQueue.main.async { self.reload() } } }
}

@available(macOS 14, *) private final class WindowPicker: NSObject, SCContentSharingPickerObserver {
    static let shared = WindowPicker()
    func show() {
        let k = SCContentSharingPicker.shared; k.add(self); k.isActive = true
        var c = SCContentSharingPickerConfiguration(); c.allowedPickerModes = [.singleWindow]; k.defaultConfiguration = c
        k.present(using: .window)
    }
    func contentSharingPicker(_ p: SCContentSharingPicker, didUpdateWith f: SCContentFilter, for s: SCStream?) {
        DispatchQueue.main.async { p.isActive = false; p.remove(self); Capture.shared.chosen(f, f.contentRect.size, Double(f.pointPixelScale)) }
    }
    func contentSharingPicker(_ p: SCContentSharingPicker, didCancelFor s: SCStream?) { DispatchQueue.main.async { p.isActive = false; p.remove(self) } }
    func contentSharingPickerStartDidFailWithError(_ e: Error) { DispatchQueue.main.async { Capture.shared.fail(e) } }
}
/// macOS 12 và 13 chưa có bảng chọn cửa sổ, nên liệt kê các cửa sổ đang mở trong một menu.
private final class WindowMenu: NSObject {
    static let shared = WindowMenu(); private var list: [SCWindow] = []
    static func show() { Task { @MainActor in
        guard let c = try? await SCShareableContent.excludingDesktopWindows(true, onScreenWindowsOnly: true) else { return }
        let l = c.windows.filter { $0.windowLayer == 0 && $0.frame.width > 100 && $0.frame.height > 60 && $0.owningApplication?.processID != getpid() }; shared.list = l
        let m = NSMenu(); for (i, w) in l.enumerated() { let app = w.owningApplication?.applicationName ?? "", t = w.title ?? ""
            let x = NSMenuItem(title: t.isEmpty || t == app ? app : "\(app): \(t.prefix(50))", action: #selector(pick(_:)), keyEquivalent: ""); x.target = shared; x.tag = i; m.addItem(x) }
        if l.isEmpty { m.addItem(NSMenuItem(title: "Không có cửa sổ nào đang mở", action: nil, keyEquivalent: "")) }
        m.popUp(positioning: nil, at: NSEvent.mouseLocation, in: nil)
    } }
    @objc private func pick(_ x: NSMenuItem) {
        guard list.indices.contains(x.tag) else { return }; let w = list[x.tag]
        let at = CGPoint(x: w.frame.midX, y: (NSScreen.screens.first?.frame.maxY ?? 0) - w.frame.midY)
        Capture.shared.chosen(SCContentFilter(desktopIndependentWindow: w), w.frame.size, Double(NSScreen.screens.first { $0.frame.contains(at) }?.backingScaleFactor ?? 2))
    }
}

/// Số đếm ngược giữa màn hình, tắt hẳn trước khi chụp nên không lọt vào hình.
enum Countdown {
    static func run(_ n: Int, _ go: @escaping () -> Void) {
        guard n > 0 else { DispatchQueue.main.asyncAfter(deadline: .now() + 0.25, execute: go); return }
        let s = NSScreen.screens.first { NSMouseInRect(NSEvent.mouseLocation, $0.frame, false) } ?? NSScreen.screens[0]
        let p = NSPanel(contentRect: NSRect(x: s.frame.midX - 80, y: s.frame.midY - 80, width: 160, height: 160), styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        p.isOpaque = false; p.backgroundColor = .clear; p.level = .screenSaver; p.ignoresMouseEvents = true; p.isReleasedWhenClosed = false; p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        func tick(_ k: Int) {
            guard k > 0 else { p.orderOut(nil); DispatchQueue.main.asyncAfter(deadline: .now() + 0.25, execute: go); return }
            p.contentView = NSHostingView(rootView: Text("\(k)").font(.system(size: 84, weight: .semibold)).monospacedDigit().foregroundStyle(.white).frame(width: 160, height: 160).background(Color(hex: 0x17181B, 0.88), in: Circle()))
            p.orderFrontRegardless(); DispatchQueue.main.asyncAfter(deadline: .now() + 1) { tick(k - 1) }
        }
        tick(n)
    }
}

/// Kéo chuột chọn vùng cần quay. Esc để huỷ.
final class RegionPicker: NSView {
    private final class Win: NSPanel { override var canBecomeKey: Bool { true } }
    private static var wins: [NSPanel] = []
    private static var done: ((NSScreen?, CGRect?) -> Void)?
    private var a: CGPoint?, r = CGRect.zero
    override var isFlipped: Bool { true }
    override var acceptsFirstResponder: Bool { true }
    override func acceptsFirstMouse(for e: NSEvent?) -> Bool { true }
    override func resetCursorRects() { addCursorRect(bounds, cursor: .crosshair) }

    static func pick(_ f: @escaping (NSScreen?, CGRect?) -> Void) {
        end(nil, nil); done = f
        for s in NSScreen.screens {
            let w = Win(contentRect: s.frame, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
            w.isOpaque = false; w.backgroundColor = .clear; w.level = .screenSaver; w.isReleasedWhenClosed = false; w.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
            let v = RegionPicker(); w.contentView = v; w.setFrame(s.frame, display: true); w.orderFrontRegardless(); w.makeFirstResponder(v); wins.append(w)
        }
        (wins.first { NSMouseInRect(NSEvent.mouseLocation, $0.frame, false) } ?? wins.first)?.makeKey()
    }
    /// Mở lớp phủ, kéo giả một vùng 200 x 150 rồi in kết quả.
    static func selfTest() {
        pick { s, r in print("chọn vùng:", s != nil, r ?? .zero); fflush(stdout) }
        guard let w = wins.first, let v = w.contentView as? RegionPicker else { return }
        func ev(_ t: NSEvent.EventType, _ x: Double, _ y: Double) -> NSEvent { NSEvent.mouseEvent(with: t, location: CGPoint(x: x, y: w.frame.height - y), modifierFlags: [], timestamp: 0, windowNumber: w.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1)! }
        v.mouseDown(with: ev(.leftMouseDown, 300, 300)); v.mouseDragged(with: ev(.leftMouseDragged, 100, 150)); v.mouseUp(with: ev(.leftMouseUp, 100, 150))
    }
    private static func end(_ s: NSScreen?, _ r: CGRect?) { wins.forEach { $0.orderOut(nil) }; wins = []; let d = done; done = nil; d?(s, r) }
    override func keyDown(with e: NSEvent) { if e.keyCode == 53 { Self.end(nil, nil) } }
    override func mouseDown(with e: NSEvent) { a = convert(e.locationInWindow, from: nil) }
    override func mouseDragged(with e: NSEvent) {
        guard let a else { return }; let p = convert(e.locationInWindow, from: nil)
        r = CGRect(x: min(a.x, p.x), y: min(a.y, p.y), width: abs(a.x - p.x), height: abs(a.y - p.y)).intersection(bounds); needsDisplay = true
    }
    override func mouseUp(with e: NSEvent) { a = nil; if r.width > 20, r.height > 20 { Self.end(window?.screen, r.integral) } else { r = .zero; needsDisplay = true } }
    override func draw(_ d: NSRect) {
        NSColor.black.withAlphaComponent(0.42).setFill(); bounds.fill()
        func label(_ s: String, _ c: CGPoint, _ size: Double) {
            let t = NSAttributedString(string: s, attributes: [.font: NSFont.systemFont(ofSize: size, weight: .medium), .foregroundColor: NSColor.white]), z = t.size()
            let b = CGRect(x: c.x - z.width / 2 - 12, y: c.y - z.height / 2 - 6, width: z.width + 24, height: z.height + 12)
            NSColor(white: 0.09, alpha: 0.94).setFill(); NSBezierPath(roundedRect: b, xRadius: b.height / 2, yRadius: b.height / 2).fill(); t.draw(at: CGPoint(x: b.minX + 12, y: b.minY + 6))
        }
        if r.width > 1 {
            NSColor.clear.setFill(); r.fill(using: .copy); NSColor.white.setStroke(); let p = NSBezierPath(rect: r); p.lineWidth = 1.5; p.stroke()
            label("\(Int(r.width)) x \(Int(r.height))", CGPoint(x: r.midX, y: r.maxY + 24 < bounds.maxY - 20 ? r.maxY + 22 : r.maxY - 22), 13)
        } else { label("Kéo để chọn vùng quay. Esc để huỷ.", CGPoint(x: bounds.midX, y: bounds.midY), 15) }
    }
}

// MARK: - Bảng

struct VoicePanel: Seen {
    @Bindable var st = Store.shared
    var seen: some View {
        let v = Voice.shared
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .center, spacing: 14) {
                Button { v.toggle() } label: {
                    ZStack { Circle().stroke(.primary.opacity(0.35), lineWidth: 2.5); RoundedRectangle(cornerRadius: v.on ? 5 : 20, style: .continuous).fill(Theme.rec).frame(width: v.on ? 20 : 40, height: v.on ? 20 : 40) }.frame(width: 52, height: 52).contentShape(Circle())
                }.buttonStyle(.plain).accessibilityLabel(v.on ? "Dừng ghi âm" : "Bắt đầu ghi âm").animation(.snappy(duration: 0.22), value: v.on)
                VStack(alignment: .leading, spacing: 1) {
                    TimelineView(.periodic(from: .now, by: 0.5)) { t in Text(VN.clock(v.since.map { t.date.timeIntervalSince($0) } ?? 0)).font(.system(size: 28, weight: .semibold)).monospacedDigit() }
                    Text(v.starting ? (v.on ? "Đang lưu…" : "Đang chuẩn bị…") : v.memos ? "Voice Memos đang ghi" : v.on ? "Đang ghi" : "Bấm nút đỏ để ghi").font(.system(size: 13)).foregroundStyle(Theme.dim)
                }
            }
            if v.memos { Button("Mở Voice Memos") { Memos.shared.openApp() } }
            else if v.on {
                Bars(levels: v.levels, color: Theme.rec).frame(height: 44)
                if v.quiet { Text("Chưa nghe thấy tiếng nào. Kiểm tra lại thiết bị đã chọn.").font(.system(size: 13)).foregroundStyle(Theme.dim).fixedSize(horizontal: false, vertical: true) }
            } else { SourcePickers(mic: $st.config.voiceMic, system: $st.config.voiceSystem).disabled(v.starting); MemosRow() }
            if ScreenAccess.shared.missing && st.config.voiceSystem { AccessNote() }
            else if !v.error.isEmpty || v.denied && st.config.voiceMic {
                Text(v.denied && st.config.voiceMic ? "Dock Studio chưa được dùng micro." : v.error).font(.system(size: 13)).foregroundStyle(Theme.dim).fixedSize(horizontal: false, vertical: true)
                if v.denied && st.config.voiceMic { Button("Mở phần Micro") { openPrivacy("Microphone") } }
            }
            Divider()
            if v.files.isEmpty { Text(st.config.voiceMemos && Memos.shared.ready && !st.config.voiceSystem ? "Bản ghi sẽ nằm trong app Voice Memos." : "Bản ghi sẽ nằm trong thư mục Nhạc, mục Dock Studio.").font(.system(size: 13)).foregroundStyle(Theme.dim) }
            else {
                VStack(spacing: 2) { ForEach(v.files, id: \.self) { u in
                    HStack(spacing: 4) {
                        Button { v.play(u) } label: { HStack(spacing: 9) { Image(systemName: v.playing == u ? "stop.fill" : "play.fill").font(.system(size: 12)).frame(width: 16); Text(u.deletingPathExtension().lastPathComponent).font(.system(size: 13)).lineLimit(1); Spacer(minLength: 0) } }.buttonStyle(Ghost(pad: 7)).disabled(v.on)
                        Button { NSWorkspace.shared.activateFileViewerSelecting([u]) } label: { Image(systemName: "folder") }.buttonStyle(Ghost(pad: 6)).help("Hiện trong Finder").accessibilityLabel("Hiện trong Finder")
                        Button { v.remove(u) } label: { Image(systemName: "trash") }.buttonStyle(Ghost(pad: 6)).help("Bỏ vào Thùng rác").accessibilityLabel("Bỏ vào Thùng rác")
                    }.font(.system(size: 13)).onDrag { NSItemProvider(object: u as NSURL) }
                } }.padding(.horizontal, -6)
            }
        }.frame(width: 320).onAppear { v.reload(); ScreenAccess.shared.missing = !ScreenAccess.shared.granted }
    }
}

struct Bars: Seen {
    var levels: [Double]; var color: Color
    var seen: some View {
        Canvas { g, s in let n = levels.count, d = s.width / Double(n)
            for (i, v) in levels.enumerated() { let h = max(2.5, v * s.height); g.fill(Path(roundedRect: CGRect(x: Double(i) * d, y: (s.height - h) / 2, width: d * 0.58, height: h), cornerRadius: d * 0.29), with: .color(color)) } }
    }
}

struct CapturePanel: Seen {
    @Bindable var st = Store.shared
    var seen: some View {
        let c = Capture.shared
        VStack(alignment: .leading, spacing: 14) {
            if ScreenAccess.shared.missing && !c.on { AccessNote(); Divider() }
            if c.on {
                HStack(spacing: 12) {
                    Circle().fill(Theme.rec).frame(width: 12, height: 12)
                    TimelineView(.periodic(from: .now, by: 0.5)) { t in Text(VN.clock(c.since.map { t.date.timeIntervalSince($0) } ?? 0)).font(.system(size: 26, weight: .semibold)).monospacedDigit() }
                    Spacer(); Button("Dừng quay") { Popup.shared.close(); c.stop() }.controlSize(.large)
                }
            } else {
                row("Chụp ảnh", [("rectangle.dashed", "Vùng", { c.shot(.region) }), ("macwindow", "Cửa sổ", { c.shot(.window) }), ("display", "Cả màn hình", { c.shot(.full) })])
                row("Quay video", [("rectangle.dashed.badge.record", "Vùng", { c.record(.region) }), ("macwindow.badge.plus", "Cửa sổ", { c.record(.window) }), ("record.circle", "Cả màn hình", { c.record(.full) })])
                VStack(alignment: .leading, spacing: 9) { Text("Tiếng trong video").font(.system(size: 14, weight: .semibold)); SourcePickers(mic: $st.config.recMic, system: $st.config.recSystemAudio) }
                VStack(spacing: 9) {
                    opt("Chép ảnh vào bảng nhớ tạm", $st.config.shotCopy)
                    opt("Hiện con trỏ trong video", $st.config.recCursor)
                    HStack { Text("Hẹn giờ"); Spacer(); SwiftUI.Picker("", selection: $st.config.shotDelay) { Text("Không").tag(0); Text("3 giây").tag(3); Text("5 giây").tag(5); Text("10 giây").tag(10) }.labelsHidden().fixedSize() }
                }.font(.system(size: 13))
            }
            if !c.error.isEmpty { Text(c.error).font(.system(size: 13)).foregroundStyle(Theme.dim).fixedSize(horizontal: false, vertical: true) }
            Divider()
            if c.files.isEmpty { Text("Ảnh và video sẽ nằm trong thư mục Ảnh, mục Dock Studio.").font(.system(size: 13)).foregroundStyle(Theme.dim) }
            else {
                HStack { Text("Gần đây").font(.system(size: 13, weight: .semibold)); Spacer(); Button("Mở Finder") { NSWorkspace.shared.open(Media.shots); Popup.shared.close() }.buttonStyle(Ghost(pad: 4)).font(.system(size: 12)) }
                LazyVGrid(columns: Array(repeating: GridItem(.fixed(78), spacing: 8), count: 4), spacing: 8) {
                    ForEach(c.files, id: \.self) { u in
                        Button { NSWorkspace.shared.open(u); Popup.shared.close() } label: {
                            FileThumb(url: u).frame(width: 78, height: 54).background(.primary.opacity(0.08), in: RoundedRectangle(cornerRadius: 8))
                                .overlay(alignment: .bottomTrailing) { if u.pathExtension == "mp4" { Image(systemName: "play.circle.fill").font(.system(size: 15)).foregroundStyle(.white, .black.opacity(0.6)).padding(3) } }
                        }.buttonStyle(.plain).help(u.lastPathComponent).onDrag { NSItemProvider(object: u as NSURL) }
                            .contextMenu { Button("Hiện trong Finder") { NSWorkspace.shared.activateFileViewerSelecting([u]) }; Button("Bỏ vào Thùng rác") { c.remove(u) } }
                    }
                }
            }
        }.frame(width: 336).onAppear { c.reload(); ScreenAccess.shared.missing = !ScreenAccess.shared.granted }
    }
    private func opt(_ t: String, _ b: Binding<Bool>) -> some View { HStack { Text(t); Spacer(); SwiftUI.Toggle("", isOn: b).labelsHidden().toggleStyle(.switch).tint(Color(hex: 0x34B45A)).controlSize(.mini).accessibilityLabel(t) } }
    private func row(_ t: String, _ b: [(String, String, () -> Void)]) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(t).font(.system(size: 14, weight: .semibold))
            HStack(spacing: 8) { ForEach(b, id: \.1) { x in
                Button(action: x.2) { VStack(spacing: 5) { Image(systemName: x.0).font(.system(size: 19)).frame(height: 24); Text(x.1).font(.system(size: 12)) }.frame(maxWidth: .infinity).padding(.vertical, 4) }.buttonStyle(Ghost(pad: 6)).background(.primary.opacity(0.07), in: RoundedRectangle(cornerRadius: 10, style: .continuous)).accessibilityLabel("\(t): \(x.1)")
            } }
        }
    }
}
