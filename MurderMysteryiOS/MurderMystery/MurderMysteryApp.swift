import SwiftUI

@main
struct MurderMysteryApp: App {
    @StateObject private var gameViewModel = GameViewModel()

    init() {
        print("[App] MurderMysteryApp initializing...")
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(gameViewModel)
                #if os(macOS)
                .frame(minWidth: 375, idealWidth: 390, maxWidth: 430,
                       minHeight: 667, idealHeight: 844, maxHeight: 932)
                #endif
                .onAppear {
                    print("[App] ContentView appeared")
                    print("[App] App state: \(gameViewModel.appState)")
                    print("[App] Available mysteries: \(gameViewModel.availableMysteries.count)")
                    print("[App] LLM available: \(gameViewModel.llmAvailable)")
                }
        }
        #if os(macOS)
        .defaultSize(width: 390, height: 844)
        .windowResizability(.contentSize)
        #endif
    }
}

struct ContentView: View {
    @EnvironmentObject var gameViewModel: GameViewModel

    var body: some View {
        Group {
            switch gameViewModel.appState {
            case .mysterySelection:
                MysterySelectionView()
            case .playing:
                MainGameView()
            case .accusation:
                AccusationView()
            case .gameOver:
                GameOverView()
            }
        }
        .animation(.easeInOut, value: gameViewModel.appState)
    }
}

#Preview {
    ContentView()
        .environmentObject(GameViewModel())
}
