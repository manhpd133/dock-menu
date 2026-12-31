import AppKit

/// Canh luồng chính. App kẹt mà Dock của macOS đang bị ẩn thì người dùng không còn dock nào, nên phải tự gỡ:
/// kẹt 6 giây thì ghi tệp chẩn đoán, kẹt 45 giây thì trả Dock lại, thoát, và mở lại một lần ở chế độ nhẹ.
enum Pulse {
    private static let env = ProcessInfo.processInfo.environment
    private static let lock = NSLock()
    private static var beat = 0, step = "bắt đầu", info = ""
    private static let t0 = Date()
    static var folder: URL { env["BEN_HOME"].map { URL(fileURLWithPath: $0).appendingPathComponent("chan-doan") } ?? FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Logs/Dock Studio") }
    private static var mark: URL { Store.dir.appendingPathComponent("bi-ket.txt") }

    /// Ghi lại đang làm tới đâu, để biết kẹt ở bước nào.
    static func at(_ s: String) { lock.lock(); step = s; lock.unlock(); if env["BEN_LOG"] != nil { print(String(format: "BUOC %.2f", Date().timeIntervalSince(t0)), s); fflush(stdout) } }
    private static func now() -> (Int, String, String) { lock.lock(); defer { lock.unlock() }; return (beat, step, info) }

    /// Hàng đợi chính đứng im khi có menu hay hộp thoại mở từ trong nó, dù app vẫn chạy tốt. Vòng lặp chính thì không.
    private static func ping(_ f: @escaping () -> Void) { CFRunLoopPerformBlock(CFRunLoopGetMain(), CFRunLoopMode.commonModes.rawValue, f); CFRunLoopWakeUp(CFRunLoopGetMain()) }

    static func start() {
        guard env["BEN_SELFTEST"] == nil else { return }
        let q = Double(env["BEN_HANG_LIMIT"] ?? "") ?? 45
        Thread.detachNewThread {
            var sent = 0, stuck = 0.0, told = false, last = CACurrentMediaTime()
            while true {
                sent += 1; let n = sent; ping { lock.lock(); beat = max(beat, n); lock.unlock() }
                Thread.sleep(forTimeInterval: 1)
                // Cả máy bị nghẽn hay vừa ngủ dậy thì nhịp này cũng trễ, không tính là app kẹt.
                let c = CACurrentMediaTime(), d = c - last; last = c; if d > 3 { stuck = 0; continue }
                if now().0 >= n { stuck = 0; told = false; continue }
                stuck += d
                if stuck > 6, !told { told = true; report() }
                if stuck > q { giveUp() }
            }
        }
    }
    /// Gọi khi đã lên hình: ghi thông tin máy, vì lúc kẹt thì không hỏi được màn hình nữa.
    static func remember() {
        let s = NSScreen.screens.map { "\(Int($0.frame.width))x\(Int($0.frame.height)) @\($0.backingScaleFactor)x" }.joined(separator: ", ")
        lock.lock(); info = "Màn hình: \(s)\nGiao diện: \(Store.shared.config.theme.rawValue)\n"; lock.unlock()
    }
    private static func sys(_ k: String) -> String { var n = 0; sysctlbyname(k, nil, &n, nil, 0); guard n > 0 else { return "-" }; var b = [CChar](repeating: 0, count: n + 1); sysctlbyname(k, &b, &n, nil, 0); return String(cString: b) }
    private static func report() {
        let fm = FileManager.default, f = folder; try? fm.createDirectory(at: f, withIntermediateDirectories: true)
        let old = ((try? fm.contentsOfDirectory(at: f, includingPropertiesForKeys: nil)) ?? []).filter { $0.lastPathComponent.hasPrefix("ket-") }.sorted { $0.path < $1.path }
        for u in old.dropLast(2) { try? fm.removeItem(at: u) }
        let d = DateFormatter(); d.locale = Locale(identifier: "en_US_POSIX"); d.dateFormat = "yyyy-MM-dd-HHmmss"
        let u = f.appendingPathComponent("ket-\(d.string(from: Date())).txt"), raw = f.appendingPathComponent("mau.tmp"), b = Bundle.main.infoDictionary, n = now()
        var t = "Dock Studio \(b?["CFBundleShortVersionString"] ?? "?") (\(b?["CFBundleVersion"] ?? "?")) bị kẹt\nBước gần nhất: \(n.1)\nmacOS \(ProcessInfo.processInfo.operatingSystemVersionString)\nMáy: \(sys("hw.model")), \(sys("machdep.cpu.brand_string"))\n\(n.2)\n"
        try? t.write(to: u, atomically: true, encoding: .utf8)
        let p = Process(); p.executableURL = URL(fileURLWithPath: "/usr/bin/sample"); p.arguments = ["\(getpid())", "2", "-file", raw.path]; p.standardOutput = FileHandle.nullDevice; p.standardError = FileHandle.nullDevice
        guard (try? p.run()) != nil else { return }
        for _ in 0..<100 where p.isRunning { usleep(100_000) }
        t += (try? String(contentsOf: raw, encoding: .utf8)) ?? "(không lấy được mẫu)"; try? t.write(to: u, atomically: true, encoding: .utf8); try? fm.removeItem(at: raw)
    }
    private static func giveUp() -> Never {
        let again = !FileManager.default.fileExists(atPath: mark.path)
        try? now().1.write(to: mark, atomically: true, encoding: .utf8)
        SystemDock.restore()
        if again, env["BEN_HOME"] == nil {
            let p = Process(); p.executableURL = URL(fileURLWithPath: "/bin/sh"); p.arguments = ["-c", "while kill -0 $1 2>/dev/null; do sleep 0.2; done; sleep 1; open \"$0\"", Bundle.main.bundlePath, "\(getpid())"]; try? p.run()
        }
        _exit(1)
    }

    /// Lần trước bị kẹt thì mở bằng giao diện nhẹ nhất. Dấu chỉ xoá khi lần này chạy êm được một phút.
    static let light = FileManager.default.fileExists(atPath: mark.path)
    static func lighten(_ c: inout Config) { guard light else { return }; c.theme = .muc; c.petsHidden = true; c.smooth = .calm }
    static func settled() {
        guard light else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 60) { try? FileManager.default.removeItem(at: mark) }
        guard env["BEN_HOME"] == nil else { return }
        let a = NSAlert(); a.messageText = "Dock Studio vừa bị kẹt nên đã mở lại ở chế độ nhẹ"
        a.informativeText = "Giao diện chuyển sang Mực, thú đang ẩn, cảnh chạy 30 hình mỗi giây. Đổi lại được trong Cài đặt. Gửi tệp chẩn đoán cho người làm app sẽ giúp tìm ra lỗi."
        a.addButton(withTitle: "Xem tệp chẩn đoán"); a.addButton(withTitle: "Đóng")
        front(); if a.runModal() == .alertFirstButtonReturn { NSWorkspace.shared.open(folder) }
    }
}

/// Đưa app lên trước. `activate()` chỉ có từ macOS 14.
func front() { if #available(macOS 14, *) { NSApp.activate() } else { NSApp.activate(ignoringOtherApps: true) } }
extension NSRunningApplication { @discardableResult func bring() -> Bool { if #available(macOS 14, *) { activate() } else { activate(options: [.activateIgnoringOtherApps]) } } }
