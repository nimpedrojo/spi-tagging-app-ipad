import SwiftUI

struct PitchZonePicker: View {
    let select: (LocalEvent.Zone) -> Void
    @State private var numberedCells = false

    var body: some View {
        VStack(alignment: .leading) {
            Button(numberedCells ? "Volver al campo" : "Elegir zona por número") { numberedCells.toggle() }
                .buttonStyle(.borderless)
                .frame(minHeight: 44)
            if numberedCells {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4)) {
                    ForEach(LocalCatalog.zones.flatMap { $0 }, id: \.self) { code in
                        Button {
                            if let zone = PitchGeometry.center(of: String(code)) { select(zone) }
                        } label: {
                            Text("\(code)").frame(maxWidth: .infinity, minHeight: 44)
                        }
                        .buttonStyle(.bordered)
                        .accessibilityLabel("Zona \(code)")
                    }
                }
            } else {
                Rectangle().fill(Color(red: 0.13, green: 0.36, blue: 0.24))
                    .aspectRatio(4.0 / 3.0, contentMode: .fit)
                    .overlay {
                        GeometryReader { frame in
                            VStack(spacing: 0) {
                                ForEach(LocalCatalog.zones, id: \.self) { row in
                                    HStack(spacing: 0) {
                                        ForEach(row, id: \.self) { number in
                                            Text("\(number)")
                                                .frame(width: frame.size.width / 4, height: frame.size.height / 3)
                                                .border(.white.opacity(0.65))
                                        }
                                    }
                                }
                            }
                            .foregroundStyle(.white)
                            .contentShape(Rectangle())
                            .gesture(SpatialTapGesture().onEnded { tap in
                                guard frame.size.width > 0, frame.size.height > 0,
                                      let zone = PitchGeometry.touch(x: tap.location.x / frame.size.width, y: tap.location.y / frame.size.height) else { return }
                                select(zone)
                            })
                        }
                    }
                    .clipped()
                    .accessibilityHidden(true)
            }
        }
    }
}

struct CaptureDraftView: View {
    @Binding var draft: LocalEventDraft
    let match: LocalMatchState
    let timeline: LocalTimeline
    let error: String?
    let save: () -> Void
    let cancel: () -> Void
    let needsRetry: Bool

    var body: some View {
        NavigationStack {
            Form {
                LabeledContent("Marcador", value: "\(timeline.home.goals) – \(timeline.away.goals)")
                Text("\(draft.periodId) · \(LiveMatchView.timeLabel(draft.periodElapsedMs))")
                    .accessibilityLabel("Instante de captura, \(draft.periodId), \(LiveMatchView.timeLabel(draft.periodElapsedMs))")
                switch draft.typeCode {
                case "SUBSTITUTION": substitution
                case "OBSERVATION": observation
                default:
                    Section("Zona") {
                        if let zone = draft.details.zone {
                            LabeledContent("Zona elegida", value: zone.code)
                        } else {
                            PitchZonePicker {
                                draft.details.zone = $0
                                save()
                            }
                        }
                    }
                }
                if let error { Text(error).foregroundStyle(.red).accessibilityAddTraits(.updatesFrequently) }
                if needsRetry { Button("Reintentar guardado", action: save) }
            }
            .navigationTitle(LocalCatalog.events.first { $0.id == draft.typeCode }?.name ?? draft.typeCode)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancelar", action: cancel) } }
        }
        .interactiveDismissDisabled()
    }

    @ViewBuilder private var substitution: some View {
        let attributes = draft.details.attributes
        if let out = attributes.outPlayerId {
            LabeledContent("Sale", value: playerLabel(out))
            Section("Entra") {
                if let incoming = attributes.inPlayerId {
                    Text(playerLabel(incoming))
                } else {
                    ForEach(match.ownTeam.players.filter { timeline.eligibleBench.contains($0.id) }) { player in
                        Button(playerLabel(player.id)) {
                            draft.details.attributes.inPlayerId = player.id
                            save()
                        }
                        .frame(minHeight: 44)
                    }
                }
            }
        } else {
            Section("Sale") {
                ForEach(match.ownTeam.players.filter { timeline.onField.contains($0.id) }) { player in
                    Button(playerLabel(player.id)) { draft.details.attributes.outPlayerId = player.id }
                        .frame(minHeight: 44)
                }
            }
        }
    }

    private var observation: some View {
        Section("Observación") {
            Picker("Equipo", selection: $draft.teamId) {
                Text("General").tag(nil as UUID?)
                Text(match.home.name).tag(Optional(match.home.id))
                Text(match.away.name).tag(Optional(match.away.id))
            }
            TextField("Texto de la observación", text: Binding(
                get: { draft.details.attributes.text ?? "" },
                set: { draft.details.attributes.text = $0 }
            ), axis: .vertical)
            Button("Guardar observación", action: save)
                .disabled(draft.details.attributes.text?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty != false || needsRetry)
        }
        .disabled(needsRetry)
    }

    private func playerLabel(_ id: UUID) -> String {
        guard let player = match.ownTeam.players.first(where: { $0.id == id }) else { return "Jugador" }
        return "\(player.shirtNumber) · \(player.name)"
    }
}

struct EventEditView: View {
    @Environment(\.dismiss) private var dismiss
    let event: LocalEventValue
    let match: LocalMatchState
    let timeline: LocalTimeline
    let initialCompanionID: UUID?
    let commit: (LocalEventDetails, UUID?, UUID?) throws -> Void
    @State private var details: LocalEventDetails
    @State private var companionID: UUID?
    @State private var error: String?
    @State private var confirmIndependentPenalty = false

    init(event: LocalEventValue, match: LocalMatchState, timeline: LocalTimeline,
         commit: @escaping (LocalEventDetails, UUID?, UUID?) throws -> Void) {
        self.event = event
        self.match = match
        self.timeline = timeline
        let companion = timeline.events.first { $0.voidedAt == nil && $0.details.linkedPenaltyEventId == event.id }?.id
        initialCompanionID = companion
        self.commit = commit
        _companionID = State(initialValue: companion)
        _details = State(initialValue: event.details)
    }

    private var team: LocalMatchState.Team? { [match.home, match.away].first { $0.id == event.teamId } }
    private var opponent: LocalMatchState.Team? { [match.home, match.away].first { $0.id != event.teamId } }

    var body: some View {
        NavigationStack {
            Form {
                Section("Captura original") {
                    LabeledContent("Equipo", value: team?.name ?? "General")
                    LabeledContent(event.periodId, value: LiveMatchView.timeLabel(event.periodElapsedMs))
                    if let captured = event.capturedAt { Text(captured.formatted(date: .abbreviated, time: .standard)) }
                    if let zone = event.details.zone { LabeledContent("Zona", value: zone.code) }
                    if event.typeCode == "SUBSTITUTION" {
                        LabeledContent("Sale", value: playerLabel(event.details.attributes.outPlayerId))
                        LabeledContent("Entra", value: playerLabel(event.details.attributes.inPlayerId))
                    }
                    if let updated = event.updatedAt { LabeledContent("Editado", value: updated.formatted()) }
                }
                Section("Atribución y notas") {
                    if let team, event.typeCode != "SUBSTITUTION", details.attributes.goalKind != .ownGoal {
                        if !team.players.isEmpty {
                            playerPicker("Jugador", players: team.players, selected: $details.playerId)
                        } else if team.id != match.ownTeam.id {
                            TextField("Dorsal observado", text: optionalText($details.attributes.observedShirtNumber))
                        }
                    }
                    if details.attributes.goalKind == .ownGoal, let opponent, !opponent.players.isEmpty {
                        playerPicker("Autor de la propia puerta", players: opponent.players, selected: $details.attributes.ownGoalAuthorPlayerId)
                    }
                    TextField("Notas", text: optionalText($details.notes), axis: .vertical)
                        .accessibilityIdentifier("event-notes")
                }
                specificAttributes
                if LocalCatalog.events.first(where: { $0.id == event.typeCode })?.zone == .optional {
                    Section("Zona opcional") {
                        if let zone = details.zone {
                            LabeledContent("Zona seleccionada", value: zone.code)
                            Button("Quitar zona", role: .destructive) { details.zone = nil }
                        }
                        PitchZonePicker { details.zone = $0 }
                    }
                }
                if let error { Text(error).foregroundStyle(.red) }
            }
            .navigationTitle(LocalCatalog.events.first { $0.id == event.typeCode }?.name ?? event.typeCode)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancelar") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Guardar cambios", action: confirmSave) }
            }
            .confirmationDialog("Hay un gol separado del mismo equipo y periodo", isPresented: $confirmIndependentPenalty, titleVisibility: .visible) {
                Button("Guardar como acción distinta", action: save)
                Button("Volver a la edición", role: .cancel) {}
            } message: { Text("Si pertenece a este penalti, selecciona el gol en Acción vinculada antes de guardar.") }
        }
    }

    @ViewBuilder private var specificAttributes: some View {
        switch event.typeCode {
        case "GOAL":
            Picker("Clase de gol", selection: $details.attributes.goalKind) {
                Text("Sin especificar").tag(nil as LocalEvent.Attributes.GoalKind?)
                Text("Normal").tag(Optional(LocalEvent.Attributes.GoalKind.normal))
                Text("De penalti").tag(Optional(LocalEvent.Attributes.GoalKind.penalty))
                Text("Propia puerta").tag(Optional(LocalEvent.Attributes.GoalKind.ownGoal))
            }
            .onChange(of: details.attributes.goalKind) { _, value in
                if value == .ownGoal {
                    details.playerId = nil
                    details.attributes.observedShirtNumber = nil
                } else { details.attributes.ownGoalAuthorPlayerId = nil }
            }
            penaltyPicker
        case "SHOT_ON":
            TextField("Resultado del tiro", text: optionalText($details.attributes.shotResult))
            penaltyPicker
        case "SHOT_OFF": penaltyPicker
        case "PENALTY":
            Picker("Resultado del penalti", selection: $details.attributes.penaltyOutcome) {
                Text("Sin resultado").tag(nil as LocalEvent.Attributes.PenaltyOutcome?)
                Text("Marcado").tag(Optional(LocalEvent.Attributes.PenaltyOutcome.scored))
                Text("Fallado").tag(Optional(LocalEvent.Attributes.PenaltyOutcome.missed))
                Text("Parado").tag(Optional(LocalEvent.Attributes.PenaltyOutcome.saved))
            }
            Picker("Acción vinculada", selection: $companionID) {
                Text("Acción independiente").tag(nil as UUID?)
                ForEach(penaltyCompanions) { Text(eventLabel($0)).tag(Optional($0.id)) }
            }
        case "RECOVERY": TextField("Clase de recuperación", text: optionalText($details.attributes.recoveryKind))
        case "TURNOVER": TextField("Motivo de pérdida", text: optionalText($details.attributes.turnoverReason))
        case "FOUL":
            Picker("Clase de falta", selection: $details.attributes.foulKind) {
                Text("Sin especificar").tag(nil as LocalEvent.Attributes.FoulKind?)
                Text("Directa").tag(Optional(LocalEvent.Attributes.FoulKind.direct))
                Text("Indirecta").tag(Optional(LocalEvent.Attributes.FoulKind.indirect))
            }
        case "RED_CARD":
            Picker("Clase de roja", selection: $details.attributes.redCardKind) {
                Text("Sin especificar").tag(nil as LocalEvent.Attributes.RedCardKind?)
                Text("Directa").tag(Optional(LocalEvent.Attributes.RedCardKind.direct))
                Text("Doble amarilla").tag(Optional(LocalEvent.Attributes.RedCardKind.secondYellow))
            }
        case "OBSERVATION": TextField("Texto de la observación", text: optionalText($details.attributes.text), axis: .vertical)
        default: EmptyView()
        }
    }

    @ViewBuilder private var penaltyPicker: some View {
        let historical = timeline.events.first { $0.id == event.details.linkedPenaltyEventId && $0.voidedAt != nil }
        if let historical {
            LabeledContent("Penalti vinculado", value: "\(eventLabel(historical)) · Anulado")
        } else {
            let penalties = timeline.events.filter { penalty in
                penalty.id == details.linkedPenaltyEventId || (
                    penalty.voidedAt == nil && LocalTimeline.canLink(editedEvent, to: penalty) &&
                    !timeline.events.contains { $0.id != event.id && $0.voidedAt == nil && $0.details.linkedPenaltyEventId == penalty.id }
                )
            }
            Picker("Penalti vinculado", selection: $details.linkedPenaltyEventId) {
                Text("Ninguno").tag(nil as UUID?)
                ForEach(penalties) { Text(eventLabel($0)).tag(Optional($0.id)) }
            }
        }
    }

    private var editedEvent: LocalEventValue {
        var value = event
        value.details = details
        return value
    }

    private var penaltyCompanions: [LocalEventValue] {
        var penalty = event
        penalty.details = details
        return timeline.events.filter {
            $0.id == companionID || ($0.voidedAt == nil && $0.details.linkedPenaltyEventId == nil && LocalTimeline.canLink($0, to: penalty))
        }
    }

    private func confirmSave() {
        if event.typeCode == "PENALTY", details.attributes.penaltyOutcome == .scored, companionID == nil,
           event.details.attributes.penaltyOutcome != .scored || initialCompanionID != nil,
           penaltyCompanions.contains(where: { $0.typeCode == "GOAL" }) {
            confirmIndependentPenalty = true
        } else { save() }
    }

    private func save() {
        do {
            try commit(details, initialCompanionID, companionID)
            dismiss()
        } catch { self.error = error.localizedDescription }
    }

    private func playerPicker(_ title: String, players: [LocalMatchState.FrozenPlayer], selected: Binding<UUID?>) -> some View {
        Picker(title, selection: selected) {
            Text("Sin identificar").tag(nil as UUID?)
            ForEach(players) { Text("\($0.shirtNumber) · \($0.name)").tag(Optional($0.id)) }
        }
    }

    private func optionalText(_ binding: Binding<String?>) -> Binding<String> {
        Binding(get: { binding.wrappedValue ?? "" }, set: { binding.wrappedValue = $0.isEmpty ? nil : $0 })
    }

    private func playerLabel(_ id: UUID?) -> String {
        guard let player = match.ownTeam.players.first(where: { $0.id == id }) else { return "Sin identificar" }
        return "\(player.shirtNumber) · \(player.name)"
    }

    private func eventLabel(_ event: LocalEventValue) -> String {
        let type = LocalCatalog.events.first { $0.id == event.typeCode }?.name ?? event.typeCode
        return "#\(event.sequence) · \(type) · \(LiveMatchView.timeLabel(event.periodElapsedMs))"
    }
}
