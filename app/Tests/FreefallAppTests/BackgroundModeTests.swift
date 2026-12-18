import AppKit
import Testing
@testable import FreefallApp

@MainActor
@Test func persistedModesStartInBackground() throws {
    _ = NSApplication.shared
    let suite = "ai.freefall.background-mode-tests"
    let store = try #require(UserDefaults(suiteName: suite))
    store.removePersistentDomain(forName: suite)
    defer { store.removePersistentDomain(forName: suite) }
    for oldMode in ["dry-run", "drive", "guide", "background"] {
        store.set(oldMode, forKey: "mode")
        #expect(AppState(store: store).mode == .background)
    }
}
