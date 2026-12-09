import SwiftUI

struct PitchZonePicker: View {
    var direction: LocalMatchState.Direction
    let select: (LocalEvent.Zone) -> Void
    @State private var numberedCells = false
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Ataque propio hacia la \(direction.label.lowercased())", systemImage: direction == .left ? "arrow.left" : "arrow.right")
                .font(.subheadline.weight(.semibold))
            if numberedCells || voiceOver {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4)) {
                    ForEach(LocalCatalog.zones.flatMap { $0 }, id: \.self) { code in
                        Button {
                            if let zone = PitchGeometry.center(of: String(code)) { select(zone) }
                        } label: {
                            Text("\(code)").font(.headline.monospacedDigit()).frame(maxWidth: .infinity, minHeight: 44)
                        }
                        .buttonStyle(.bordered)
                        .accessibilityLabel("Zona \(code)")
                    }
                }
            } else {
                PitchDrawing()
                    .aspectRatio(1.52, contentMode: .fit)
                    .overlay {
                        GeometryReader { frame in
                            let width = frame.size.width * 0.92
                            let height = frame.size.height * 0.90
                            VStack(spacing: 0) {
                                ForEach(LocalCatalog.zones, id: \.self) { row in
                                    HStack(spacing: 0) {
                                        ForEach(row, id: \.self) { number in
                                            Text("\(number)")
                                                .font(.subheadline.bold().monospacedDigit())
                                                .padding(6)
                                                .background(.black.opacity(0.65), in: Capsule())
                                                .frame(width: width / 4, height: height / 3)
                                                .border(.white.opacity(0.32), width: 0.5)
                                        }
                                    }
                                }
                            }
                            .foregroundStyle(.white)
                            .contentShape(Rectangle())
                            .gesture(SpatialTapGesture().onEnded { tap in
                                guard width > 0, height > 0,
                                      let zone = PitchGeometry.touch(x: tap.location.x / width, y: tap.location.y / height) else { return }
                                select(zone)
                            })
                            .position(x: frame.size.width / 2, y: frame.size.height / 2)
                        }
                    }
                    .clipped()
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Terreno de juego")
                    .accessibilityIdentifier("pitch-touch-surface")
            }
            if !voiceOver {
                Button(numberedCells ? "Volver al campo" : "Elegir zona por número") { numberedCells.toggle() }
                    .buttonStyle(.borderless)
                    .frame(minHeight: 44)
            }
        }
    }
}

private struct PitchDrawing: View {
    var body: some View {
        Canvas { context, size in
            let green = Color(red: 0.07, green: 0.30, blue: 0.20)
            let lightGreen = Color(red: 0.09, green: 0.36, blue: 0.24)
            func rect(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat) -> CGRect {
                CGRect(x: x * size.width, y: y * size.height, width: width * size.width, height: height * size.height)
            }
            for i in 0..<8 {
                context.fill(Path(rect(CGFloat(i) / 8, 0, 0.125, 1)), with: .color(i.isMultiple(of: 2) ? green : lightGreen))
            }
            let bounds = rect(0.04, 0.05, 0.92, 0.90)
            var markings = Path(bounds)
            markings.move(to: CGPoint(x: size.width / 2, y: bounds.minY))
            markings.addLine(to: CGPoint(x: size.width / 2, y: bounds.maxY))
            let radius = size.height * 0.15
            markings.addEllipse(in: CGRect(x: size.width / 2 - radius, y: size.height / 2 - radius, width: radius * 2, height: radius * 2))
            for area in [rect(0.04, 0.21, 0.15, 0.58), rect(0.81, 0.21, 0.15, 0.58),
                         rect(0.04, 0.35, 0.058, 0.30), rect(0.902, 0.35, 0.058, 0.30),
                         rect(0.012, 0.42, 0.028, 0.16), rect(0.96, 0.42, 0.028, 0.16)] {
                markings.addRect(area)
            }
            context.stroke(markings, with: .color(.white.opacity(0.86)), lineWidth: 1.5)
        }
    }
}

struct CaptureDraftView: View {
    @Binding var draft: LocalEventDraft
    let match: LocalMatchState
    let timeline: LocalTimeline
    let clock: () -> Int
    let error: String?
    let save: () -> Void
    let cancel: () -> Void
    let needsRetry: Bool

    var body: some View {
        NavigationStack {
            Form {
                switch draft.typeCode {
                case "SUBSTITUTION": substitution
                case "OBSERVATION": observation
                default:
                    Section("Zona") {
                        if let zone = draft.details.zone {
                            LabeledContent("Zona elegida", value: zone.code)
                        } else {
                            PitchZonePicker(direction: match.displayedDirection) {
                                draft.details.zone = $0
                                save()
                            }
                            .frame(maxWidth: 440)
                            .frame(maxWidth: .infinity)
                        }
                    }
                }
                if let error { Text(error).foregroundStyle(.red).accessibilityAddTraits(.updatesFrequently) }
                if needsRetry { Button("Reintentar guardado", action: save) }
            }
            .safeAreaInset(edge: .top, spacing: 0) { MatchScoreboard(match: match, timeline: timeline, clock: clock) }
            .navigationTitle(LocalCatalog.events.first { $0.id == draft.typeCode }?.name ?? draft.typeCode)
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(MatchScoreboard.backgroundColor, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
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
    let commit: (LocalEventDetails, LocalEventAttribution?, UUID?, UUID?) throws -> Void
    @State private var details: LocalEventDetails
    @State private var attribution: LocalEventAttribution
    @State private var companionID: UUID?
    @State private var error: String?
    @State private var editingStructure = false
    @State private var confirmChange = false

    init(event: LocalEventValue, match: LocalMatchState, timeline: LocalTimeline,
         commit: @escaping (LocalEventDetails, LocalEventAttribution?, UUID?, UUID?) throws -> Void) {
        self.event = event
        self.match = match
        self.timeline = timeline
        let companion = timeline.events.first { $0.voidedAt == nil && $0.details.linkedPenaltyEventId == event.id }?.id
        initialCompanionID = companion
        self.commit = commit
        _companionID = State(initialValue: companion)
        _details = State(initialValue: event.details)
        _attribution = State(initialValue: .init(typeCode: event.typeCode, teamId: event.teamId))
    }

    private var team: LocalMatchState.Team? { [match.home, match.away].first { $0.id == attribution.teamId } }
    private var opponent: LocalMatchState.Team? { [match.home, match.away].first { $0.id != attribution.teamId } }
    private var eventType: LocalCatalog.EventType? { LocalCatalog.events.first { $0.id == attribution.typeCode } }
    private var suggestions: [LocalEventValue] {
        guard companionID == nil else { return [] }
        return timeline.penaltySuggestions(for: editedEvent, excludingCompanion: initialCompanionID)
    }
    private var changedStructure: Bool {
        attribution.typeCode != event.typeCode || attribution.teamId != event.teamId ||
            details.attributes.outPlayerId != event.details.attributes.outPlayerId ||
            details.attributes.inPlayerId != event.details.attributes.inPlayerId ||
            (LocalCatalog.events.first { $0.id == event.typeCode }?.zone == .required && details.zone != event.details.zone)
    }

    var body: some View {
        Form {
            Section("Registro · #\(event.sequence)") {
                LabeledContent("Equipo", value: [match.home, match.away].first { $0.id == event.teamId }?.name ?? "General")
                LabeledContent(event.periodId, value: LiveMatchView.timeLabel(event.periodElapsedMs))
                if let captured = event.capturedAt { Text(captured.formatted(date: .abbreviated, time: .standard)) }
                if let zone = event.details.zone { LabeledContent("Zona", value: zone.code) }
                if event.typeCode == "SUBSTITUTION" {
                    LabeledContent("Sale", value: playerLabel(event.details.attributes.outPlayerId))
                    LabeledContent("Entra", value: playerLabel(event.details.attributes.inPlayerId))
                }
                if let updated = event.updatedAt { LabeledContent("Editado", value: updated.formatted()) }
                if !event.corrections.isEmpty {
                    DisclosureGroup("Rectificaciones (\(event.corrections.count))") {
                        ForEach(event.corrections, id: \.replacedRevision) { correction in
                            VStack(alignment: .leading, spacing: 4) {
                                let type = LocalCatalog.events.first { $0.id == correction.typeCode }?.name ?? correction.typeCode
                                let team = [match.home, match.away].first { $0.id == correction.teamId }?.name ?? "General"
                                Text("Rev. \(correction.replacedRevision) · \(type) · \(team)")
                                if let zone = correction.zone { Text("Zona \(zone.code)") }
                                if let outgoing = correction.outPlayerId, let incoming = correction.inPlayerId {
                                    Text("Sale \(playerLabel(outgoing)) · Entra \(playerLabel(incoming))")
                                }
                                Text(correction.correctedAt.formatted()).foregroundStyle(.secondary)
                            }
                        }
                    }
                    .frame(minHeight: 44)
                }
                if !editingStructure {
                    Button {
                        editingStructure = true
                    } label: {
                        Label("Rectificar datos de captura", systemImage: "slider.horizontal.3")
                            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                            .contentShape(Rectangle())
                    }
                    .accessibilityIdentifier("rectify-event")
                }
            }
            if editingStructure { structureFields }
            Section("Atribución y notas") {
                if let team, attribution.typeCode != "SUBSTITUTION", details.attributes.goalKind != .ownGoal {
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
            if !suggestions.isEmpty {
                Section("Posible acción duplicada") {
                    Text("Hay \(suggestions.count) registros compatibles en este periodo. Vincula los registros si describen la misma acción.")
                        .accessibilityIdentifier("penalty-suggestion")
                }
            }
            if eventType?.zone == .optional || (editingStructure && eventType?.zone == .required) {
                Section(eventType?.zone == .required ? "Zona obligatoria" : "Zona opcional") {
                    if let zone = details.zone {
                        LabeledContent("Zona seleccionada", value: zone.code)
                        if eventType?.zone == .optional { Button("Quitar zona", role: .destructive) { details.zone = nil } }
                    }
                    PitchZonePicker(direction: match.periods.first { $0.id == event.periodId }?.ownAttackDirection ?? match.initialOwnAttackDirection) { details.zone = $0 }
                }
            }
        }
        .safeAreaInset(edge: .bottom) {
            if let error { Text(error).foregroundStyle(.red).padding().frame(maxWidth: .infinity).background(.bar) }
        }
        .navigationTitle(eventType?.name ?? attribution.typeCode)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) { Button("Cancelar") { dismiss() } }
            ToolbarItem(placement: .confirmationAction) { Button("Guardar cambios", action: confirmSave) }
        }
        .confirmationDialog(changedStructure ? "Rectificar este evento" : "Posible acción duplicada", isPresented: $confirmChange, titleVisibility: .visible) {
            Button(suggestions.isEmpty ? "Confirmar rectificación" : "Guardar como acción distinta", action: save)
            Button("Volver a la edición", role: .cancel) {}
        } message: {
            Text(suggestions.isEmpty ? "Se conserva el instante original y se comprueba la validez de la cronología posterior." :
                 "Vincula los registros antes de guardar si corresponden a la misma acción.")
        }
    }

    private var structureFields: some View {
        Section("Tipo y atribución") {
            Picker("Tipo de evento", selection: Binding(get: { attribution.typeCode }, set: changeType)) {
                ForEach(LocalCatalog.events) { Text($0.name).tag($0.id) }
            }
            if attribution.typeCode != "SUBSTITUTION" {
                Picker("Equipo del evento", selection: Binding(get: { attribution.teamId }, set: changeTeam)) {
                    if attribution.typeCode == "OBSERVATION" { Text("General").tag(nil as UUID?) }
                    Text(match.home.name).tag(Optional(match.home.id))
                    Text(match.away.name).tag(Optional(match.away.id))
                }
                .accessibilityIdentifier("correction-team")
            } else {
                playerPicker("Sale", players: match.ownTeam.players, selected: $details.attributes.outPlayerId)
                playerPicker("Entra", players: match.ownTeam.players, selected: $details.attributes.inPlayerId)
            }
        }
    }

    private func changeType(_ code: String) {
        guard code != attribution.typeCode else { return }
        attribution.typeCode = code
        if code == "SUBSTITUTION" { attribution.teamId = match.ownTeam.id }
        else if attribution.teamId == nil && code != "OBSERVATION" { attribution.teamId = match.ownTeam.id }
        details.attributes = .init()
        details.playerId = nil
        details.linkedPenaltyEventId = nil
        companionID = nil
        if eventType?.zone == .unavailable { details.zone = nil }
    }

    private func changeTeam(_ teamID: UUID?) {
        attribution.teamId = teamID
        details.playerId = nil
        details.attributes.observedShirtNumber = nil
        details.attributes.ownGoalAuthorPlayerId = nil
        details.linkedPenaltyEventId = nil
        companionID = nil
    }

    @ViewBuilder private var specificAttributes: some View {
        switch attribution.typeCode {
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
            .accessibilityIdentifier("penalty-outcome")
            Picker("Acción vinculada", selection: $companionID) {
                Text("Acción independiente").tag(nil as UUID?)
                ForEach(penaltyCompanions) { Text(eventLabel($0)).tag(Optional($0.id)) }
            }
            .accessibilityIdentifier("penalty-companion")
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
        value.typeCode = attribution.typeCode
        value.teamId = attribution.teamId
        value.details = details
        return value
    }

    private var penaltyCompanions: [LocalEventValue] {
        return timeline.events.filter {
            $0.id == companionID || ($0.voidedAt == nil && ($0.details.linkedPenaltyEventId == nil || $0.id == initialCompanionID) && LocalTimeline.canLink($0, to: editedEvent))
        }
    }

    private func confirmSave() {
        if changedStructure || (!suggestions.isEmpty && (details.attributes.penaltyOutcome != event.details.attributes.penaltyOutcome || initialCompanionID != nil || event.details.linkedPenaltyEventId != details.linkedPenaltyEventId)) {
            confirmChange = true
        } else { save() }
    }

    private func save() {
        do {
            try commit(details, changedStructure ? attribution : nil, initialCompanionID, companionID)
            dismiss()
        } catch { self.error = error.localizedDescription }
    }

    private func playerPicker(_ title: String, players: [LocalMatchState.FrozenPlayer], selected: Binding<UUID?>) -> some View {
        Picker(title, selection: selected) {
            Text("Sin identificar").tag(nil as UUID?)
            ForEach(players) { Text("\($0.shirtNumber) · \($0.name)").tag(Optional($0.id)) }
        }
        .accessibilityIdentifier("player-picker-\(title)")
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
