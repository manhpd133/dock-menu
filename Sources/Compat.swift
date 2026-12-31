import AppKit
import AVFoundation
import ScreenCaptureKit
import SwiftUI

// Phần giúp app chạy trên macOS cũ và máy Intel. Mọi chỗ rẽ nhánh theo phiên bản nằm ở đây.

enum Machine {
    /// Thu tiếng của máy cần macOS 13.
    static var hears: Bool { if #available(macOS 13, *) { true } else { false } }
    static var mics: [AVCaptureDevice.DeviceType] { if #available(macOS 14, *) { [.microphone, .external] } else { [.builtInMicrophone, .externalUnknown] } }
    /// `BEN_OLD=1` giả làm macOS 14 để thử các nhánh cũ trên máy mới.
    static let old = ProcessInfo.processInfo.environment["BEN_OLD"] != nil
    /// Máy Intel. Chạy qua Rosetta thì vẫn là máy Apple.
    static let intel: Bool = {
        if ProcessInfo.processInfo.environment["BEN_INTEL"] != nil { return true }
        var v: Int32 = 0, n = MemoryLayout<Int32>.size
        return !(sysctlbyname("hw.optional.arm64", &v, &n, nil, 0) == 0 && v == 1)
    }()
}

/// Cảnh chạy 60 hình một giây. Máy Intel nào theo không nổi thì tự xuống 30 cho đều, lâu lâu thử lên lại.
struct Pace {
    private var n = 0, late = 0, since = 0.0, wait = 180.0
    private(set) var half = false
    /// Gọi mỗi nhịp vẽ khi cảnh đang chạy ở 60.
    mutating func tick(_ dt: Double, _ now: Double, mode: Smooth) {
        guard mode == .auto, Machine.intel else { half = mode == .calm; n = 0; late = 0; return }
        if half { if now - since > wait { half = false; n = 0; late = 0 }; return }
        n += 1; if dt > 0.024 { late += 1 }
        guard n >= 180 else { return }
        if late * 4 > n { half = true; since = now; wait = min(3600, wait * 2) }
        n = 0; late = 0
    }
    var gap: Double { half ? 0.029 : 0.0125 }
    var rate: Float { half ? 30 : 60 }
}

enum Smooth: String, Codable, CaseIterable { case auto, full, calm
    var title: String { switch self { case .auto: "Tự động"; case .full: "Luôn 60 hình một giây"; case .calm: "30 hình một giây" } }
}

// MARK: - Kính

/// Kính mờ trước macOS 26: lấy màu phía sau cửa sổ, bo góc đúng theo khuôn.
private struct Frost: NSViewRepresentable {
    var radius: Double, clear: Bool
    func makeNSView(context: Context) -> NSVisualEffectView { let v = NSVisualEffectView(); v.blendingMode = .behindWindow; v.state = .active; return v }
    func updateNSView(_ v: NSVisualEffectView, context: Context) {
        v.material = clear ? .fullScreenUI : .popover
        let r = radius, d = r * 2 + 2, i = NSImage(size: NSSize(width: d, height: d), flipped: false) { NSColor.black.setFill(); NSBezierPath(roundedRect: $0, xRadius: r, yRadius: r).fill(); return true }
        i.capInsets = NSEdgeInsets(top: r, left: r, bottom: r, right: r); i.resizingMode = .stretch; v.maskImage = i
    }
}

extension View {
    @ViewBuilder func glass(_ radius: Double, clear: Bool = false) -> some View {
        if #available(macOS 26, *), !Machine.old { glassEffect(clear ? .clear : .regular, in: .rect(cornerRadius: radius)) }
        else {
            let s = RoundedRectangle(cornerRadius: radius, style: .continuous)
            background { Frost(radius: radius, clear: clear) }.overlay(s.strokeBorder(.white.opacity(0.22), lineWidth: 0.8).allowsHitTesting(false))
        }
    }
}

// MARK: - Quay màn hình

/// Ghi hình và tiếng của một `SCStream` ra tệp mp4.
protocol Reel: AnyObject {
    func attach(_ s: SCStream) throws
    /// Gọi sau khi luồng hình đã chạy.
    func rolling() async throws
    /// Luồng đã dừng, chốt tệp.
    func close()
}
struct ReelSetup { var url: URL, width: Int, height: Int, system: Bool, mic: AVCaptureDevice?, hevc: Bool; var done: () -> Void, broke: (Error) -> Void }

enum Reels {
    static func make(_ q: ReelSetup, _ c: SCStreamConfiguration) throws -> Reel {
        if #available(macOS 15, *), !Machine.old { return NewReel(q, c) }
        return try OldReel(q)
    }
}

@available(macOS 15, *) private final class NewReel: NSObject, Reel, SCRecordingOutputDelegate {
    private let q: ReelSetup; private var out: SCRecordingOutput!
    init(_ q: ReelSetup, _ c: SCStreamConfiguration) {
        self.q = q; super.init()
        if let m = q.mic { c.captureMicrophone = true; c.microphoneCaptureDeviceID = m.uniqueID }
        let o = SCRecordingOutputConfiguration(); o.outputURL = q.url; o.outputFileType = .mp4; o.videoCodecType = q.hevc ? .hevc : .h264
        out = SCRecordingOutput(configuration: o, delegate: self)
    }
    func attach(_ s: SCStream) throws { try s.addRecordingOutput(out) }
    func rolling() async throws {}
    func close() {}
    func recordingOutputDidFinishRecording(_ o: SCRecordingOutput) { DispatchQueue.main.async { self.q.done() } }
    func recordingOutput(_ o: SCRecordingOutput, didFailWithError e: Error) { DispatchQueue.main.async { self.q.broke(e) } }
}

/// macOS 14 chưa tự ghi tệp được, nên nhận từng khung hình rồi tự ghi.
private final class OldReel: NSObject, Reel, SCStreamOutput, AVCaptureAudioDataOutputSampleBufferDelegate {
    private let q: ReelSetup, line = DispatchQueue(label: "ben.reel")
    private let writer: AVAssetWriter, video: AVAssetWriterInput; private var sys: AVAssetWriterInput?, mic: AVAssetWriterInput?
    private var session: AVCaptureSession?, begun = false, ended = false, told = false
    private var held: CMSampleBuffer?       // khung cuối, để đoạn màn hình đứng yên vẫn đủ độ dài
    init(_ s: ReelSetup) throws {
        q = s; writer = try AVAssetWriter(outputURL: s.url, fileType: .mp4)
        video = AVAssetWriterInput(mediaType: .video, outputSettings: [AVVideoCodecKey: s.hevc ? AVVideoCodecType.hevc : .h264, AVVideoWidthKey: s.width, AVVideoHeightKey: s.height,
            AVVideoCompressionPropertiesKey: [AVVideoAverageBitRateKey: max(4_000_000, min(40_000_000, s.width * s.height * 6)), AVVideoMaxKeyFrameIntervalDurationKey: 2, AVVideoExpectedSourceFrameRateKey: 60]])
        super.init()
        video.expectsMediaDataInRealTime = true; writer.add(video)
        func audio(_ ch: Int) -> AVAssetWriterInput { let i = AVAssetWriterInput(mediaType: .audio, outputSettings: [AVFormatIDKey: kAudioFormatMPEG4AAC, AVSampleRateKey: 48000, AVNumberOfChannelsKey: ch, AVEncoderBitRateKey: ch * 96_000]); i.expectsMediaDataInRealTime = true; writer.add(i); return i }
        if s.system { sys = audio(2) }
        if let m = s.mic {
            let c = AVCaptureSession(), i = try AVCaptureDeviceInput(device: m), o = AVCaptureAudioDataOutput()
            guard c.canAddInput(i), c.canAddOutput(o) else { throw CocoaError(.featureUnsupported) }
            c.addInput(i); c.addOutput(o); o.setSampleBufferDelegate(self, queue: line); session = c; mic = audio(1)
        }
        guard writer.startWriting() else { throw writer.error ?? CocoaError(.fileWriteUnknown) }
    }
    func attach(_ s: SCStream) throws { try s.addStreamOutput(self, type: .screen, sampleHandlerQueue: line); if sys != nil, #available(macOS 13, *) { try s.addStreamOutput(self, type: .audio, sampleHandlerQueue: line) } }
    func rolling() async throws { guard let s = session else { return }; await withCheckedContinuation { c in DispatchQueue.global(qos: .userInitiated).async { s.startRunning(); c.resume() } }; guard s.isRunning else { throw CocoaError(.featureUnsupported) } }
    func stream(_ s: SCStream, didOutputSampleBuffer b: CMSampleBuffer, of t: SCStreamOutputType) {
        guard !ended, CMSampleBufferDataIsReady(b) else { return }
        guard t == .screen else { put(b, sys); return }
        // Khung không có gì đổi thì không kèm hình.
        guard let a = (CMSampleBufferGetSampleAttachmentsArray(b, createIfNecessary: false) as? [[SCStreamFrameInfo: Any]])?.first, let r = a[.status] as? Int, SCFrameStatus(rawValue: r) == .complete else { return }
        if !begun { writer.startSession(atSourceTime: b.presentationTimeStamp); begun = true }
        held = b; put(b, video)
    }
    func captureOutput(_ o: AVCaptureOutput, didOutput b: CMSampleBuffer, from c: AVCaptureConnection) { put(b, mic) }
    private func put(_ b: CMSampleBuffer, _ i: AVAssetWriterInput?) {
        guard begun, !ended, let i, writer.status != .failed else { if writer.status == .failed { tell(writer.error) }; return }
        if i.isReadyForMoreMediaData { i.append(b) }
    }
    private func tell(_ e: Error?) { guard !told else { return }; told = true; let q = q; DispatchQueue.main.async { if let e { q.broke(e) } else { q.done() } } }
    func close() {
        let s = session; session = nil
        DispatchQueue.global(qos: .userInitiated).async { [self] in
            s?.stopRunning()
            line.async { [self] in
                guard !ended else { return }; ended = true
                guard begun else { writer.cancelWriting(); tell(CocoaError(.fileWriteUnknown)); return }
                let now = CMClockGetTime(CMClockGetHostTimeClock())
                if let h = held, now > h.presentationTimeStamp, video.isReadyForMoreMediaData, let last = try? CMSampleBuffer(copying: h, withNewTiming: [CMSampleTimingInfo(duration: .invalid, presentationTimeStamp: now, decodeTimeStamp: .invalid)]) { video.append(last) }
                held = nil; for i in [video, sys, mic] { i?.markAsFinished() }
                writer.finishWriting { [self] in tell(writer.status == .completed ? nil : writer.error ?? CocoaError(.fileWriteUnknown)) }
            }
        }
    }
}

/// Vẽ một khung nhìn ra ảnh. ImageRenderer có từ macOS 13; macOS 12 thì vẽ qua NSHostingView.
@MainActor struct Snap {
    let cgImage: CGImage?
    init(_ v: some View, _ z: Double) {
        if #available(macOS 13, *), !Machine.old { let r = ImageRenderer(content: v); r.scale = z; cgImage = r.cgImage; return }
        let h = NSHostingView(rootView: v), s = h.fittingSize; h.frame = NSRect(origin: .zero, size: s); h.layoutSubtreeIfNeeded()
        guard s.width > 0, s.height > 0, let b = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(s.width * z), pixelsHigh: Int(s.height * z), bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0) else { cgImage = nil; return }
        b.size = s; h.cacheDisplay(in: h.bounds, to: b); cgImage = b.cgImage
    }
}

extension NSHostingView {
    /// Khung do cửa sổ quyết định, không để nội dung đẩy cỡ cửa sổ. macOS 12 không có mục này và cũng không cần khi đặt khung bằng tay.
    func loose() { if #available(macOS 13, *) { sizingOptions = [] } }
}

/// Nhịp vẽ theo màn hình. CADisplayLink của macOS có từ bản 14; bản cũ dùng CVDisplayLink rồi chuyển về luồng chính.
final class Beat: NSObject {
    private let go: (Beat) -> Void
    private var new: AnyObject?, old: CVDisplayLink?
    private let lock = NSLock(); private var queued = false, last = 0.0
    private(set) var timestamp = 0.0
    var isPaused = false { didSet { guard isPaused != oldValue else { return }
        if #available(macOS 14, *), let l = new as? CADisplayLink { l.isPaused = isPaused } else if let old { if isPaused { CVDisplayLinkStop(old) } else { last = 0; CVDisplayLinkStart(old) } } } }
    var preferredFrameRateRange = CAFrameRateRange(minimum: 60, maximum: 120, preferred: 120) { didSet { if #available(macOS 14, *), let l = new as? CADisplayLink { l.preferredFrameRateRange = preferredFrameRateRange } } }

    init(_ v: NSView, _ s: NSScreen, _ f: @escaping (Beat) -> Void) {
        go = f; super.init()
        if #available(macOS 14, *), !Machine.old {
            let l = v.displayLink(target: self, selector: #selector(tick(_:))); l.add(to: .main, forMode: .common); new = l; return
        }
        CVDisplayLinkCreateWithActiveCGDisplays(&old); guard let old else { return }
        if let id = s.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? CGDirectDisplayID { CVDisplayLinkSetCurrentCGDisplay(old, id) }
        CVDisplayLinkSetOutputHandler(old) { [weak self] _, _, _, _, _ in self?.pulse(); return kCVReturnSuccess }
        CVDisplayLinkStart(old)
    }
    @available(macOS 14, *) @objc private func tick(_ l: CADisplayLink) { timestamp = l.timestamp; go(self) }
    /// Chạy ở luồng của CVDisplayLink. Luồng chính chưa xong nhịp trước thì bỏ nhịp này, không để dồn lại.
    private func pulse() {
        lock.lock(); let skip = queued; queued = true; lock.unlock(); guard !skip else { return }
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }; self.lock.lock(); self.queued = false; self.lock.unlock()
            let t = CACurrentMediaTime(); guard !self.isPaused, t - self.last > 0.8 / Double(self.preferredFrameRateRange.maximum) else { return }
            self.last = t; self.timestamp = t; self.go(self)
        }
    }
    func invalidate() { isPaused = true; if #available(macOS 14, *), let l = new as? CADisplayLink { l.invalidate() }; new = nil; old = nil }
    deinit { if let old { CVDisplayLinkStop(old) } }
}
