import SwiftUI

struct MatchDetailView: View {
    @Environment(AppDependencies.self) private var dependencies
    let match: LocalMatchState
    var showsSummary = true
    @State private var refreshedMatch: LocalMatchState?
    @State private var timeline: LocalTimeline?
    @State private var error: String?

    var body: some View {
        let displayed = refreshedMatch ?? match
        List {
            if showsSummary {
                Section(displayed.phase == .closed ? "Partido finalizado" : "Partido abierto") {
                    if let timeline { MatchScoreboard(match: displayed, timeline: timeline, clock: { displayed.elapsedMs }) }
                    if let closedAt = displayed.closedAt { Text(closedAt.formatted(date: .abbreviated, time: .shortened)) }
                    exportLink
                }
                if !displayed.periods.isEmpty {
                    Section("Periodos") {
                        ForEach(displayed.periods, id: \.id) { period in
                            LabeledContent("\(period.id) · \(period.ownAttackDirection.label)",
                                           value: LiveMatchView.timeLabel((period.endMatchElapsedMs ?? displayed.elapsedMs) - period.startMatchElapsedMs))
                        }
                    }
                }
            }
            Section("Cronología") {
                if let error { Text(error).foregroundStyle(.red) }
                if let timeline, timeline.events.isEmpty { Text("Sin eventos") }
                if let timeline {
                    ForEach(timeline.events) { event in
                        NavigationLink {
                            eventDetail(event, timeline: timeline)
                        } label: {
                            eventRow(event)
                                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                                .contentShape(Rectangle())
                        }
                        .accessibilityIdentifier("event-sequence-\(event.sequence)")
                    }
                }
            }
            if !showsSummary { Section { exportLink } }
        }
        .navigationTitle(showsSummary ? "Detalle del partido" : "Cronología")
        .onAppear {
            do {
                let snapshot = try dependencies.matches.exportSnapshot(matchID: match.id)
                refreshedMatch = snapshot.match
                timeline = snapshot.timeline
                error = nil
            }
            catch { self.error = error.localizedDescription }
        }
    }

    private var exportLink: some View {
        NavigationLink { MatchExportView(matchID: match.id) } label: {
            Label("Exportar partido", systemImage: "square.and.arrow.up").frame(minHeight: 44)
        }
        .accessibilityIdentifier("export-local-match")
    }

    @ViewBuilder private func eventDetail(_ event: LocalEventValue, timeline: LocalTimeline) -> some View {
        if let voided = event.voidedAt {
            List {
                eventRow(event)
                if let captured = event.capturedAt { LabeledContent("Capturado", value: captured.formatted()) }
                LabeledContent("Anulado", value: voided.formatted())
            }
            .navigationTitle("Evento anulado")
        } else {
            EventEditView(event: event, match: match, timeline: timeline) { details, correction, prior, companion in
                self.timeline = try dependencies.matches.editEvent(matchID: match.id, event: event, details: details,
                                                                 correction: correction,
                                                                 priorCompanionID: prior, companionID: companion)
            }
        }
    }

    private func eventRow(_ event: LocalEventValue) -> some View {
        let label = LocalCatalog.events.first { $0.id == event.typeCode }?.name ?? event.typeCode
        let team = [match.home, match.away].first { $0.id == event.teamId }
        return VStack(alignment: .leading) {
            Text("\(event.sequence) · \(label)").font(.headline)
            Text("\(event.periodId) · \(LiveMatchView.timeLabel(event.periodElapsedMs)) · \(team?.name ?? "General")")
            if let zone = event.details.zone { Text("Zona \(zone.code)") }
            if let player = team?.players.first(where: { $0.id == event.details.playerId }) { Text("\(player.shirtNumber) · \(player.name)") }
            if let dorsal = event.details.attributes.observedShirtNumber { Text("Dorsal observado \(dorsal)") }
            if let text = event.details.attributes.text { Text(text) }
            if let notes = event.details.notes { Text(notes) }
            if event.updatedAt != nil { Text("Editado") }
            if !event.corrections.isEmpty { Text("Rectificado") }
            if event.voidedAt != nil { Text("Anulado") }
        }
    }
}
