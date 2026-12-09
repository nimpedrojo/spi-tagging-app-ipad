import SwiftUI

struct MatchesListView: View {
    @Environment(AppDependencies.self) private var dependencies
    @State private var matches: [LocalMatchState] = []
    @State private var error: String?

    var body: some View {
        List {
            if let error {
                Text(error).foregroundStyle(.red)
            } else if matches.isEmpty {
                ContentUnavailableView("Sin partidos finalizados", systemImage: "sportscourt")
            }
            ForEach(matches) { match in
                NavigationLink { MatchDetailView(match: match) } label: {
                    VStack(alignment: .leading) {
                        Text("\(match.home.name) · \(match.away.name)")
                        Text(match.createdAt.formatted(date: .abbreviated, time: .shortened))
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .navigationTitle("Partidos finalizados")
        .onAppear {
            do { matches = try dependencies.matches.history(); error = nil }
            catch { self.error = "No se pudieron leer los partidos finalizados." }
        }
    }
}

struct LegacyRecoveryView: View {
    @Environment(AppDependencies.self) private var dependencies
    @State private var items: [LegacyRecoveryItem] = []
    @State private var error = false

    var body: some View {
        List {
            if error {
                Text("No se pudieron leer los datos legados.").foregroundStyle(.red)
            } else if items.isEmpty {
                ContentUnavailableView("Sin datos legados", systemImage: "archivebox")
            }
            ForEach(items) { item in
                NavigationLink(item.title) {
                    List {
                        Text(item.reason)
                        LabeledContent("Procedencia", value: item.id)
                        if let matchID = item.matchID { LabeledContent("ID de partido", value: matchID) }
                        if let text = String(data: item.payload, encoding: .utf8) { Text(text).textSelection(.enabled) }
                    }
                    .navigationTitle(item.title)
                }
            }
        }
        .navigationTitle("Recuperación legada")
        .onAppear {
            do { items = try dependencies.matches.recoveryItems(); error = false } catch { self.error = true }
        }
    }
}
