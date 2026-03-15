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
    var selectedPeriod = "1T"
    var selectedTeamLabel = "Equipo propio"
    var selectedEventName = ""
    var selectedZoneCode = ""
    var selectedPlayerNumber = ""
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
    }

    func load() async {
        syncFromStoredState()
        pendingEventStore.load(matchId: matchID)
        pendingCount = pendingEventStore.pendingCount(matchId: matchID)
        startDisplayRefresh()
        await withTaskGroup(of: Void.self) { group in
            group.addTask { await self.loadCatalogs() }
            group.addTask { await self.refreshFromBackend() }
            group.addTask { await self.retryPendingEvents() }
        }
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
            await refreshFromBackend()
            selectedEventName = ""
            selectedZoneCode = ""
            selectedPlayerNumber = ""
        } catch let error as APIError {
            errorMessage = error.displayMessage
            syncMessage = "No se pudo sincronizar"
        } catch {
            errorMessage = "Error no controlado"
            syncMessage = "No se pudo sincronizar"
        }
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
            recentEvents = bundle.events.suffix(8).reversed().map { event in
                let eventName = event.selections["evento"]?.first ?? "Evento"
                let team = event.selections["equipo"]?.first ?? "-"
                let player = event.selections["jugador"]?.first ?? "-"
                let zone = event.selections["zona"]?.first ?? "-"
                return RecentEvent(
                    id: UUID(),
                    title: eventName,
                    subtitle: "\(team) · Jugador \(player) · Zona \(zone)"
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
}
