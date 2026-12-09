import SwiftUI

struct LiveMatchView: View {
    @Environment(AppDependencies.self) private var dependencies
    let matchID: UUID
    @State private var error: String?
    @State private var closed: LocalMatchState?
    @State private var confirmClose = false
    @State private var confirmOrientation = false
    @State private var correctedSeconds = ""

    var body: some View {
        Group {
            if let match = dependencies.matches.current, match.id == matchID {
                Form {
                    Section {
                        Text("\(match.home.name) · \(match.away.name)")
                        TimelineView(.periodic(from: .now, by: 1)) { _ in
                            let elapsed = dependencies.matches.elapsedMs()
                            LabeledContent("Tiempo total", value: Self.timeLabel(elapsed))
                            if let period = match.activePeriod {
                                LabeledContent(period.id, value: Self.timeLabel(elapsed - period.startMatchElapsedMs))
                            }
                        }
                        LabeledContent("Ataque propio", value: match.displayedDirection.label)
                    }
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
                    if let error { Text(error).foregroundStyle(.red) }
                    DisclosureGroup("Catálogo local") {
                        ForEach(LocalCatalog.events) { Text($0.name) }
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
