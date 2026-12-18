import AVFoundation
import Foundation
import Testing
@testable import FreefallClient

@Test func sharedPlayerDoesNotStartStoppedEngine() {
    let engine = AVAudioEngine()
    let player = VoicePlayer(engine: engine)
    player.play(Data(repeating: 0, count: 480))
    #expect(!engine.isRunning)
    #expect(!player.started)
}

@Test func stoppingSharedPlayerKeepsEngineRunning() throws {
    let engine = AVAudioEngine()
    let format = AVAudioFormat(standardFormatWithSampleRate: 48000, channels: 1)!
    try engine.enableManualRenderingMode(.offline, format: format, maximumFrameCount: 4096)
    try engine.start()
    defer { engine.stop() }
    let player = VoicePlayer(engine: engine)
    player.play(Data(repeating: 0, count: 480))
    #expect(player.started)
    player.stop()
    #expect(!player.started)
    #expect(engine.isRunning)
    let nodeCount = engine.attachedNodes.count
    player.play(Data(repeating: 0, count: 480))
    #expect(player.started)
    #expect(engine.attachedNodes.count == nodeCount)
    player.stop()
    engine.stop()
    try engine.start()
    player.play(Data(repeating: 0, count: 480))
    #expect(player.started)
    #expect(engine.attachedNodes.count == nodeCount)
    player.stop()
}