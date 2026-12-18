import Foundation
import Testing
@testable import FreefallClient
import FreefallCore

private final class PreviewStream: OnDevicePreview {
    var chunks: [Data] = []
    var cancelled = false
    let callback: (String) -> Void
    init(_ callback: @escaping (String) -> Void) { self.callback = callback }
    func append(_ pcm: Data) { chunks.append(pcm) }
    func cancel() { cancelled = true }
    func emit(_ text: String) { callback(text) }
}

private final class PreviewRecognizer: OnDeviceRecognizer {
    var streams: [PreviewStream] = []
    var authorizationCalls = 0
    func supportsOnDevice(_ locale: Locale) -> Bool { true }
    func authorize() async -> Bool { authorizationCalls += 1; return true }
    func transcribe(_ pcm: Data, locale: Locale) async throws -> String { "final" }
    func preview(locale: Locale, onText: @escaping (String) -> Void) -> OnDevicePreview? {
        let stream = PreviewStream(onText)
        streams.append(stream)
        return stream
    }
}

private func drainPreviewCallbacks() async {
    await withCheckedContinuation { (c: CheckedContinuation<Void, Never>) in
        DispatchQueue.main.async { c.resume() }
    }
}

@Suite struct TalkPreviewTests {
    @Test func requestIsPartialAndOnDeviceOnly() {
        let request = AppleOnDeviceSpeech.previewRequest()
        #expect(request.requiresOnDeviceRecognition)
        #expect(request.shouldReportPartialResults)
    }

    @Test @MainActor func displayOnlyAndLateCallbacksAreDiscarded() async throws {
        let recognizer = PreviewRecognizer()
        var cfg = SessionConfig()
        cfg.mode = .dryRun
        cfg.inputTap = false
        cfg.captureEnabled = false
        cfg.onDeviceSpeech = recognizer
        let overlay = OverlayController()
        let session = ClientSession(config: cfg, overlay: overlay)
        var sent: [Envelope] = []
        session.connection.sentTap = { sent.append($0) }
        session.beginTalk()
        let first = try #require(recognizer.streams.first)
        let pcm = Data([1, 0, 2, 0])
        session.sendAudio(pcm, seq: 1)
        #expect(first.chunks == [pcm])
        first.emit("partial")
        await drainPreviewCallbacks()
        #expect(overlay.model.bubble?.text == "partial")
        #expect(!sent.contains { $0.type == EventType.inputTextAppend })
        #expect(recognizer.authorizationCalls == 0)

        first.emit("late")
        session.endAudio()
        await drainPreviewCallbacks()
        #expect(first.cancelled)
        #expect(overlay.model.bubble == nil)
        session.sendAudio(pcm, seq: 2)
        #expect(first.chunks == [pcm])

        session.beginTalk()
        let second = try #require(recognizer.streams.last)
        first.emit("old")
        second.emit("new")
        await drainPreviewCallbacks()
        #expect(overlay.model.bubble?.text == "new")
        second.emit("cancelled")
        session.cancelTalk()
        await drainPreviewCallbacks()
        #expect(second.cancelled)
        #expect(overlay.model.bubble == nil)
        #expect(!sent.contains { $0.type == EventType.inputTextAppend })
        session.close()
    }
}

@Test @MainActor func livePreviewClearsOnStopAndIgnoresLateEvents() {
    var cfg = SessionConfig()
    cfg.mode = .dryRun
    cfg.inputTap = false
    cfg.captureEnabled = false
    let overlay = OverlayController()
    let session = ClientSession(config: cfg, overlay: overlay)
    func preview(_ text: String) -> Envelope {
        let data: JSONValue = ["role": .string("user"), "text": .string(text), "final": .bool(false), "preview": .bool(true)]
        return Envelope(type: EventType.liveTranscript, ts: 0, data: data)
    }
    session.startLive()
    session.handle(preview("partial"))
    #expect(overlay.model.bubble?.text == "partial")
    session.stopLive()
    #expect(overlay.model.bubble == nil)
    session.handle(preview("late"))
    #expect(overlay.model.bubble == nil)
    session.startLive()
    session.handle(preview("another"))
    let confirmed: JSONValue = ["role": .string("user"), "text": .string("confirmed"), "final": .bool(true)]
    session.handle(Envelope(type: EventType.liveTranscript, ts: 0, data: confirmed))
    session.stopLive()
    #expect(overlay.model.bubble?.text == "confirmed")
    session.close()
}
