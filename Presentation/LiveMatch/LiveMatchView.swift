import SwiftUI

struct LiveMatchView: View {
    @Environment(AppDependencies.self) private var dependencies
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
    @State private var captureError: String?
    @State private var feedback = 0
    @State private var status: String?

    var body: some View {
        Group {
            if let match = dependencies.matches.current, match.id == matchID {
                Form {
                    if dependencies.matches.needsClockRecovery {
                        Section("Recuperar reloj") {
                            Text("El tiempo confirmado está guardado. No hay evidencia suficiente para estimar el tramo desde el último checkpoint.")
                            Button("Conservar tiempo confirmado") { perform { try dependencies.matches.recoverClock() } }
                            TextField("Tiempo total corregido, en segundos", text: $correctedSeconds)
                                .keyboardType(.numberPad)
                            Button("Guardar tiempo corregido") {
                                perform {
                                    guard let seconds = Int(correctedSeconds), seconds >= 0, seconds <= Int.max / 1_000 else {
                                        throw LocalMatchRepository.ValidationError.invalidClockCorrection
                                    }
                                    try dependencies.matches.recoverClock(correctedElapsedMs: seconds * 1_000)
                                }
                            }
                        }
                    } else {
                        Section("Reloj") {
                            controls(match)
                            if match.activePeriod != nil {
                                Button("Corregir ataque propio") { confirmOrientation = true }
                            }
                            Button("Cerrar partido", role: .destructive) { confirmClose = true }
                        }
                    }
                    if let timeline = dependencies.matches.currentTimeline {
                        if dependencies.matches.canTag { tagging(match, timeline: timeline) }
                        Section {
                            NavigationLink("Cronología y correcciones") { MatchDetailView(match: match) }
                        }
                    }
                    if let error { Text(error).foregroundStyle(.red) }

                }
                .safeAreaInset(edge: .top, spacing: 0) { matchHeader(match) }
                .safeAreaInset(edge: .bottom, spacing: 0) {
                    if dependencies.matches.canTag, let timeline = dependencies.matches.currentTimeline {
                        captureFooter(match, timeline: timeline)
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
        .sensoryFeedback(.success, trigger: feedback)
        .sheet(isPresented: $showCapture) {
            if let original = draft, let match = dependencies.matches.current, let timeline = dependencies.matches.currentTimeline {
                CaptureDraftView(draft: Binding(get: { draft ?? original }, set: { draft = $0 }),
                                 match: match, timeline: timeline, error: captureError, save: saveDraft,
                                 cancel: cancelDraft, needsRetry: captureError != nil)
            }
        }
    }

    private func matchHeader(_ match: LocalMatchState) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("\(match.home.name) · \(match.away.name)")
                .font(.headline)
            TimelineView(.periodic(from: .now, by: 1)) { _ in
                let elapsed = dependencies.matches.elapsedMs()
                let period = match.activePeriod
                Text("Tiempo total \(Self.timeLabel(elapsed))" + (period.map { " · \($0.id) \(Self.timeLabel(elapsed - $0.startMatchElapsedMs))" } ?? ""))
                    .monospacedDigit()
            }
            if let timeline = dependencies.matches.currentTimeline {
                Text("Marcador \(timeline.home.goals) – \(timeline.away.goals) · Ataque \(match.displayedDirection.label.lowercased())")
                    .accessibilityIdentifier("local-score")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal)
        .padding(.vertical, 8)
        .background(.bar)
    }

    @ViewBuilder private func captureFooter(_ match: LocalMatchState, timeline: LocalTimeline) -> some View {
        if timeline.latest != nil || status != nil {
            VStack(alignment: .leading, spacing: 0) {
                if let latest = timeline.latest {
                    let label = LocalCatalog.events.first { $0.id == latest.typeCode }?.name ?? latest.typeCode
                    LabeledContent("Último evento", value: "\(label) · \(Self.timeLabel(latest.periodElapsedMs))")
                        .accessibilityIdentifier("latest-local-event")
                    Button("Deshacer \(label)") {
                        perform {
                            try dependencies.matches.undoEvent(matchID: match.id, id: latest.id)
                            status = "Evento anulado"
                            feedback += 1
                        }
                    }
                    .accessibilityIdentifier("undo-local-event")
                    .disabled(draft != nil)
                    .frame(minHeight: 44)
                }
                if let status { Text(status).accessibilityIdentifier("capture-status") }
            }
            .padding(.horizontal)
            .padding(.vertical, 8)
            .background(.bar)
        }
    }

    @ViewBuilder private func tagging(_ match: LocalMatchState, timeline: LocalTimeline) -> some View {
        let preferred = match.favoriteEventCodes.isEmpty ? ["GOAL", "SHOT_ON", "SHOT_OFF", "RECOVERY", "TURNOVER", "SUBSTITUTION"] : match.favoriteEventCodes
        let intent = nextIntent
        Section("Captura local") {
            Picker("Equipo del evento", selection: $rivalSelected) {
                Text("Propio").tag(false)
                Text("Rival").tag(true)
            }
            .pickerStyle(.segmented)
            .disabled(draft != nil)
            if let captureError, !showCapture {
                Text(captureError).foregroundStyle(.red)
                Button("Reintentar guardado", action: saveDraft)
                Button("Cancelar captura", action: cancelDraft)
            }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 135))]) {
                ForEach(LocalCatalog.events.filter { preferred.contains($0.id) }) {
                    eventButton($0, intent: intent, match: match, timeline: timeline)
                }
            }
            if preferred.count < LocalCatalog.events.count {
                DisclosureGroup("Más eventos") {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 135))]) {
                        ForEach(LocalCatalog.events.filter { !preferred.contains($0.id) }) {
                            eventButton($0, intent: intent, match: match, timeline: timeline)
                        }
                    }
                }
            }
            if timeline.onField.isEmpty || timeline.eligibleBench.isEmpty {
                Text("La sustitución requiere un jugador en campo y un suplente elegible.")
                    .font(.footnote)
            }
        }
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
            Text(type.name).frame(maxWidth: .infinity, minHeight: 44)
        }
        .buttonStyle(.bordered)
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
