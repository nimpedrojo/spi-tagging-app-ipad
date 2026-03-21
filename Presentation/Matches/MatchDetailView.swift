import SwiftUI
import UIKit

struct MatchDetailView: View {
    @Environment(AppDependencies.self) private var dependencies
    let matchID: String

    @State private var bundle: MatchExportBundle?
    @State private var bundleJSON: String?
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var didCopyJSON = false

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
                                Text("Jugador: \((event.selections["jugador"]?.first) ?? "-") · Zona: \((event.selections["zona"]?.first) ?? "-")")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }

                    if let bundleJSON {
                        Section("JSON") {
                            VStack(alignment: .leading, spacing: 12) {
                                Button(didCopyJSON ? "JSON COPIADO" : "COPIAR JSON") {
                                    UIPasteboard.general.string = bundleJSON
                                    didCopyJSON = true
                                }
                                .font(.system(.subheadline, design: .rounded).weight(.bold))
                                .buttonStyle(.borderedProminent)

                                ScrollView([.horizontal, .vertical]) {
                                    Text(bundleJSON)
                                        .font(.system(.caption, design: .monospaced))
                                        .frame(maxWidth: .infinity, minHeight: 260, alignment: .topLeading)
                                        .textSelection(.enabled)
                                }
                                .padding(12)
                                .background(Color(.secondarySystemBackground))
                                .clipShape(RoundedRectangle(cornerRadius: 10))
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
        didCopyJSON = false
        defer { isLoading = false }

        do {
            let loadedBundle = try await dependencies.matchService.exportMatch(matchId: matchID)
            bundle = loadedBundle
            bundleJSON = makeBundleJSON(loadedBundle)
        } catch let error as APIError {
            errorMessage = error.displayMessage
        } catch {
            errorMessage = "Error no controlado"
        }
    }

    private func makeBundleJSON(_ bundle: MatchExportBundle) -> String? {
        let jsonObject: [String: Any] = [
            "meta": [
                "matchId": bundle.meta.matchId,
                "createdAt": bundle.meta.createdAt,
                "teams": [
                    "home": bundle.meta.teams.home,
                    "away": bundle.meta.teams.away
                ],
                "playsAs": bundle.meta.playsAs,
                "score": [
                    "home": bundle.meta.score.home,
                    "away": bundle.meta.score.away
                ],
                "configVersion": bundle.meta.configVersion
            ],
            "lineup": [
                "ownTeam": [
                    "starting": bundle.lineup.ownTeam.starting,
                    "bench": bundle.lineup.ownTeam.bench
                ]
            ],
            "events": bundle.events.map { event in
                [
                    "matchId": event.matchId,
                    "period": event.period,
                    "tMatchMs": event.tMatchMs,
                    "tWall": event.tWall,
                    "selections": event.selections,
                    "notes": event.notes as Any
                ]
            }
        ]

        guard JSONSerialization.isValidJSONObject(jsonObject),
              let data = try? JSONSerialization.data(withJSONObject: jsonObject, options: [.prettyPrinted, .sortedKeys]),
              let text = String(data: data, encoding: .utf8) else {
            return nil
        }

        return text
    }
}
