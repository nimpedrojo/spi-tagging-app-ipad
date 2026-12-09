import SwiftUI

struct LiveMatchView: View {
    @Environment(AppDependencies.self) private var dependencies
    @Environment(\.dynamicTypeSize) private var typeSize
    let matchID: UUID
    @State private var error: String?
    @State private var closed: LocalMatchState?
    @State private var confirmClose = false
    @State private var confirmOrientation = false
    @State private var correctedSeconds = ""
    @State private var rivalSelected = false
    @State private var draft: LocalEventDraft?
    @State private var nextIntent = UUID()
    @State private var showCapture = false
    @State private var showAllEvents = false
    @State private var captureError: String?
    @State private var feedback = 0
    @State private var status: String?

    var body: some View {
        Group {
            if let match = dependencies.matches.current, match.id == matchID {
                GeometryReader { geometry in
                    let wide = geometry.size.width >= 800 && !typeSize.isAccessibilitySize
                    VStack(spacing: 0) {
                        MatchScoreboard(match: match, timeline: dependencies.matches.currentTimeline, clock: dependencies.matches.elapsedMs)
                        ScrollView {
                            if wide {
                                HStack(alignment: .top, spacing: 18) {
                                    workArea(match).frame(maxWidth: .infinity, alignment: .leading)
                                    if let timeline = dependencies.matches.currentTimeline {
                                        recentEvents(match, timeline: timeline)
                                            .frame(width: min(330, geometry.size.width * 0.30), alignment: .leading)
                                    }
                                }
                                .padding(20)
                            } else {
                                workArea(match).padding(12)
                            }
                        }
                        .background(Color(uiColor: .systemGroupedBackground))
                        if !wide, dependencies.matches.canTag, let timeline = dependencies.matches.currentTimeline {
                            captureFooter(match, timeline: timeline)
                        }
                    }
                }
                .confirmationDialog("Cerrar el partido y conservar sus datos", isPresented: $confirmClose, titleVisibility: .visible) {
                    Button("Cerrar partido", role: .destructive) { perform { closed = try dependencies.matches.close(id: matchID) } }
                }
                .confirmationDialog("Cambiar la orientación de todo el periodo", isPresented: $confirmOrientation, titleVisibility: .visible) {
                    if let period = match.activePeriod {
                        Button("Atacar a la \(period.ownAttackDirection.opposite.label.lowercased())") {
                            perform { try dependencies.matches.correctOrientation(to: period.ownAttackDirection.opposite) }
                        }
                    }
                }
            } else if let closed {
                MatchDetailView(match: closed)
            } else if let error {
                ContentUnavailableView("No se pudo leer el partido", systemImage: "exclamationmark.triangle", description: Text(error))
            } else {
                ProgressView().task {
                    perform {
                        guard let match = try dependencies.matches.match(id: matchID) else { throw LocalMatchRepository.ValidationError.missingMatch }
                        closed = match
                    }
                }
            }
        }
        .navigationTitle("Partido")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(MatchScoreboard.backgroundColor, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .sensoryFeedback(.success, trigger: feedback)
        .sheet(isPresented: $showCapture) {
            if let original = draft, let match = dependencies.matches.current, let timeline = dependencies.matches.currentTimeline {
                CaptureDraftView(draft: Binding(get: { draft ?? original }, set: { draft = $0 }),
                                 match: match, timeline: timeline, clock: dependencies.matches.elapsedMs, error: captureError, save: saveDraft,
                                 cancel: cancelDraft, needsRetry: captureError != nil)
            }
        }
    }

    private func workArea(_ match: LocalMatchState) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            if dependencies.matches.needsClockRecovery {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Recuperar reloj").font(.headline)
                    Text("El tiempo confirmado está guardado. No hay evidencia suficiente para estimar el tramo desde el último checkpoint.")
                    Button("Conservar tiempo confirmado") { perform { try dependencies.matches.recoverClock() } }.frame(minHeight: 44)
                    TextField("Tiempo total corregido, en segundos", text: $correctedSeconds)
                        .keyboardType(.numberPad).textFieldStyle(.roundedBorder).frame(minHeight: 44)
                    Button("Guardar tiempo corregido") {
                        perform {
                            guard let seconds = Int(correctedSeconds), seconds >= 0, seconds <= Int.max / 1_000 else {
                                throw LocalMatchRepository.ValidationError.invalidClockCorrection
                            }
                            try dependencies.matches.recoverClock(correctedElapsedMs: seconds * 1_000)
                        }
                    }
                    .frame(minHeight: 44)
                }
                .benchPanel()
            } else {
                ViewThatFits(in: .horizontal) {
                    HStack { gameControls(match) }
                    VStack(alignment: .leading) { gameControls(match) }
                }
                .benchPanel()
            }
            if let error { Label(error, systemImage: "exclamationmark.circle").foregroundStyle(.red) }
            if let timeline = dependencies.matches.currentTimeline {
                if dependencies.matches.canTag { tagging(match, timeline: timeline) }
                NavigationLink { MatchDetailView(match: match, showsSummary: false) } label: {
                    Label("Cronología y correcciones", systemImage: "list.bullet.rectangle")
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                        .contentShape(Rectangle())
                }
                .padding(.horizontal, 12)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder private func gameControls(_ match: LocalMatchState) -> some View {
        controls(match)
            .buttonStyle(.bordered)
            .controlSize(.large)
        Spacer(minLength: 0)
        Menu {
            if match.activePeriod != nil {
                Button("Corregir ataque propio") { confirmOrientation = true }
            }
            Button("Cerrar partido", role: .destructive) { confirmClose = true }
        } label: {
            Label("Opciones del partido", systemImage: "ellipsis.circle")
                .labelStyle(.iconOnly)
                .font(.title3)
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
        }
    }

    private func recentEvents(_ match: LocalMatchState, timeline: LocalTimeline) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Eventos recientes").font(.headline)
            let events = timeline.events.filter { $0.voidedAt == nil }.suffix(5).reversed()
            if events.isEmpty { Text("Aún no hay capturas").foregroundStyle(.secondary) }
            ForEach(events) { event in
                editLink(event, match: match, timeline: timeline)
                Divider()
            }
            if dependencies.matches.canTag { captureFooter(match, timeline: timeline) }
        }
        .benchPanel()
    }

    private func editLink(_ event: LocalEventValue, match: LocalMatchState, timeline: LocalTimeline) -> some View {
        NavigationLink {
            EventEditView(event: event, match: match, timeline: timeline) { details, correction, prior, companion in
                try dependencies.matches.editEvent(matchID: match.id, event: event, details: details,
                                                   correction: correction, priorCompanionID: prior, companionID: companion)
            }
        } label: {
            let name = LocalCatalog.events.first { $0.id == event.typeCode }?.name ?? event.typeCode
            Text("\(Self.timeLabel(event.periodElapsedMs)) · \(name)")
                .font(.subheadline)
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .contentShape(Rectangle())
        }
        .accessibilityLabel("Corregir evento \(event.sequence)")
    }

    @ViewBuilder private func captureFooter(_ match: LocalMatchState, timeline: LocalTimeline) -> some View {
        if timeline.latest != nil || status != nil {
            VStack(alignment: .leading, spacing: 0) {
                if let latest = timeline.latest {
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: 10) { lastEventActions(latest, match: match, timeline: timeline) }
                        VStack(alignment: .leading) { lastEventActions(latest, match: match, timeline: timeline) }
                    }
                    if !timeline.penaltySuggestions(for: latest).isEmpty {
                        Text("Posible penalti vinculado. Revisa la última captura.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
                if let status { Text(status).accessibilityIdentifier("capture-status") }
            }
            .padding(.horizontal)
            .padding(.vertical, 8)
            .background(.bar)
        }
    }

    @ViewBuilder private func lastEventActions(_ latest: LocalEventValue, match: LocalMatchState, timeline: LocalTimeline) -> some View {
        editLink(latest, match: match, timeline: timeline)
            .accessibilityIdentifier("latest-local-event")
        Button("Deshacer", systemImage: "arrow.uturn.backward") {
            perform {
                try dependencies.matches.undoEvent(matchID: match.id, id: latest.id)
                status = "Evento anulado"
                feedback += 1
            }
        }
        .buttonStyle(.borderless)
        .accessibilityIdentifier("undo-local-event")
        .disabled(draft != nil)
        .frame(minHeight: 44)
    }

    private func tagging(_ match: LocalMatchState, timeline: LocalTimeline) -> some View {
        let preferred = match.favoriteEventCodes.isEmpty ? ["GOAL", "SHOT_ON", "SHOT_OFF", "RECOVERY", "TURNOVER", "SUBSTITUTION"] : match.favoriteEventCodes
        let intent = nextIntent
        return VStack(alignment: .leading, spacing: 10) {
            Text("Equipo del siguiente evento").font(.subheadline.weight(.semibold))
            HStack(spacing: 8) {
                teamButton("Propio", rival: false)
                teamButton("Rival", rival: true)
            }
            if let captureError, !showCapture {
                Text(captureError).foregroundStyle(.red)
                Button("Reintentar guardado", action: saveDraft).frame(minHeight: 44)
                Button("Cancelar captura", action: cancelDraft).frame(minHeight: 44)
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: typeSize.isAccessibilitySize ? 1 : 2), spacing: 8) {
                ForEach(LocalCatalog.events.filter { preferred.contains($0.id) }) {
                    eventButton($0, intent: intent, match: match, timeline: timeline)
                }
            }
            if preferred.count < LocalCatalog.events.count {
                DisclosureGroup("Más eventos", isExpanded: $showAllEvents) {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: typeSize.isAccessibilitySize ? 1 : 2), spacing: 8) {
                        ForEach(LocalCatalog.events.filter { !preferred.contains($0.id) }) {
                            eventButton($0, intent: intent, match: match, timeline: timeline)
                        }
                    }
                    .padding(.top, 8)
                }
                .frame(minHeight: 44)
            }
            if timeline.onField.isEmpty || timeline.eligibleBench.isEmpty {
                Text("La sustitución requiere un jugador en campo y un suplente elegible.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .benchPanel()
    }

    private func teamButton(_ label: String, rival: Bool) -> some View {
        let selected = rivalSelected == rival
        return Button {
            rivalSelected = rival
        } label: {
            HStack(spacing: 6) {
                if selected { Image(systemName: "checkmark") }
                Text(label)
            }
            .font(.subheadline.weight(.semibold))
            .frame(maxWidth: .infinity, minHeight: 44)
            .background(selected ? Color(red: 0.06, green: 0.35, blue: 0.23) : Color(uiColor: .tertiarySystemFill), in: RoundedRectangle(cornerRadius: 8))
            .foregroundStyle(selected ? .white : Color.primary)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
        .disabled(draft != nil)
    }

    private func eventButton(_ type: LocalCatalog.EventType, intent: UUID, match: LocalMatchState, timeline: LocalTimeline) -> some View {
        Button {
            guard nextIntent == intent, draft == nil else { return }
            status = nil
            error = nil
            let rival = match.ownSide == .home ? match.away : match.home
            do {
                draft = try dependencies.matches.draft(typeCode: type.id, teamId: rivalSelected ? rival.id : match.ownTeam.id, id: intent)
                if type.zone == .required || ["SUBSTITUTION", "OBSERVATION"].contains(type.id) {
                    showCapture = true
                } else { saveDraft() }
            } catch { self.error = error.localizedDescription }
        } label: {
            Label(type.name, systemImage: type.icon)
                .font(.subheadline.weight(.semibold))
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
                .contentShape(Rectangle())
        }
        .buttonStyle(.bordered)
        .tint(type.id == "GOAL" ? Color(red: 0.05, green: 0.50, blue: 0.30) : Color.primary)
        .accessibilityIdentifier("capture-\(type.id)")
        .disabled(draft != nil || (type.id == "SUBSTITUTION" && (timeline.onField.isEmpty || timeline.eligibleBench.isEmpty)))
    }

    private func saveDraft() {
        guard let draft else { return }
        do {
            try dependencies.matches.capture(draft)
            status = "Evento guardado"
            rivalSelected = false
            feedback += 1
            cancelDraft()
        } catch { captureError = error.localizedDescription }
    }

    private func cancelDraft() {
        showCapture = false
        draft = nil
        captureError = nil
        nextIntent = UUID()
    }

    @ViewBuilder
    private func controls(_ match: LocalMatchState) -> some View {
        let store = dependencies.matches
        switch match.phase {
        case .preparation:
            Button("Iniciar 1T") { perform { try store.startPeriod() } }
        case .interval:
            Button("Iniciar 2T") { perform { try store.startPeriod() } }
        case .running, .paused:
            if match.phase == .running {
                Button("Pausar reloj") { perform { try store.pause() } }
            } else {
                Button("Reanudar reloj") { perform { try store.resume() } }
            }
            if let period = match.activePeriod {
                Button(period.index == 2 ? "Terminar 2T y cerrar" : "Terminar 1T") {
                    perform {
                        let updated = try store.finishPeriod()
                        if updated.phase == .closed { closed = updated }
                    }
                }
            }
        case .closed:
            EmptyView()
        }
    }

    private func perform(_ action: () throws -> Void) {
        do {
            try action()
            error = nil
        } catch { self.error = error.localizedDescription }
    }

    static func timeLabel(_ ms: Int) -> String {
        let seconds = max(0, ms) / 1_000
        return String(format: "%02lld:%02lld", Int64(seconds / 60), Int64(seconds % 60))
    }
}

struct MatchScoreboard: View {
    static let backgroundColor = Color(red: 0.055, green: 0.15, blue: 0.13)
    let match: LocalMatchState
    let timeline: LocalTimeline?
    let clock: () -> Int
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(spacing: 6) {
            if typeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 2) { scoreLine }
            } else {
                HStack(spacing: 12) { scoreLine }
            }
            TimelineView(.periodic(from: .now, by: 1)) { _ in
                let elapsed = clock()
                if let period = match.activePeriod {
                    Text("\(period.id)  \(LiveMatchView.timeLabel(elapsed - period.startMatchElapsedMs))   ·   Total \(LiveMatchView.timeLabel(elapsed))")
                } else {
                    let phase = match.phase == .interval ? "Descanso" : match.phase == .closed ? "Finalizado" : "Preparación"
                    Text("\(phase)   ·   Total \(LiveMatchView.timeLabel(elapsed))")
                }
            }
            .font(.subheadline.weight(.semibold).monospacedDigit())
            .accessibilityIdentifier("match-clock")
        }
        .multilineTextAlignment(.center)
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity)
        .foregroundStyle(.white)
        .background(Self.backgroundColor)
    }

    @ViewBuilder private var scoreLine: some View {
        Text(match.home.name).font(.subheadline.weight(.semibold))
        Text("\(timeline?.home.goals ?? 0) – \(timeline?.away.goals ?? 0)")
            .font(.title.bold().monospacedDigit())
            .foregroundStyle(Color(red: 0.66, green: 0.96, blue: 0.76))
            .accessibilityLabel("Marcador \(timeline?.home.goals ?? 0) a \(timeline?.away.goals ?? 0)")
            .accessibilityIdentifier("local-score")
        Text(match.away.name).font(.subheadline.weight(.semibold))
    }
}

extension View {
    func benchPanel() -> some View {
        padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12))
    }
}
