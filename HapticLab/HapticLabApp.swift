import SwiftUI

@main
struct HapticLabApp: App {
    @StateObject private var engine = HapticEngine.shared
    @StateObject private var store = PatternStore.shared
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(engine)
                .environmentObject(store)
                .preferredColorScheme(.dark)
        }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active {
                engine.stopAll()
            }
        }
    }
}