import AVFoundation
import CoreAudio
import Observation
import ScreenCaptureKit
import SwiftUI

struct SoundDevice: Identifiable, Equatable { var id: String; var name: String }

/// Danh sách micro và loa, tự cập nhật khi cắm rút.
@Observable final class AudioIO {
    static let shared = AudioIO()
    var inputs: [SoundDevice] = []
    var outputs: [SoundDevice] = []
    var output = ""        // loa macOS đang dùng
    var defaultInput = ""

    private init() {
        reload()
        for s in [kAudioHardwarePropertyDevices, kAudioHardwarePropertyDefaultOutputDevice, kAudioHardwarePropertyDefaultInputDevice] {
            var a = Self.addr(s); AudioObjectAddPropertyListenerBlock(AudioObjectID(kAudioObjectSystemObject), &a, .main) { [weak self] _, _ in self?.reload() }
        }
        for n in [AVCaptureDevice.wasConnectedNotification, AVCaptureDevice.wasDisconnectedNotification] { NotificationCenter.default.addObserver(forName: n, object: nil, queue: .main) { [weak self] _ in self?.reload() } }
    }
    func reload() {
        inputs = AVCaptureDevice.DiscoverySession(deviceTypes: Machine.mics, mediaType: .audio, position: .unspecified).devices.map { SoundDevice(id: $0.uniqueID, name: $0.localizedName) }
        defaultInput = AVCaptureDevice.default(for: .audio)?.localizedName ?? ""
        outputs = Self.devices().filter { Self.hasOutput($0) && Self.number($0, kAudioDevicePropertyIsHidden) == 0 }.compactMap { d in
            guard let u = Self.text(d, kAudioDevicePropertyDeviceUID), let n = Self.text(d, kAudioObjectPropertyName) else { return nil }
            return SoundDevice(id: u, name: n)
        }
        output = Self.text(AudioObjectID(Self.number(AudioObjectID(kAudioObjectSystemObject), kAudioHardwarePropertyDefaultOutputDevice)), kAudioDevicePropertyDeviceUID) ?? ""
    }
    /// Micro đã chọn; thiết bị đó không còn cắm thì dùng micro mặc định của macOS.
    func mic(_ id: String) -> AVCaptureDevice? { (id.isEmpty ? nil : AVCaptureDevice(uniqueID: id)) ?? AVCaptureDevice.default(for: .audio) }
    /// Chuyển loa của macOS sang thiết bị này.
    @discardableResult func use(_ uid: String) -> Bool {
        guard uid != output else { return true }
        guard var d = Self.devices().first(where: { Self.text($0, kAudioDevicePropertyDeviceUID) == uid }) else { return false }
        var a = Self.addr(kAudioHardwarePropertyDefaultOutputDevice)
        let ok = AudioObjectSetPropertyData(AudioObjectID(kAudioObjectSystemObject), &a, 0, nil, UInt32(MemoryLayout<AudioObjectID>.size), &d) == noErr
        reload(); return ok
    }

    /// Đổi micro mặc định của macOS (Voice Memos ghi bằng micro này). Trả về micro cũ nếu có đổi.
    func useInput(_ uid: String) -> String? {
        let sys = AudioObjectID(kAudioObjectSystemObject)
        guard let old = Self.text(AudioObjectID(Self.number(sys, kAudioHardwarePropertyDefaultInputDevice)), kAudioDevicePropertyDeviceUID), old != uid,
              var d = Self.devices().first(where: { Self.text($0, kAudioDevicePropertyDeviceUID) == uid }) else { return nil }
        var a = Self.addr(kAudioHardwarePropertyDefaultInputDevice)
        return AudioObjectSetPropertyData(sys, &a, 0, nil, UInt32(MemoryLayout<AudioObjectID>.size), &d) == noErr ? old : nil
    }

    private static func addr(_ s: AudioObjectPropertySelector, _ scope: AudioObjectPropertyScope = kAudioObjectPropertyScopeGlobal) -> AudioObjectPropertyAddress { AudioObjectPropertyAddress(mSelector: s, mScope: scope, mElement: kAudioObjectPropertyElementMain) }
    private static func devices() -> [AudioObjectID] {
        var a = addr(kAudioHardwarePropertyDevices), n: UInt32 = 0; let sys = AudioObjectID(kAudioObjectSystemObject)
        guard AudioObjectGetPropertyDataSize(sys, &a, 0, nil, &n) == noErr, n > 0 else { return [] }
        var l = [AudioObjectID](repeating: 0, count: Int(n) / MemoryLayout<AudioObjectID>.size)
        return AudioObjectGetPropertyData(sys, &a, 0, nil, &n, &l) == noErr ? l : []
    }
    private static func hasOutput(_ d: AudioObjectID) -> Bool { var a = addr(kAudioDevicePropertyStreams, kAudioObjectPropertyScopeOutput), n: UInt32 = 0; return AudioObjectGetPropertyDataSize(d, &a, 0, nil, &n) == noErr && n > 0 }
    private static func number(_ d: AudioObjectID, _ s: AudioObjectPropertySelector) -> UInt32 { var a = addr(s), v: UInt32 = 0, n = UInt32(4); return AudioObjectGetPropertyData(d, &a, 0, nil, &n, &v) == noErr ? v : 0 }
    private static func text(_ d: AudioObjectID, _ s: AudioObjectPropertySelector) -> String? {
        var a = addr(s), v: Unmanaged<CFString>?, n = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
        return AudioObjectGetPropertyData(d, &a, 0, nil, &n, &v) == noErr ? v?.takeRetainedValue() as String? : nil
    }
}

/// Ghi micro đã chọn, tiếng của máy, hoặc cả hai vào một tệp m4a.
final class SoundRecorder: NSObject, AVCaptureAudioDataOutputSampleBufferDelegate, SCStreamOutput, SCStreamDelegate {
    private let q = DispatchQueue(label: "ben.sound"), url: URL, temp: URL, both: Bool
    private var writer: AVAssetWriter, micIn: AVAssetWriterInput?, sysIn: AVAssetWriterInput?
    private var session: AVCaptureSession?, stream: SCStream?
    private var begun = false, ended = false, watch: [NSObjectProtocol] = []
    private var micLevel = -160.0, sysLevel = -160.0
    private(set) var heard = false
    var onBreak: ((String) -> Void)?
    /// Mức to nhỏ hiện tại, tính bằng dB.
    var level: Double { q.sync { max(micLevel, sysLevel) } }
    var hasSound: Bool { q.sync { heard } }

    init(_ u: URL, mic: AVCaptureDevice?, system: Bool) throws {
        url = u; both = mic != nil && system
        temp = both ? FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".mov") : u
        writer = try AVAssetWriter(outputURL: temp, fileType: both ? .mov : .m4a)
        super.init()
        func input(_ ch: Int) -> AVAssetWriterInput {
            let i = AVAssetWriterInput(mediaType: .audio, outputSettings: [AVFormatIDKey: kAudioFormatMPEG4AAC, AVSampleRateKey: 48000, AVNumberOfChannelsKey: ch, AVEncoderBitRateKey: ch * 96_000])
            i.expectsMediaDataInRealTime = true; writer.add(i); return i
        }
        if let mic {
            let s = AVCaptureSession(), i = try AVCaptureDeviceInput(device: mic), o = AVCaptureAudioDataOutput()
            guard s.canAddInput(i), s.canAddOutput(o) else { throw CocoaError(.featureUnsupported) }
            s.addInput(i); s.addOutput(o); o.setSampleBufferDelegate(self, queue: q); session = s; micIn = input(1)
            watch = [NotificationCenter.default.addObserver(forName: AVCaptureDevice.wasDisconnectedNotification, object: mic, queue: .main) { [weak self] _ in self?.onBreak?("Micro bị rút ra nên bản ghi đã dừng.") },
                     NotificationCenter.default.addObserver(forName: AVCaptureSession.runtimeErrorNotification, object: s, queue: .main) { [weak self] _ in self?.onBreak?("Micro ngừng hoạt động nên bản ghi đã dừng.") }]
        }
        if system { sysIn = input(2) }
        guard writer.startWriting() else { throw writer.error ?? CocoaError(.fileWriteUnknown) }
    }
    func start() async throws {
        if sysIn != nil {
            guard #available(macOS 13, *) else { throw CocoaError(.featureUnsupported) }
            let c = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true)
            guard let d = c.displays.first else { throw CocoaError(.featureUnsupported) }
            let k = SCStreamConfiguration(); k.width = 2; k.height = 2; k.minimumFrameInterval = CMTime(value: 1, timescale: 1); k.capturesAudio = true; k.sampleRate = 48000; k.channelCount = 2
            let s = SCStream(filter: SCContentFilter(display: d, excludingWindows: []), configuration: k, delegate: self)
            try s.addStreamOutput(self, type: .audio, sampleHandlerQueue: q); try s.addStreamOutput(self, type: .screen, sampleHandlerQueue: q)
            try await s.startCapture(); stream = s
        }
        if let s = session { await withCheckedContinuation { c in DispatchQueue.global(qos: .userInitiated).async { s.startRunning(); c.resume() } }; guard s.isRunning else { throw CocoaError(.featureUnsupported) } }
    }
    /// Chốt tệp. Trả về false khi không ghi được gì.
    func stop() async -> Bool {
        watch.forEach { NotificationCenter.default.removeObserver($0) }; watch = []
        if let s = session { await withCheckedContinuation { c in DispatchQueue.global(qos: .userInitiated).async { s.stopRunning(); c.resume() } } }
        if let s = stream { try? await s.stopCapture() }
        let ok = q.sync { () -> Bool in ended = true; if begun { micIn?.markAsFinished(); sysIn?.markAsFinished() }; return begun }
        guard ok else { writer.cancelWriting(); try? FileManager.default.removeItem(at: temp); return false }
        await writer.finishWriting()
        guard writer.status == .completed else { return false }
        guard both else { return true }
        do { try await Mixer.mix(temp, to: url); try? FileManager.default.removeItem(at: temp); return true } catch {
            // Trộn hỏng thì vẫn giữ bản hai rãnh, không để mất tiếng.
            return (try? FileManager.default.moveItem(at: temp, to: url.deletingPathExtension().appendingPathExtension("mov"))) != nil
        }
    }
    func captureOutput(_ o: AVCaptureOutput, didOutput b: CMSampleBuffer, from c: AVCaptureConnection) {
        micLevel = c.audioChannels.map { Double($0.averagePowerLevel) }.max() ?? -160; put(b, micIn, micLevel)
    }
    func stream(_ s: SCStream, didOutputSampleBuffer b: CMSampleBuffer, of t: SCStreamOutputType) {
        guard #available(macOS 13, *), t == .audio else { return }
        var sum = 0.0, n = 0
        try? b.withAudioBufferList { l, _ in for x in l { guard let p = x.mData?.assumingMemoryBound(to: Float.self) else { continue }; let c = Int(x.mDataByteSize) / 4; for i in 0..<c { sum += Double(p[i] * p[i]) }; n += c } }
        sysLevel = n > 0 && sum > 0 ? 10 * log10(sum / Double(n)) : -160; put(b, sysIn, sysLevel)
    }
    private func put(_ b: CMSampleBuffer, _ i: AVAssetWriterInput?, _ db: Double) {
        guard !ended, let i, CMSampleBufferDataIsReady(b), writer.status == .writing else { return }
        if db > -75 { heard = true }
        if !begun { writer.startSession(atSourceTime: b.presentationTimeStamp); begun = true }
        if i.isReadyForMoreMediaData { i.append(b) }
    }
    func stream(_ s: SCStream, didStopWithError e: Error) { DispatchQueue.main.async { self.onBreak?("macOS đã dừng thu tiếng của máy.") } }
}

enum Mixer {
    /// Trộn mọi rãnh tiếng thành một.
    static func mix(_ from: URL, to: URL) async throws {
        guard let e = AVAssetExportSession(asset: AVURLAsset(url: from), presetName: AVAssetExportPresetAppleM4A) else { throw CocoaError(.featureUnsupported) }
        try await e.export(to: to, as: .m4a)
    }
    /// Video có micro và tiếng máy nằm ở hai rãnh, nhiều trình phát chỉ mở rãnh đầu. Trộn tiếng lại, giữ nguyên hình.
    static func flatten(_ u: URL) async {
        let a = AVURLAsset(url: u), tmp = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        guard let t = try? await a.loadTracks(withMediaType: .audio), t.count > 1, let v = try? await a.loadTracks(withMediaType: .video).first else { return }
        let snd = tmp.appendingPathExtension("m4a"), out = tmp.appendingPathExtension("mp4")
        defer { try? FileManager.default.removeItem(at: snd); try? FileManager.default.removeItem(at: out) }
        do {
            try await mix(u, to: snd)
            let c = AVMutableComposition(), d = try await a.load(.duration), s = AVURLAsset(url: snd)
            guard let cv = c.addMutableTrack(withMediaType: .video, preferredTrackID: kCMPersistentTrackID_Invalid), let ca = c.addMutableTrack(withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid), let st = try await s.loadTracks(withMediaType: .audio).first else { return }
            try cv.insertTimeRange(CMTimeRange(start: .zero, duration: d), of: v, at: .zero); cv.preferredTransform = try await v.load(.preferredTransform)
            try ca.insertTimeRange(CMTimeRange(start: .zero, duration: min(d, try await s.load(.duration))), of: st, at: .zero)
            guard let e = AVAssetExportSession(asset: c, presetName: AVAssetExportPresetPassthrough) else { return }
            try await e.export(to: out, as: .mp4)
            _ = try FileManager.default.replaceItemAt(u, withItemAt: out)
        } catch {}
    }
}

/// Hai ô chọn dùng chung cho ghi âm và quay màn hình.
struct SourcePickers: Seen {
    @Binding var mic: Bool
    @Binding var system: Bool
    @Bindable private var st = Store.shared
    var seen: some View {
        let io = AudioIO.shared
        VStack(alignment: .leading, spacing: 9) {
            line("Đầu vào", "mic", Binding(get: { !mic ? "-" : io.inputs.contains { $0.id == st.config.micID } ? st.config.micID : "" }, set: { mic = $0 != "-"; if $0 != "-" { st.config.micID = $0 } })) {
                Text("Không ghi").tag("-"); Divider()
                Text(io.defaultInput.isEmpty ? "Mặc định" : "Mặc định (\(io.defaultInput))").tag("")
                ForEach(io.inputs) { Text($0.name).tag($0.id) }
            }
            if Machine.hears {
            line("Đầu ra", "speaker.wave.2", Binding(get: { system ? io.output : "-" }, set: { system = $0 != "-"; if $0 != "-" { io.use($0) } })) {
                Text("Không ghi").tag("-"); Divider()
                ForEach(io.outputs) { Text($0.name).tag($0.id) }
            }
            } else { Text("Thu tiếng của máy cần macOS 13 trở lên.").font(.system(size: 12)).foregroundStyle(Theme.dim) }
            if system, Machine.hears { Text("Ghi tiếng đang phát trong máy. Chọn loa khác thì macOS cũng phát ra loa đó.").font(.system(size: 12)).foregroundStyle(Theme.dim).fixedSize(horizontal: false, vertical: true) }
        }.font(.system(size: 13)).onAppear { io.reload() }
    }
    private func line<C: View>(_ t: String, _ icon: String, _ b: Binding<String>, @ViewBuilder _ c: () -> C) -> some View {
        HStack(spacing: 8) { Image(systemName: icon).frame(width: 18); Text(t); Spacer(minLength: 12); SwiftUI.Picker("", selection: b) { c() }.labelsHidden().frame(maxWidth: 210, alignment: .trailing).accessibilityLabel(t) }
    }
}

/// Điều khiển app Ghi âm (Voice Memos) qua một phím tắt. App đó không nhận tệp từ ngoài (lệnh nhập là lệnh nội bộ), nên để nó tự ghi.
@Observable final class Memos {
    static let shared = Memos()
    static let name = "Dock Studio Ghi âm"
    var ready = false
    var note = ""
    @ObservationIgnored private var timer: Timer?

    private static func tool(_ a: [String], limit: Double = 60) async -> (Int32, String) {
        await withCheckedContinuation { c in
            DispatchQueue.global(qos: .userInitiated).async {
                let p = Process(), o = Pipe(); p.executableURL = URL(fileURLWithPath: "/usr/bin/shortcuts"); p.arguments = a; p.standardOutput = o; p.standardError = FileHandle.nullDevice; p.standardInput = FileHandle.nullDevice
                guard (try? p.run()) != nil else { c.resume(returning: (-1, "")); return }
                DispatchQueue.global().asyncAfter(deadline: .now() + limit) { if p.isRunning { p.terminate() } }
                let d = o.fileHandleForReading.readDataToEndOfFile(); p.waitUntilExit(); c.resume(returning: (p.terminationStatus, String(decoding: d, as: UTF8.self)))
            }
        }
    }
    /// Gọi bằng mã định danh: Shortcuts lưu tên với dấu tách rời nên gọi bằng tên sẽ không thấy.
    @ObservationIgnored private var id = ""
    @MainActor func check() async {
        let want = Self.name.precomposedStringWithCanonicalMapping
        let line = await Self.tool(["list", "--show-identifiers"], limit: 15).1.split(separator: "\n").map { String($0).precomposedStringWithCanonicalMapping }.first { $0.hasPrefix(want + " (") && $0.hasSuffix(")") }
        id = line.map { String($0.dropFirst(want.count + 2).dropLast()) } ?? ""; ready = !id.isEmpty
    }
    /// Mở hộp thoại thêm phím tắt của macOS, người dùng tự bấm đồng ý.
    @MainActor func install() async {
        note = ""
        guard let raw = Bundle.main.url(forResource: "nhap-ghi-am", withExtension: "shortcut") else { return }
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("dock-studio-phim-tat"), out = dir.appendingPathComponent(Self.name + ".shortcut")
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true); try? FileManager.default.removeItem(at: out)
        guard await Self.tool(["sign", "-i", raw.path, "-o", out.path]).0 == 0 else { note = "Không tạo được phím tắt. Máy cần đăng nhập iCloud để ký phím tắt."; return }
        NSWorkspace.shared.open(out); timer?.invalidate()
        let end = Date().addingTimeInterval(180)
        timer = Timer.scheduledTimer(withTimeInterval: 3, repeats: true) { [weak self] t in
            Task { @MainActor in guard let self else { return }; await self.check(); if self.ready || Date() > end { t.invalidate() } }
        }
    }
    /// Voice Memos tự ghi và tự lưu. Phím tắt có đầu vào thì bắt đầu, không có thì dừng.
    @MainActor func start() async -> Bool {
        let f = FileManager.default.temporaryDirectory.appendingPathComponent("dock-studio-ghi.txt")
        guard ready, (try? Data("ghi".utf8).write(to: f)) != nil else { return false }
        return await Self.tool(["run", id, "-i", f.path], limit: 120).0 == 0      // lần đầu macOS hỏi quyền nên chờ lâu
    }
    @MainActor func stop() async -> Bool { await Self.tool(["run", id], limit: 60).0 == 0 }
    func openApp() { if let u = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.VoiceMemos") { NSWorkspace.shared.openApplication(at: u, configuration: .init()) }; Popup.shared.close() }
}

struct MemosRow: Seen {
    @Bindable private var st = Store.shared
    var seen: some View {
        let m = Memos.shared
        VStack(alignment: .leading, spacing: 8) {
            HStack { Text("Lưu vào Voice Memos"); Spacer(); SwiftUI.Toggle("", isOn: $st.config.voiceMemos).labelsHidden().toggleStyle(.switch).tint(Color(hex: 0x34B45A)).controlSize(.mini).accessibilityLabel("Lưu vào Voice Memos") }
            if st.config.voiceMemos {
                if !m.note.isEmpty { Text(m.note).foregroundStyle(Theme.dim).fixedSize(horizontal: false, vertical: true) }
                if m.ready {
                    if st.config.voiceSystem { Text("Voice Memos chỉ ghi được micro. Có tiếng máy thì bản ghi nằm trong thư mục Nhạc.").foregroundStyle(Theme.dim).fixedSize(horizontal: false, vertical: true) }
                    Button("Mở Voice Memos") { m.openApp() }
                } else {
                    if m.note.isEmpty { Text("Cần thêm một phím tắt, chỉ làm một lần. Bấm nút dưới rồi bấm Add Shortcut (Thêm phím tắt) trong hộp thoại hiện ra.").foregroundStyle(Theme.dim).fixedSize(horizontal: false, vertical: true) }
                    Button("Thêm phím tắt") { Task { await m.install() } }
                }
            }
        }.font(.system(size: 13)).task { await m.check() }
    }
}
