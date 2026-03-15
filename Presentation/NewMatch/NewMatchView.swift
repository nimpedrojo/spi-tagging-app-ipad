import SwiftUI

struct NewMatchView: View {
    @Environment(AppDependencies.self) private var dependencies
    @State private var ownTeamName = ""
    @State private var opponentName = ""
    @State private var playsAs = "home"
    @State private var errorMessage: String?
    @State private var isCreating = false
    @State private var createdMatchID: String?

    var body: some View {
        Form {
            Section("Partido") {
                TextField("Equipo propio", text: $ownTeamName)
                TextField("Equipo rival", text: $opponentName)
                Picker("Jugamos como", selection: $playsAs) {
                    Text("Local").tag("home")
                    Text("Visitante").tag("away")
                }
                .pickerStyle(.segmented)
            }

            Section("Accion") {
                Button(isCreating ? "Creando..." : "Iniciar partido") {
                    Task { await createMatch() }
                }
                .disabled(isCreating || ownTeamName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || opponentName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                if let errorMessage {
                    Text(errorMessage)
                        .foregroundStyle(.red)
                }
            }

            Section("Configuracion local") {
                Text("Se usa el nombre del equipo configurado localmente si existe.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle("Nuevo partido")
        .navigationDestination(item: $createdMatchID) { matchID in
            LiveMatchView(matchID: matchID)
        }
        .onAppear {
            if ownTeamName.isEmpty {
                ownTeamName = dependencies.teamConfigurationStore.configuration.teamName
            }
        }
    }

    @MainActor
    private func createMatch() async {
        isCreating = true
        errorMessage = nil
        defer { isCreating = false }

        do {
            let result = try await dependencies.matchService.createMatch(
                CreateMatchInput(
                    home: ownTeamName.trimmingCharacters(in: .whitespacesAndNewlines),
                    away: opponentName.trimmingCharacters(in: .whitespacesAndNewlines),
                    playsAs: playsAs,
                    seasonId: nil,
                    date: nil,
                    venue: nil,
                    round: nil,
                    teamId: nil,
                    opponentName: nil,
                    lineup: []
                )
            )
            dependencies.activeMatchStore.saveNewMatch(
                matchId: result.matchId,
                homeTeam: ownTeamName.trimmingCharacters(in: .whitespacesAndNewlines),
                awayTeam: opponentName.trimmingCharacters(in: .whitespacesAndNewlines),
                playsAs: playsAs
            )
            createdMatchID = result.matchId
        } catch let error as APIError {
            errorMessage = error.displayMessage
        } catch {
            errorMessage = "Error no controlado"
        }
    }
}
