import SwiftUI

struct MatchDetailView: View {
    @Environment(AppDependencies.self) private var dependencies
    let matchID: String

    @State private var bundle: MatchExportBundle?
    @State private var isLoading = false
    @State private var errorMessage: String?

    var body: some View {
        Group {
            if isLoading {
                ProgressView("Cargando partido...")
            } else if let errorMessage {
                ContentUnavailableView("Error", systemImage: "exclamationmark.triangle", description: Text(errorMessage))
            } else if let bundle {
                List {
                    Section("Meta") {
                        Text("\(bundle.meta.teams.home) vs \(bundle.meta.teams.away)")
                        Text("Marcador: \(bundle.meta.score.home) - \(bundle.meta.score.away)")
                        Text("Periodo actual exportado: \(bundle.events.last?.period ?? "-")")
                    }

                    Section("Eventos") {
                        ForEach(Array(bundle.events.enumerated()), id: \.offset) { index, event in
                            VStack(alignment: .leading) {
                                Text("\(index + 1). \((event.selections["evento"]?.first) ?? "Evento")")
                                Text("Equipo: \((event.selections["equipo"]?.first) ?? "-")")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle("Detalle")
        .task { await load() }
    }

    @MainActor
    private func load() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            bundle = try await dependencies.matchService.exportMatch(matchId: matchID)
        } catch let error as APIError {
            errorMessage = error.displayMessage
        } catch {
            errorMessage = "Error no controlado"
        }
    }
}
