import SwiftUI
import MomentumCore

@main
struct MomentumApp: App {
    @StateObject private var state: AppState

    init() {
        let storeURL = FileManager.default
            .urls(for: .applicationSupportDirectory, in: .userDomainMask)
            .first!
            .appendingPathComponent("Momentum", isDirectory: true)
        try? FileManager.default.createDirectory(at: storeURL, withIntermediateDirectories: true)
        let dbURL = storeURL.appendingPathComponent("momentum.sqlite")
        do {
            let store = try SQLiteStore(databaseURL: dbURL)
            _state = StateObject(wrappedValue: AppState(store: store))
        } catch {
            let fallbackURL = URL(fileURLWithPath: ":memory:")
            let store = try! SQLiteStore(databaseURL: fallbackURL)
            _state = StateObject(wrappedValue: AppState(store: store))
        }
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(state)
                .task { state.load() }
        }
        .commands {
            CommandMenu("Momentum") {
                Button("New Client") {
                    state.addClient(name: "New Client", contact: "")
                }
                .keyboardShortcut("n", modifiers: [.command])
            }
        }
    }
}

struct ContentView: View {
    @EnvironmentObject var state: AppState

    var body: some View {
        NavigationSplitView {
            DashboardView()
        } detail: {
            if let client = state.selectedClient {
                ClientProfileView(client: client)
            } else {
                EmptyStateView()
            }
        }
    }
}
