import SwiftUI

struct NewMatchView: View {
    private struct PendingMatch {
        let id: String
        let ownTeam: String
        let opponent: String
        let playsAs: String
        let startedAt = Date.now
    }

    @Environment(AppDependencies.self) private var dependencies
    @State private var ownTeamName = ""
    @State private var opponentName = ""
    @State private var playsAs = "home"
    @State private var errorMessage: String?
    @State private var isCreating = false
    @State private var createdMatchID: String?
    @State private var pendingMatch: PendingMatch?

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
            .disabled(isCreating || pendingMatch != nil)

            Section("Accion") {
                Button(isCreating ? "Guardando..." : pendingMatch == nil ? "Iniciar partido" : "Reintentar guardado") {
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
        guard !isCreating else { return }
        isCreating = true
        errorMessage = nil
        defer { isCreating = false }

        if pendingMatch == nil {
            let ownTeam = ownTeamName.trimmingCharacters(in: .whitespacesAndNewlines)
            let opponent = opponentName.trimmingCharacters(in: .whitespacesAndNewlines)
            let side = playsAs
            do {
                let result = try await dependencies.matchService.createMatch(
                    CreateMatchInput(
                        home: ownTeam, away: opponent, playsAs: side, seasonId: nil,
                        date: nil, venue: nil, round: nil, teamId: nil, opponentName: nil, lineup: []
                    )
                )
                pendingMatch = PendingMatch(id: result.matchId, ownTeam: ownTeam, opponent: opponent, playsAs: side)
            } catch let error as APIError {
                errorMessage = error.displayMessage
                return
            } catch {
                errorMessage = "No se pudo crear el partido en el servidor."
                return
            }
        }

        guard let pendingMatch else { return }
        do {
            try dependencies.activeMatchStore.saveNewMatch(
                matchId: pendingMatch.id,
                homeTeam: pendingMatch.ownTeam,
                awayTeam: pendingMatch.opponent,
                playsAs: pendingMatch.playsAs,
                startedAt: pendingMatch.startedAt
            )
            self.pendingMatch = nil
            createdMatchID = pendingMatch.id
        } catch {
            errorMessage = "El servidor creó el partido, pero no se pudo guardar en este dispositivo. Reintenta el guardado."
        }
    }
}
