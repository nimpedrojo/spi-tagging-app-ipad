import Foundation
import Observation

@MainActor
@Observable
final class ActiveMatchStore {
    private let persistence: PersistenceController

    private(set) var activeMatch: StoredActiveMatch?
    var hasActiveMatch: Bool { activeMatch != nil }

    init(persistence: PersistenceController) {
        self.persistence = persistence
    }

    func load() {
        activeMatch = persistence.fetchActiveMatch()
    }

    func saveNewMatch(matchId: String, homeTeam: String, awayTeam: String, playsAs: String, startedAt: Date = .now) {
        activeMatch = persistence.upsertActiveMatch(
            matchId: matchId,
            homeTeam: homeTeam,
            awayTeam: awayTeam,
            playsAs: playsAs,
            currentPeriod: "1T",
            isRunning: true,
            accumulatedElapsedMs: 0,
            lastStartedAt: startedAt,
            scoreHomeVisible: 0,
            scoreAwayVisible: 0
        )
    }

    func start(at date: Date = .now) {
        guard let activeMatch else { return }
        guard !activeMatch.isRunning else { return }
        persist(
            currentPeriod: activeMatch.currentPeriod,
            isRunning: true,
            accumulatedElapsedMs: activeMatch.accumulatedElapsedMs,
            lastStartedAt: date,
            scoreHomeVisible: activeMatch.scoreHomeVisible,
            scoreAwayVisible: activeMatch.scoreAwayVisible
        )
    }

    func pause(at date: Date = .now) {
        guard let activeMatch else { return }
        guard activeMatch.isRunning else { return }
        let elapsed = elapsedMs(at: date)
        persist(
            currentPeriod: activeMatch.currentPeriod,
            isRunning: false,
            accumulatedElapsedMs: elapsed,
            lastStartedAt: nil,
            scoreHomeVisible: activeMatch.scoreHomeVisible,
            scoreAwayVisible: activeMatch.scoreAwayVisible
        )
    }

    func resume(at date: Date = .now) {
        start(at: date)
    }

    func setPeriod(_ period: String) {
        guard let activeMatch else { return }
        persist(
            currentPeriod: period,
            isRunning: activeMatch.isRunning,
            accumulatedElapsedMs: activeMatch.accumulatedElapsedMs,
            lastStartedAt: activeMatch.lastStartedAt,
            scoreHomeVisible: activeMatch.scoreHomeVisible,
            scoreAwayVisible: activeMatch.scoreAwayVisible
        )
    }

    func updateVisibleScore(home: Int, away: Int) {
        guard let activeMatch else { return }
        persist(
            currentPeriod: activeMatch.currentPeriod,
            isRunning: activeMatch.isRunning,
            accumulatedElapsedMs: activeMatch.accumulatedElapsedMs,
            lastStartedAt: activeMatch.lastStartedAt,
            scoreHomeVisible: home,
            scoreAwayVisible: away
        )
    }

    func elapsedMs(at date: Date = .now) -> Int {
        guard let activeMatch else { return 0 }
        guard activeMatch.isRunning, let lastStartedAt = activeMatch.lastStartedAt else {
            return activeMatch.accumulatedElapsedMs
        }
        let runningMs = max(0, Int(date.timeIntervalSince(lastStartedAt) * 1000))
        return activeMatch.accumulatedElapsedMs + runningMs
    }

    func formattedElapsed(at date: Date = .now) -> String {
        Self.format(milliseconds: elapsedMs(at: date))
    }

    func statusText() -> String {
        guard let activeMatch else { return "Sin partido" }
        return activeMatch.isRunning ? "Corriendo" : "Pausado"
    }

    func clear() {
        persistence.clearActiveMatch()
        persistence.clearPendingEvents()
        activeMatch = nil
    }

    private func persist(
        currentPeriod: String,
        isRunning: Bool,
        accumulatedElapsedMs: Int,
        lastStartedAt: Date?,
        scoreHomeVisible: Int,
        scoreAwayVisible: Int
    ) {
        guard let activeMatch else { return }
        self.activeMatch = persistence.upsertActiveMatch(
            matchId: activeMatch.matchId,
            homeTeam: activeMatch.homeTeam,
            awayTeam: activeMatch.awayTeam,
            playsAs: activeMatch.playsAs,
            currentPeriod: currentPeriod,
            isRunning: isRunning,
            accumulatedElapsedMs: accumulatedElapsedMs,
            lastStartedAt: lastStartedAt,
            scoreHomeVisible: scoreHomeVisible,
            scoreAwayVisible: scoreAwayVisible
        )
    }

    private static func format(milliseconds: Int) -> String {
        let totalSeconds = max(0, milliseconds / 1000)
        let minutes = totalSeconds / 60
        let seconds = totalSeconds % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }
}
