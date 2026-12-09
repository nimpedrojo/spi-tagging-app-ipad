import Foundation
import Observation

@MainActor
@Observable
final class LiveMatchViewModel {
    struct RecentEvent: Identifiable, Equatable {
        let id: UUID
        let title: String
        let subtitle: String
    }

    private struct EventDraft {
        let id = UUID()
        let createdAt = Date.now
        let request: RegisterEventRequestDTO
    }

    private let matchID: String
    private let matchService: MatchService
    private let catalogService: CatalogService
    private let activeMatchStore: ActiveMatchStore
    private let pendingEventStore: PendingEventStore
    private let teamConfigurationStore: TeamConfigurationStore

    private var timerTask: Task<Void, Never>?
    private var eventDraft: EventDraft?
    var hasUncommittedEvent: Bool { eventDraft != nil }

    var title = "Partido"
    var recentEvents: [RecentEvent] = []
    var eventTypes: [CatalogItem] = []
    var zones: [CatalogItem] = []
    var playerNumbers: [String] = []
    var onFieldPlayerNumbers: [String] = []
    var benchPlayerNumbers: [String] = []
    var selectedPeriod = "1T"
    var selectedTeamLabel = "Equipo propio"
    var selectedEventName = ""
    var selectedZoneCode = ""
    var selectedPlayerNumber = ""
    var selectedSubstitutionOutNumber = ""
    var selectedSubstitutionInNumber = ""
    var isLoadingCatalogs = false
    var isSubmitting = false
    var errorMessage: String?
    var syncMessage: String?
    var scoreText = "0 - 0"
    var statusText = "Pausado"
    var formattedTimer = "00:00"
    var pendingCount = 0

    init(
        matchID: String,
        matchService: MatchService,
        catalogService: CatalogService,
        activeMatchStore: ActiveMatchStore,
        pendingEventStore: PendingEventStore,
        teamConfigurationStore: TeamConfigurationStore
    ) {
        self.matchID = matchID
        self.matchService = matchService
        self.catalogService = catalogService
        self.activeMatchStore = activeMatchStore
        self.pendingEventStore = pendingEventStore
        self.teamConfigurationStore = teamConfigurationStore
        self.playerNumbers = teamConfigurationStore.configuration.players.map(\.number).sorted()
        self.onFieldPlayerNumbers = teamConfigurationStore.configuration.players
            .filter(\.isStarter)
            .map(\.number)
            .sorted()
        self.benchPlayerNumbers = teamConfigurationStore.configuration.players
            .filter { !$0.isStarter }
            .map(\.number)
            .sorted()
    }

    func load() async {
        syncFromStoredState()
        refreshPendingCount()
        startDisplayRefresh()
        await loadCatalogs()
        await refreshFromBackend()
    }

    @discardableResult
    func registerEvent() async -> Bool {
        guard !isSubmitting else { return false }
        guard activeMatchStore.activeMatch?.matchId == matchID else {
            errorMessage = "Este partido ya no está activo en esta vista."
            return false
        }
        if eventDraft == nil {
            guard let request = makeEventRequest() else { return false }
            eventDraft = EventDraft(request: request)
        }
        guard let draft = eventDraft else { return false }
        isSubmitting = true
        errorMessage = nil
        syncMessage = nil
        defer { isSubmitting = false }

        let delivery: PendingEventStore.Delivery
        do {
            delivery = try await pendingEventStore.recordEvent(draft.request, localID: draft.id, createdAt: draft.createdAt)
        } catch {
            errorMessage = "No se pudo guardar el evento. Reintenta o descarta la selección."
            return false
        }

        clearPendingSelection()
        refreshPendingCount()
        switch delivery {
        case .confirmed:
            syncMessage = "Guardado y enviado"
            await refreshFromBackend()
        case .unconfirmed:
            syncMessage = "Guardado en este dispositivo. Envío sin confirmar."
            if let out = draft.request.selections["cambio_out"]?.first,
               let incoming = draft.request.selections["cambio_in"]?.first {
                applySubstitutionLocally(out: out, in: incoming)
            }
        case .statusNotSaved:
            syncMessage = "Evento guardado. No se pudo guardar el estado del envío."
        }
        return true
    }

    private func makeEventRequest() -> RegisterEventRequestDTO? {
        guard !selectedEventName.isEmpty else { return nil }
        var selections: [String: [String]] = [
            "evento": [selectedEventName],
            "equipo": [selectedTeamLabel]
        ]
        if !selectedZoneCode.isEmpty {
            selections["zona"] = [selectedZoneCode]
        }
        if !selectedPlayerNumber.isEmpty {
            selections["jugador"] = [selectedPlayerNumber]
        }
        if selectedEventName == "Cambio" {
            guard canSubmitSubstitution else { return nil }
            selections["cambio_out"] = [selectedSubstitutionOutNumber]
            selections["cambio_in"] = [selectedSubstitutionInNumber]
        }
        return RegisterEventRequestDTO(
            matchId: matchID,
            period: selectedPeriod,
            tMatchMs: activeMatchStore.elapsedMs(),
            selections: selections,
            notes: nil
        )
    }

    var canSubmitSubstitution: Bool {
        !selectedSubstitutionOutNumber.isEmpty &&
        !selectedSubstitutionInNumber.isEmpty &&
        selectedSubstitutionOutNumber != selectedSubstitutionInNumber &&
        onFieldPlayerNumbers.contains(selectedSubstitutionOutNumber) &&
        benchPlayerNumbers.contains(selectedSubstitutionInNumber)
    }

    func prepareSubstitutionSelection() {
        if !onFieldPlayerNumbers.contains(selectedSubstitutionOutNumber) {
            selectedSubstitutionOutNumber = onFieldPlayerNumbers.first ?? ""
        }
        if !benchPlayerNumbers.contains(selectedSubstitutionInNumber) {
            selectedSubstitutionInNumber = benchPlayerNumbers.first ?? ""
        }
        selectedEventName = "Cambio"
    }

    func clearPendingSelection() {
        eventDraft = nil
        selectedEventName = ""
        selectedZoneCode = ""
        selectedPlayerNumber = ""
        selectedSubstitutionOutNumber = ""
        selectedSubstitutionInNumber = ""
    }

    func undoLastEvent() async {
        do {
            try await matchService.undoLastEvent(matchId: matchID)
            await refreshFromBackend()
        } catch let error as APIError {
            errorMessage = error.displayMessage
        } catch {
            errorMessage = "Error no controlado"
        }
    }

    func leaveMatch() {
        stopDisplayRefresh()
    }

    func pauseTimer() {
        updateClock { try activeMatchStore.pause() }
    }

    func startTimerIfNeeded() {
        updateClock { try activeMatchStore.start() }
    }

    private func updateClock(_ update: () throws -> Void) {
        guard activeMatchStore.activeMatch?.matchId == matchID else { return }
        do {
            try update()
            syncFromStoredState()
            errorMessage = nil
        } catch {
            errorMessage = "No se pudo guardar el cambio de reloj."
        }
    }

    private func refreshPendingCount() {
        do {
            pendingCount = try pendingEventStore.pendingCount(matchId: matchID)
        } catch {
            errorMessage = "No se pudieron leer los eventos locales."
        }
    }

    private func stopDisplayRefresh() {
        timerTask?.cancel()
        timerTask = nil
    }

    private func loadCatalogs() async {
        isLoadingCatalogs = true
        defer { isLoadingCatalogs = false }

        do {
            async let types = catalogService.fetchEventTypes()
            async let zones = catalogService.fetchZones()
            self.eventTypes = try await types
            self.zones = try await zones
        } catch let error as APIError {
            self.errorMessage = error.displayMessage
        } catch {
            self.errorMessage = "Error cargando catalogos"
        }
    }

    private func refreshFromBackend() async {
        do {
            let bundle = try await matchService.exportMatch(matchId: matchID)
            guard activeMatchStore.activeMatch?.matchId == matchID else { return }
            do {
                try activeMatchStore.updateVisibleScore(home: bundle.meta.score.home, away: bundle.meta.score.away)
            } catch {
                errorMessage = "No se pudo guardar el marcador recibido."
                return
            }
            title = "\(bundle.meta.teams.home) vs \(bundle.meta.teams.away)"
            scoreText = "\(bundle.meta.score.home) - \(bundle.meta.score.away)"
            syncLineup(from: bundle)
            recentEvents = bundle.events.suffix(8).reversed().map { event in
                let eventName = event.selections["evento"]?.first ?? "Evento"
                let team = event.selections["equipo"]?.first ?? "-"
                let player = event.selections["jugador"]?.first ?? "-"
                let zone = event.selections["zona"]?.first ?? "-"
                let changeOut = event.selections["cambio_out"]?.first
                let changeIn = event.selections["cambio_in"]?.first
                let subtitle = if eventName == "Cambio", let changeOut, let changeIn {
                    "\(team) · Sale \(changeOut) · Entra \(changeIn)"
                } else {
                    "\(team) · Jugador \(player) · Zona \(zone)"
                }
                return RecentEvent(
                    id: UUID(),
                    title: eventName,
                    subtitle: subtitle
                )
            }
        } catch let error as APIError {
            errorMessage = error.displayMessage
        } catch {
            errorMessage = "No se pudo refrescar el partido"
        }
    }

    private func startDisplayRefresh() {
        timerTask?.cancel()
        timerTask = Task {
            while !Task.isCancelled {
                syncFromStoredState()
                try? await Task.sleep(for: .seconds(1))
            }
        }
    }

    private func syncFromStoredState() {
        guard let activeMatch = activeMatchStore.activeMatch else {
            formattedTimer = "00:00"
            statusText = "Sin partido"
            return
        }
        selectedPeriod = activeMatch.currentPeriod
        formattedTimer = activeMatchStore.formattedElapsed()
        statusText = activeMatchStore.statusText()
        scoreText = "\(activeMatch.scoreHomeVisible) - \(activeMatch.scoreAwayVisible)"
    }

    private func syncLineup(from bundle: MatchExportBundle) {
        var onField = Set(bundle.lineup.ownTeam.starting)
        var bench = Set(bundle.lineup.ownTeam.bench)

        if onField.isEmpty && bench.isEmpty {
            onField = Set(teamConfigurationStore.configuration.players.filter(\.isStarter).map(\.number))
            bench = Set(teamConfigurationStore.configuration.players.filter { !$0.isStarter }.map(\.number))
        }

        for event in bundle.events {
            guard event.selections["evento"]?.first == "Cambio" else { continue }
            guard let outNumber = event.selections["cambio_out"]?.first,
                  let inNumber = event.selections["cambio_in"]?.first else { continue }
            onField.remove(outNumber)
            bench.remove(inNumber)
            onField.insert(inNumber)
            bench.insert(outNumber)
        }

        onFieldPlayerNumbers = onField.sorted()
        benchPlayerNumbers = bench.sorted()
    }

    private func applySubstitutionLocally(out outNumber: String, in inNumber: String) {
        guard onFieldPlayerNumbers.contains(outNumber), benchPlayerNumbers.contains(inNumber) else { return }
        onFieldPlayerNumbers.removeAll { $0 == outNumber }
        benchPlayerNumbers.removeAll { $0 == inNumber }
        onFieldPlayerNumbers.append(inNumber)
        benchPlayerNumbers.append(outNumber)
        onFieldPlayerNumbers.sort()
        benchPlayerNumbers.sort()
    }
}
