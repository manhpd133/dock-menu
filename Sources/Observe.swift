import SwiftUI

// Theo dõi dữ liệu trên macOS 12 và 13. Bộ @Observable của Apple chỉ có từ macOS 14, nên bản Intel (cờ OLDOS) dùng bộ thay thế ở đây.
// Bản chip Apple vẫn dùng đồ của hệ thống. View nào cũng khai báo `Seen` với `seen` thay cho `View` với `body` để cả hai bản chung một mã.

protocol Seen: View {
    associatedtype Shown: View
    @ViewBuilder @MainActor var seen: Shown { get }
}

#if OLDOS

extension Seen { @MainActor var body: some View { Tracked { seen } } }

/// Trùng tên với module của Apple để macro có sẵn trong Xcode sinh mã trỏ vào đây.
enum Observation {
    protocol Observable: AnyObject {}

    /// Một lượt theo dõi: ghi lại đã đọc những gì, có thay đổi đầu tiên thì báo một lần rồi thôi.
    final class Watch {
        static var now: Watch?
        let fire: () -> Void; var done = false, seen: [(Box, Int)] = []
        init(_ f: @escaping () -> Void) { fire = f }
        func cancel() { guard !done else { return }; done = true; for (b, k) in seen { b.watches[k]?[ObjectIdentifier(self)] = nil }; seen = [] }
    }
    final class Box { var watches: [Int: [ObjectIdentifier: Watch]] = [:] }

    /// Mỗi chỗ viết `\.a` cho một đối tượng key path riêng, nên đổi về một số chung cho nhanh.
    private static var ids: [ObjectIdentifier: Int] = [:], paths: [AnyKeyPath: Int] = [:], kept: [AnyKeyPath] = []
    static func id(_ k: AnyKeyPath) -> Int {
        let o = ObjectIdentifier(k); if let i = ids[o] { return i }
        let i = paths[k] ?? paths.count; paths[k] = i; ids[o] = i; kept.append(k); return i
    }

    struct ObservationRegistrar {
        private let box = Box()
        /// Chỉ theo dõi ở luồng chính, nơi mọi khung nhìn được dựng.
        func access<S, M>(_ s: S, keyPath: KeyPath<S, M>) {
            guard Thread.isMainThread, let w = Watch.now else { return }
            let k = id(keyPath), o = ObjectIdentifier(w)
            if box.watches[k]?[o] == nil { box.watches[k, default: [:]][o] = w; w.seen.append((box, k)) }
        }
        func willSet<S, M>(_ s: S, keyPath: KeyPath<S, M>) {
            guard Thread.isMainThread else { let b = box; DispatchQueue.main.async { Self.tell(b, id(keyPath)) }; return }
            Self.tell(box, id(keyPath))
        }
        func didSet<S, M>(_ s: S, keyPath: KeyPath<S, M>) {}
        func withMutation<S, M, T>(of s: S, keyPath: KeyPath<S, M>, _ f: () throws -> T) rethrows -> T { willSet(s, keyPath: keyPath); return try f() }
        private static func tell(_ b: Box, _ k: Int) {
            guard let w = b.watches[k], !w.isEmpty else { return }
            for x in w.values where !x.done { x.cancel(); x.fire() }
        }
    }
}

@attached(member, names: named(_$observationRegistrar), named(access), named(withMutation), named(shouldNotifyObservers)) @attached(memberAttribute) @attached(extension, conformances: Observation.Observable)
macro Observable() = #externalMacro(module: "ObservationMacros", type: "ObservableMacro")
@attached(accessor, names: named(init), named(get), named(set), named(_modify)) @attached(peer, names: prefixed(_))
macro ObservationTracked() = #externalMacro(module: "ObservationMacros", type: "ObservationTrackedMacro")
@attached(accessor, names: named(willSet))
macro ObservationIgnored() = #externalMacro(module: "ObservationMacros", type: "ObservationIgnoredMacro")

@discardableResult func withObservationTracking<T>(_ f: () -> T, onChange: @escaping () -> Void) -> T {
    let w = Observation.Watch(onChange), old = Observation.Watch.now
    Observation.Watch.now = w; defer { Observation.Watch.now = old }
    return f()
}

/// Dựng nội dung, và dựng lại khi thứ nó đã đọc thay đổi.
struct Tracked<C: View>: View {
    final class Tick: ObservableObject {
        private var watch: Observation.Watch?
        func run(_ f: () -> C) -> C {
            watch?.cancel(); let w = Observation.Watch { [weak self] in self?.objectWillChange.send() }; watch = w
            let old = Observation.Watch.now; Observation.Watch.now = w; defer { Observation.Watch.now = old }
            return f()
        }
        deinit { let w = watch; if Thread.isMainThread { w?.cancel() } else { DispatchQueue.main.async { w?.cancel() } } }
    }
    @StateObject private var tick = Tick()
    @ViewBuilder let make: () -> C
    var body: some View { tick.run(make) }
}

// Nội dung của ba khung nhìn này được dựng sau, ngoài lượt theo dõi của cha, nên phải tự theo dõi.

struct ForEach<D: RandomAccessCollection, I: Hashable, C: View>: View {
    let data: D, id: KeyPath<D.Element, I>, make: (D.Element) -> C
    init(_ d: D, id: KeyPath<D.Element, I>, @ViewBuilder content: @escaping (D.Element) -> C) { data = d; self.id = id; make = content }
    init(_ d: D, @ViewBuilder content: @escaping (D.Element) -> C) where D.Element: Identifiable, I == D.Element.ID { data = d; id = \.id; make = content }
    init(_ d: D, @ViewBuilder content: @escaping (Int) -> C) where D == Range<Int>, I == Int { data = d; id = \.self; make = content }
    func onMove(_ f: @escaping (IndexSet, Int) -> Void) -> some DynamicViewContent { SwiftUI.ForEach(data, id: id) { x in Tracked { make(x) } }.onMove(perform: f) }
    var body: some View { SwiftUI.ForEach(data, id: id) { x in Tracked { make(x) } } }
}
struct GeometryReader<C: View>: View {
    @ViewBuilder let make: (GeometryProxy) -> C
    init(@ViewBuilder content: @escaping (GeometryProxy) -> C) { make = content }
    var body: some View { SwiftUI.GeometryReader { g in Tracked { make(g) } } }
}
struct TimelineView<S: TimelineSchedule, C: View>: View {
    typealias Context = Tempo
    let when: S, make: (Context) -> C
    init(_ s: S, @ViewBuilder content: @escaping (Context) -> C) { when = s; make = content }
    var body: some View { SwiftUI.TimelineView(when) { t in Tracked { make(Tempo(date: t.date)) } } }
}
struct Tempo { let date: Date }

@propertyWrapper @dynamicMemberLookup struct Bindable<T: AnyObject> {
    var wrappedValue: T
    init(wrappedValue: T) { self.wrappedValue = wrappedValue }
    init(_ v: T) { wrappedValue = v }
    var projectedValue: Self { self }
    subscript<V>(dynamicMember k: ReferenceWritableKeyPath<T, V>) -> Binding<V> { let o = wrappedValue; return Binding(get: { o[keyPath: k] }, set: { o[keyPath: k] = $0 }) }
}

#else

extension Seen { @MainActor var body: some View { seen } }

#endif
