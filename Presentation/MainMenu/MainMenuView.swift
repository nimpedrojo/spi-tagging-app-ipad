import SwiftUI

struct MainMenuView: View {
    @Environment(AppDependencies.self) private var dependencies

    var body: some View {
        List {
            if let match = dependencies.matches.current {
                Section("Partido abierto") {
                    NavigationLink(value: match.id) {
                        VStack(alignment: .leading) {
                            Text("Reanudar partido")
                            Text("\(match.home.name) · \(match.away.name)")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .accessibilityIdentifier("resume-local-match")
                }
            }
            Section {
                NavigationLink("Nuevo partido") { NewMatchView() }
                NavigationLink("Partidos finalizados") { MatchesListView() }
                NavigationLink("Configuración") { ConfigurationView() }
                NavigationLink("Recuperación legada") { LegacyRecoveryView() }
            }
        }
        .navigationTitle("SoccerTag")
    }
}
