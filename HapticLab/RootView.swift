import SwiftUI

struct RootView: View {
    @EnvironmentObject private var engine: HapticEngine

    var body: some View {
        TabView {
            PresetsView()
                .tabItem { Label("玩法", systemImage: "square.grid.2x2.fill") }
            StudioView()
                .tabItem { Label("节奏", systemImage: "slider.horizontal.3") }
            PadView()
                .tabItem { Label("画板", systemImage: "hand.draw.fill") }
            MorseView()
                .tabItem { Label("电码", systemImage: "dot.radiowaves.left.and.right") }
            LibraryView()
                .tabItem { Label("我的", systemImage: "tray.full.fill") }
        }
        .tint(.orange)
        .onDisappear { engine.stopAll() }
    }
}