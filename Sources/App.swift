import SwiftUI
import SwiftData

@main
struct EFootballTrackerApp: App {
    @AppStorage("theme") private var theme = "dark"
    let container: ModelContainer

    @MainActor init() {
        do {
            container = try ModelContainer(for: Player.self, Pack.self, CoinTx.self, Reward.self, Spin.self)
        } catch {
            fatalError("Database could not be opened: \(error)")
        }
        SampleData.seedIfNeeded(container.mainContext)
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .preferredColorScheme(theme == "system" ? nil : (theme == "light" ? .light : .dark))
                .tint(Color.gold)
        }
        .modelContainer(container)
    }
}

struct RootView: View {
    var body: some View {
        TabView {
            DashboardView().tabItem { Label("Home", systemImage: "house.fill") }
            PlayersView().tabItem { Label("Players", systemImage: "person.3.fill") }
            PacksView().tabItem { Label("Packs", systemImage: "timer") }
            CoinsView().tabItem { Label("Coins", systemImage: "dollarsign.circle.fill") }
            MoreView().tabItem { Label("Spins & AI", systemImage: "sparkles") }
        }
    }
}
