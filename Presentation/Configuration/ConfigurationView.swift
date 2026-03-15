import SwiftUI

struct ConfigurationView: View {
    @Environment(AppDependencies.self) private var dependencies
    @State private var teamName = ""
    @State private var players: [ConfiguredPlayer] = []
    @State private var statusMessage: String?
    @State private var isSaving = false

    var body: some View {
        Form {
            Section("Equipo propio") {
                TextField("Nombre del equipo", text: $teamName)
            }

            Section("Jugadores") {
                ForEach($players) { $player in
                    VStack(alignment: .leading) {
                        TextField("Nombre", text: $player.name)
                        TextField("Dorsal", text: $player.number)
                            .keyboardType(.numberPad)
                        Toggle("Titular", isOn: $player.isStarter)
                    }
                }
                .onDelete { offsets in
                    players.remove(atOffsets: offsets)
                }

                Button("Añadir jugador") {
                    players.append(ConfiguredPlayer(name: "", number: "", isStarter: false))
                }
            }

            Section("Persistencia") {
                Button(isSaving ? "Guardando..." : "Guardar configuracion") {
                    Task { await save() }
                }
                .disabled(isSaving || teamName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                if let statusMessage {
                    Text(statusMessage)
                        .foregroundStyle(.secondary)
                }

                Text("El roster se guarda localmente y se intenta sincronizar con `POST /api/user/team` si hay sesion.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle("Configuracion")
        .onAppear {
            let current = dependencies.teamConfigurationStore.configuration
            teamName = current.teamName
            players = current.players
        }
    }

    @MainActor
    private func save() async {
        isSaving = true
        defer { isSaving = false }

        let filteredPlayers = players.filter {
            !$0.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
            !$0.number.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }

        let configuration = TeamConfiguration(
            teamName: teamName.trimmingCharacters(in: .whitespacesAndNewlines),
            players: filteredPlayers
        )
        dependencies.teamConfigurationStore.setConfiguration(configuration)

        guard let userId = dependencies.sessionStore.currentSession?.userId else {
            statusMessage = "Configuracion guardada localmente"
            return
        }

        do {
            try await dependencies.catalogService.saveUserTeam(userId: userId, configuration: configuration)
            statusMessage = "Configuracion guardada localmente y sincronizada"
        } catch let error as APIError {
            statusMessage = "Guardado local. Sync pendiente: \(error.displayMessage)"
        } catch {
            statusMessage = "Guardado local. Sync pendiente"
        }
    }
}
