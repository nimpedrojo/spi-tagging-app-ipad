import SwiftUI

struct MatchDetailView: View {
    let match: LocalMatchState

    var body: some View {
        List {
            Section("Partido finalizado") {
                LabeledContent("Local", value: match.home.name)
                LabeledContent("Visitante", value: match.away.name)
                LabeledContent("Tiempo total", value: LiveMatchView.timeLabel(match.elapsedMs))
                if let closedAt = match.closedAt { Text(closedAt.formatted(date: .abbreviated, time: .shortened)) }
            }
            if !match.periods.isEmpty {
                Section("Periodos") {
                    ForEach(match.periods, id: \.id) { period in
                        LabeledContent("\(period.id) · \(period.ownAttackDirection.label)",
                                       value: LiveMatchView.timeLabel((period.endMatchElapsedMs ?? match.elapsedMs) - period.startMatchElapsedMs))
                    }
                }
            }
        }
        .navigationTitle("Resultado del reloj")
    }
}
