import SwiftUI

struct MainMenuView: View {
    @Environment(AppDependencies.self) private var dependencies

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Image(systemName: "sportscourt.fill").font(.title2).accessibilityHidden(true)
                    Text(dependencies.matches.settings.team.teamName.isEmpty ? "Tu equipo" : dependencies.matches.settings.team.teamName)
                        .font(.title.bold())
                    Text("Partidos guardados en este dispositivo").font(.subheadline)
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .foregroundStyle(.white)
                .background(Color(red: 0.055, green: 0.15, blue: 0.13), in: RoundedRectangle(cornerRadius: 12))
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
            }
            if let match = dependencies.matches.current {
                Section("Partido abierto") {
                    NavigationLink(value: match.id) {
                        VStack(alignment: .leading) {
                            Label("Reanudar partido", systemImage: "play.fill").font(.headline)
                            Text("\(match.home.name) · \(match.away.name)")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        .frame(minHeight: 44)
                    }
                    .accessibilityIdentifier("resume-local-match")
                }
            }
            Section {
                NavigationLink { NewMatchView() } label: { action("Nuevo partido", icon: "plus.circle") }
                NavigationLink { MatchesListView() } label: { action("Partidos finalizados", icon: "clock.arrow.circlepath") }
                NavigationLink { ConfigurationView() } label: { action("Configuración", icon: "person.3") }
                NavigationLink { LegacyRecoveryView() } label: { action("Recuperación legada", icon: "archivebox") }
            }
        }
        .navigationTitle("SoccerTag")
    }

    private func action(_ label: String, icon: String) -> some View {
        Label(label, systemImage: icon).frame(minHeight: 44)
    }
}
