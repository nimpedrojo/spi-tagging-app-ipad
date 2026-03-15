import SwiftUI

struct MatchesListView: View {
    @Environment(AppDependencies.self) private var dependencies
    @State private var matches: [MatchSummary] = []
    @State private var isLoading = false
    @State private var errorMessage: String?

    var body: some View {
        Group {
            if isLoading {
                ProgressView("Cargando partidos...")
            } else if let errorMessage {
                ContentUnavailableView(
                    "No se pudieron cargar partidos",
                    systemImage: "exclamationmark.triangle",
                    description: Text(errorMessage)
                )
            } else if matches.isEmpty {
                ContentUnavailableView(
                    "Sin partidos",
                    systemImage: "list.bullet.rectangle",
                    description: Text("El backend soporta listado real, pero no hay partidos visibles ahora.")
                )
            } else {
                List(matches, id: \.matchId) { match in
                    NavigationLink {
                        MatchDetailView(matchID: match.matchId)
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("\(match.homeTeam) vs \(match.awayTeam)")
                            Text(match.matchId)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text(match.createdAt)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
        .navigationTitle("Partidos")
        .task { await loadMatches() }
        .refreshable { await loadMatches() }
    }

    @MainActor
    private func loadMatches() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            matches = try await dependencies.matchService.listMatches()
        } catch let error as APIError {
            errorMessage = error.displayMessage
        } catch {
            errorMessage = "Error no controlado"
        }
    }
}
