import Foundation
import Observation

@MainActor
@Observable
final class LocalMatchStore {
    struct TimeSource {
        let wallNow: () -> Date
        let monotonicMs: () -> Int

        static func live() -> Self {
            let clock = ContinuousClock()
            let origin = clock.now
            return Self(wallNow: { .now }, monotonicMs: {
                let components = origin.duration(to: clock.now).components
                return Int(components.seconds) * 1_000 + Int(components.attoseconds / 1_000_000_000_000_000)
            })
        }
    }

    private let repository: LocalMatchRepository
    private let time: TimeSource
    private var runningSince: Int?
    private(set) var current: LocalMatchState?
    private(set) var currentTimeline: LocalTimeline?
    private(set) var settings: LocalTeamSettings

    init(repository: LocalMatchRepository, time: TimeSource) throws {
        self.repository = repository
        self.time = time
        let match = try repository.openMatch()
        current = match
        currentTimeline = try match.map(repository.timeline(for:))
        settings = try repository.settings()
    }

    var needsClockRecovery: Bool { current?.phase == .running && runningSince == nil }

    func saveSettings(_ draft: LocalTeamSettings) throws {
        settings = try repository.saveSettings(draft)
    }

    func create(own: String, rival: String, side: LocalMatchState.Side, direction: LocalMatchState.Direction) throws -> UUID {
        let match = try repository.createMatch(ownName: own, opponentName: rival, side: side,
                                               direction: direction, createdAt: time.wallNow())
        current = match
        currentTimeline = try LocalTimeline.project(match: match, events: [])
        settings.ownTeamProfileId = match.ownTeam.profileId
        return match.id
    }

    func match(id: UUID) throws -> LocalMatchState? { try repository.match(id: id) }
    func history() throws -> [LocalMatchState] { try repository.history() }
    func recoveryItems() throws -> [LegacyRecoveryItem] { try repository.recoveryItems() }

    func exportSnapshot(matchID: UUID) throws -> LocalMatchExport {
        guard let match = try repository.match(id: matchID) else { throw LocalMatchRepository.ValidationError.missingMatch }
        return try LocalMatchExport(match: match, timeline: repository.timeline(for: match), exportedAt: time.wallNow())
    }

    var canTag: Bool { current?.activePeriod != nil && !needsClockRecovery }

    func timeline(matchID: UUID) throws -> LocalTimeline {
        if current?.id == matchID, let currentTimeline { return currentTimeline }
        guard let match = try repository.match(id: matchID) else { throw LocalMatchRepository.ValidationError.missingMatch }
        return try repository.timeline(for: match)
    }

    func draft(typeCode: String, teamId: UUID?, id: UUID = UUID()) throws -> LocalEventDraft {
        guard canTag, let match = current, let period = match.activePeriod else { throw TaggingError.unavailable }
        guard LocalCatalog.events.contains(where: { $0.id == typeCode }) else { throw TaggingError.unknownType }
        let elapsed = elapsedMs()
        return LocalEventDraft(id: id, matchId: match.id, typeCode: typeCode,
                               teamId: typeCode == "SUBSTITUTION" ? match.ownTeam.id : teamId,
                               periodId: period.id, matchElapsedMs: elapsed,
                               periodElapsedMs: elapsed - period.startMatchElapsedMs, capturedAt: time.wallNow())
    }

    func capture(_ draft: LocalEventDraft) throws {
        guard canTag, var match = current, match.id == draft.matchId else { throw TaggingError.unavailable }
        let nextAnchor = runningSince.map { _ in time.monotonicMs() }
        if let start = runningSince, let nextAnchor {
            match.elapsedMs = Self.elapsed(base: match.elapsedMs, start: start, now: nextAnchor)
        }
        match.checkpointAt = time.wallNow()
        let result = try repository.capture(draft, checkpoint: match)
        publish(result)
        if result.didChange { runningSince = nextAnchor }
    }

    func undoEvent(matchID: UUID, id: UUID) throws {
        publish(try repository.undoEvent(matchID: matchID, id: id, now: time.wallNow()))
    }

    @discardableResult
    func editEvent(matchID: UUID, event: LocalEventValue, details: LocalEventDetails,
                   correction: LocalEventAttribution? = nil,
                   priorCompanionID: UUID? = nil, companionID: UUID? = nil) throws -> LocalTimeline {
        let result = try repository.editEvent(matchID: matchID, id: event.id, expectedRevision: event.revision,
                                              details: details, correction: correction, priorCompanionID: priorCompanionID, companionID: companionID,
                                              now: time.wallNow())
        publish(result)
        return result.timeline
    }

    private func publish(_ result: LocalMatchRepository.EventCommit) {
        guard current?.id == result.match.id else { return }
        current = result.match
        currentTimeline = result.timeline
    }

    func elapsedMs() -> Int {
        guard let current else { return 0 }
        guard current.phase == .running, let runningSince else { return current.elapsedMs }
        return Self.elapsed(base: current.elapsedMs, start: runningSince, now: time.monotonicMs())
    }

    func startPeriod() throws {
        guard var match = current, match.phase == .preparation || match.phase == .interval else {
            throw LocalMatchRepository.ValidationError.invalidTransition
        }
        let previous = match.periods.last
        let index = match.periods.count + 1
        let now = time.wallNow()
        match.periods.append(.init(id: "\(index)T", index: index, startedAt: now, startMatchElapsedMs: match.elapsedMs,
                                   ownAttackDirection: previous?.ownAttackDirection.opposite ?? match.initialOwnAttackDirection))
        try beginRunning(match, now: now)
    }

    func pause() throws {
        var match = try runningMatch()
        stopClock(&match, now: time.wallNow())
        match.phase = .paused
        try commit(match, anchor: nil)
    }

    func resume() throws {
        guard let match = current, match.phase == .paused else { throw LocalMatchRepository.ValidationError.invalidTransition }
        try beginRunning(match, now: time.wallNow())
    }

    func checkpoint() throws {
        guard current?.phase == .running, runningSince != nil else { return }
        var match = try runningMatch()
        let nextAnchor = time.monotonicMs()
        let now = time.wallNow()
        match.elapsedMs = Self.elapsed(base: match.elapsedMs, start: runningSince ?? nextAnchor, now: nextAnchor)
        match.checkpointAt = now
        try commit(match, anchor: nextAnchor)
    }

    func recoverClock(correctedElapsedMs: Int? = nil) throws {
        guard var match = current, needsClockRecovery else { throw LocalMatchRepository.ValidationError.invalidTransition }
        let eventFloor = try repository.events(matchID: match.id).filter { $0.voidedAt == nil }.map(\.matchElapsedMs).max() ?? 0
        let confirmed = max(match.elapsedMs, eventFloor)
        let corrected = correctedElapsedMs ?? confirmed
        guard corrected >= confirmed else { throw LocalMatchRepository.ValidationError.invalidClockCorrection }
        match.elapsedMs = corrected
        match.lastStartedAt = nil
        match.checkpointAt = time.wallNow()
        match.phase = .paused
        try commit(match, anchor: nil)
    }

    @discardableResult
    func finishPeriod() throws -> LocalMatchState {
        guard let match = current, let period = match.activePeriod, !needsClockRecovery else {
            throw LocalMatchRepository.ValidationError.invalidTransition
        }
        return try finish(match, closeMatch: period.index == 2)
    }

    func close(id: UUID) throws -> LocalMatchState {
        if let existing = try repository.match(id: id), existing.phase == .closed { return existing }
        guard let match = current, match.id == id, !needsClockRecovery else {
            throw LocalMatchRepository.ValidationError.invalidTransition
        }
        return try finish(match, closeMatch: true)
    }

    func correctOrientation(to direction: LocalMatchState.Direction) throws {
        guard var match = current, let period = match.activePeriod, !needsClockRecovery else {
            throw LocalMatchRepository.ValidationError.invalidTransition
        }
        guard period.ownAttackDirection != direction else { return }
        let index = match.periods.count - 1
        match.periods[index].ownAttackDirection = direction
        match.periods[index].revision += 1
        match.periods[index].updatedAt = time.wallNow()
        try commit(match, anchor: runningSince)
    }

    private func beginRunning(_ state: LocalMatchState, now: Date) throws {
        var match = state
        match.phase = .running
        match.lastStartedAt = now
        match.checkpointAt = now
        try commit(match, anchor: time.monotonicMs())
    }

    private func finish(_ state: LocalMatchState, closeMatch: Bool) throws -> LocalMatchState {
        var match = state
        let now = time.wallNow()
        stopClock(&match, now: now)
        if match.activePeriod != nil {
            let index = match.periods.count - 1
            match.periods[index].endMatchElapsedMs = match.elapsedMs
            match.periods[index].endedAt = now
        }
        match.phase = closeMatch ? .closed : .interval
        if closeMatch { match.closedAt = now }
        return try commit(match, anchor: nil)
    }

    private func runningMatch() throws -> LocalMatchState {
        guard let match = current, match.phase == .running, runningSince != nil else {
            throw LocalMatchRepository.ValidationError.invalidTransition
        }
        return match
    }

    private func stopClock(_ match: inout LocalMatchState, now: Date) {
        match.elapsedMs = elapsedMs()
        match.lastStartedAt = nil
        match.checkpointAt = now
    }

    private static func elapsed(base: Int, start: Int, now: Int) -> Int {
        let advance = max(0, now - start)
        let (total, overflow) = base.addingReportingOverflow(advance)
        return overflow ? Int.max : total
    }

    @discardableResult
    private func commit(_ candidate: LocalMatchState, anchor: Int?) throws -> LocalMatchState {
        var match = candidate
        match.revision += 1
        try repository.save(match)
        current = match.phase == .closed ? nil : match
        if match.phase == .closed { currentTimeline = nil }
        runningSince = anchor
        return match
    }
}
