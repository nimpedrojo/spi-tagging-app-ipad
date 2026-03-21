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

    private let matchID: String
    private let matchService: MatchService
    private let catalogService: CatalogService
    private let activeMatchStore: ActiveMatchStore
    private let pendingEventStore: PendingEventStore
    private let teamConfigurationStore: TeamConfigurationStore

    private var timerTask: Task<Void, Never>?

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
        pendingEventStore.load(matchId: matchID)
        pendingCount = pendingEventStore.pendingCount(matchId: matchID)
        startDisplayRefresh()
        await loadCatalogs()
        await retryPendingEvents()
        await refreshFromBackend()
    }

    func registerEvent() async {
        isSubmitting = true
        errorMessage = nil
        defer { isSubmitting = false }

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
            guard canSubmitSubstitution else {
                isSubmitting = false
                return
            }
            selections["cambio_out"] = [selectedSubstitutionOutNumber]
            selections["cambio_in"] = [selectedSubstitutionInNumber]
        }

        do {
            let dto = RegisterEventRequestDTO(
                matchId: matchID,
                period: selectedPeriod,
                tMatchMs: activeMatchStore.elapsedMs(),
                selections: selections,
                notes: nil
            )
            let localEvent = try pendingEventStore.enqueueEvent(dto)
            pendingCount = pendingEventStore.pendingCount(matchId: matchID)
            syncMessage = "Sincronizando..."
            await pendingEventStore.sendNewlyQueuedEvent(localEvent)
            pendingCount = pendingEventStore.pendingCount(matchId: matchID)
            syncMessage = pendingCount == 0 ? "Sincronizado" : "Hay eventos pendientes"
            if selectedEventName == "Cambio" {
                applySubstitutionLocally(out: selectedSubstitutionOutNumber, in: selectedSubstitutionInNumber)
            }
            await refreshFromBackend()
            clearPendingSelection()
        } catch let error as APIError {
            errorMessage = error.displayMessage
            syncMessage = "No se pudo sincronizar"
        } catch {
            errorMessage = "Error no controlado"
            syncMessage = "No se pudo sincronizar"
        }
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

    func finishMatch() {
        stopDisplayRefresh()
        activeMatchStore.clear()
    }

    func stopTimer() {
        stopDisplayRefresh()
    }

    func pauseTimer() {
        activeMatchStore.pause()
        syncFromStoredState()
    }

    func resumeTimer() {
        activeMatchStore.resume()
        syncFromStoredState()
    }

    func startTimerIfNeeded() {
        if activeMatchStore.activeMatch?.isRunning == false {
            activeMatchStore.start()
            syncFromStoredState()
        }
    }

    func updatePeriod(_ period: String) {
        selectedPeriod = period
        activeMatchStore.setPeriod(period)
        syncFromStoredState()
    }

    func retryPendingEvents() async {
        await pendingEventStore.retryPendingEvents(matchId: matchID)
        pendingCount = pendingEventStore.pendingCount(matchId: matchID)
        syncMessage = pendingCount == 0 ? "Sincronizado" : "Hay eventos pendientes"
        await refreshFromBackend()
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
            title = "\(bundle.meta.teams.home) vs \(bundle.meta.teams.away)"
            activeMatchStore.updateVisibleScore(home: bundle.meta.score.home, away: bundle.meta.score.away)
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
        pendingCount = pendingEventStore.pendingCount(matchId: matchID)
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
