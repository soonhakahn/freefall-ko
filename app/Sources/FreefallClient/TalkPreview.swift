import Foundation

/// A display-only push-to-talk preview. It never submits recognized text.
public protocol OnDevicePreview: AnyObject {
    func append(_ pcm: Data)
    func cancel()
}

extension OnDeviceRecognizer {
    public func preview(locale: Locale, onText: @escaping (String) -> Void) -> OnDevicePreview? { nil }
}

/// Main thread owns the lifecycle; the microphone may append from another thread.
final class TalkPreview: @unchecked Sendable {
    private let lock = NSLock()
    private var generation: UInt64 = 0
    private var active = false
    private var stream: OnDevicePreview?

    func start(_ recognizer: OnDeviceRecognizer?, locale: Locale, onText: @escaping (String) -> Void) {
        stop()
        let token = lock.withLock { generation &+= 1; active = true; return generation }
        let next = recognizer?.preview(locale: locale) { [weak self] text in
            DispatchQueue.main.async {
                guard let self, self.lock.withLock({ self.active && self.generation == token }) else { return }
                if !text.isEmpty { onText(text) }
            }
        }
        let installed = lock.withLock { () -> Bool in
            guard active, generation == token else { return false }
            stream = next
            return true
        }
        if !installed { next?.cancel() }
    }

    func append(_ pcm: Data) {
        lock.withLock { stream?.append(pcm) }
    }

    func stop() {
        let old = lock.withLock { () -> OnDevicePreview? in
            active = false
            generation &+= 1
            defer { stream = nil }
            return stream
        }
        old?.cancel()
    }
}
