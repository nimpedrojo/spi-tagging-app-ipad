import SwiftUI

struct MatchDetailView: View {
    @Environment(AppDependencies.self) private var dependencies
    let match: LocalMatchState
    @State private var timeline: LocalTimeline?
    @State private var editing: LocalEventValue?
    @State private var error: String?

    var body: some View {
        List {
            Section(match.phase == .closed ? "Partido finalizado" : "Partido abierto") {
                LabeledContent("Local", value: match.home.name)
                LabeledContent("Visitante", value: match.away.name)
                LabeledContent("Tiempo total", value: LiveMatchView.timeLabel(match.elapsedMs))
                if let timeline { LabeledContent("Marcador", value: "\(timeline.home.goals) – \(timeline.away.goals)") }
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
            Section("Cronología") {
                if let error { Text(error).foregroundStyle(.red) }
                if let timeline, timeline.events.isEmpty { Text("Sin eventos") }
                ForEach(timeline?.events ?? []) { event in
                    Button { editing = event } label: { eventRow(event) }
                        .buttonStyle(.plain)
                        .frame(minHeight: 44)
                        .accessibilityIdentifier("event-sequence-\(event.sequence)")
                }
            }
        }
        .navigationTitle("Detalle del partido")
        .onAppear {
            do { timeline = try dependencies.matches.timeline(matchID: match.id); error = nil }
            catch { self.error = error.localizedDescription }
        }
        .sheet(item: $editing) { event in
            if let timeline {
                if event.voidedAt == nil {
                    EventEditView(event: event, match: match, timeline: timeline) { details, prior, companion in
                        self.timeline = try dependencies.matches.editEvent(matchID: match.id, event: event, details: details,
                                                                         priorCompanionID: prior, companionID: companion)
                    }
                } else {
                    NavigationStack {
                        List {
                            eventRow(event)
                            if let captured = event.capturedAt { LabeledContent("Capturado", value: captured.formatted()) }
                            if let voided = event.voidedAt { LabeledContent("Anulado", value: voided.formatted()) }
                        }
                        .navigationTitle("Evento anulado")
                        .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cerrar") { editing = nil } } }
                    }
                }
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
            if event.voidedAt != nil { Text("Anulado") }
        }
    }
}
