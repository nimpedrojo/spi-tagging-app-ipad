import SwiftUI

struct MainMenuView: View {
    @Environment(AppDependencies.self) private var dependencies
    @State private var logoutFailed = false

    var body: some View {
        List {
            if let activeMatch = dependencies.activeMatchStore.activeMatch {
                Section("Partido activo") {
                    NavigationLink {
                        LiveMatchView(matchID: activeMatch.matchId)
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("\(activeMatch.homeTeam) vs \(activeMatch.awayTeam)")
                            Text("\(dependencies.activeMatchStore.statusText()) · \(dependencies.activeMatchStore.formattedElapsed())")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }

            Section("Principal") {
                NavigationLink("Nuevo partido") {
                    NewMatchView()
                }

                NavigationLink("Partidos") {
                    MatchesListView()
                }

                NavigationLink("Configuracion") {
                    ConfigurationView()
                }
            }

            Section("Sesion") {
                Text("Usuario: \(dependencies.sessionStore.currentSession?.username ?? "-")")
                Text("Equipo: \(dependencies.teamConfigurationStore.configuration.teamName.isEmpty ? "Sin configurar" : dependencies.teamConfigurationStore.configuration.teamName)")
            }

            Section {
                Button("Cerrar sesión") {
                    do {
                        try dependencies.sessionStore.clearSession()
                    } catch {
                        logoutFailed = true
                    }
                }
                .foregroundStyle(.red)
            }
        }
        .navigationTitle("Menu")
        .alert("No se pudo cerrar sesión", isPresented: $logoutFailed) {
            Button("Aceptar", role: .cancel) {}
        } message: {
            Text("La sesión sigue abierta. Puedes volver a intentarlo.")
        }
    }
}
