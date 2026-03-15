import SwiftUI
import SwiftData

@main
struct SoccerTagiPadApp: App {
    @Environment(\.scenePhase) private var scenePhase
    private let dependencies = AppDependencies.bootstrap()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(dependencies)
                .task {
                    await dependencies.sessionStore.loadSession()
                    dependencies.teamConfigurationStore.load()
                    dependencies.activeMatchStore.load()
                }
                .onChange(of: scenePhase) { _, newPhase in
                    if newPhase == .active {
                        dependencies.activeMatchStore.load()
                        if let matchId = dependencies.activeMatchStore.activeMatch?.matchId {
                            dependencies.pendingEventStore.load(matchId: matchId)
                            Task {
                                await dependencies.pendingEventStore.retryPendingEvents(matchId: matchId)
                            }
                        }
                    }
                }
        }
        .modelContainer(dependencies.persistence.container)
    }
}
