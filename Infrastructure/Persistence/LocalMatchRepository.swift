import Foundation
import SwiftData

@MainActor
final class LocalMatchRepository {
    enum ValidationError: LocalizedError {
        case openMatchExists, requiredNames, invalidRoster, missingMatch, staleMatch, invalidSnapshot
        case invalidTransition, invalidClockCorrection

        var errorDescription: String? {
            switch self {
            case .openMatchExists: "Ya hay un partido abierto. Reanúdalo o ciérralo primero."
            case .requiredNames: "Indica los nombres de ambos equipos."
            case .invalidRoster: "Completa los nombres y dorsales de la plantilla. Cada dorsal debe ser único."
            case .missingMatch: "El partido ya no está disponible."
            case .staleMatch: "El partido ha cambiado. Vuelve a abrirlo antes de repetir la acción."
            case .invalidSnapshot: "No se pudo leer el estado guardado del partido."
            case .invalidTransition: "Esta acción no está disponible en el estado actual del reloj."
            case .invalidClockCorrection: "El tiempo corregido debe conservar el último acumulado confirmado."
            }
        }
    }

    let persistence: PersistenceController
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    static func open(at url: URL, saveChanges: @escaping (ModelContext) throws -> Void = { try $0.save() }) throws -> LocalMatchRepository {
        let schema = Schema([LocalMatch.self, LocalEvent.self, LocalProfile.self, LegacyRecoveryRecord.self])
        return try LocalMatchRepository(persistence: PersistenceController(storeURL: url, schema: schema, saveChanges: saveChanges))
    }

    init(persistence: PersistenceController) {
        self.persistence = persistence
    }

    func settings() throws -> LocalTeamSettings {
        guard let profile = try profile() else { return LocalTeamSettings() }
        return try decoder.decode(LocalTeamSettings.self, from: profile.settings)
    }

    func saveSettings(_ settings: LocalTeamSettings) throws -> LocalTeamSettings {
        let validated = try Self.validatedSettings(settings)
        let data = try encoder.encode(validated)
        let profile = try profile()
        try persistence.transaction { context in
            if let profile { profile.settings = data } else { context.insert(LocalProfile(settings: data)) }
        }
        return validated
    }

    static func validatedSettings(_ input: LocalTeamSettings) throws -> LocalTeamSettings {
        var settings = input
        settings.team.teamName = settings.team.teamName.trimmingCharacters(in: .whitespacesAndNewlines)
        for index in settings.team.players.indices {
            settings.team.players[index].name = settings.team.players[index].name.trimmingCharacters(in: .whitespacesAndNewlines)
            settings.team.players[index].number = settings.team.players[index].number.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        let players = settings.team.players
        guard players.allSatisfy({ !$0.name.isEmpty && !$0.number.isEmpty }),
              Set(players.map(\.id)).count == players.count,
              Set(players.map(\.number)).count == players.count else { throw ValidationError.invalidRoster }
        let selected = Set(settings.favoriteEventCodes)
        settings.favoriteEventCodes = LocalCatalog.events.map(\.id).filter { selected.contains($0) }
        return settings
    }

    func createMatch(ownName: String, opponentName: String, side: LocalMatchState.Side,
                     direction: LocalMatchState.Direction, createdAt: Date) throws -> LocalMatchState {
        let ownName = ownName.trimmingCharacters(in: .whitespacesAndNewlines)
        let opponentName = opponentName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !ownName.isEmpty, !opponentName.isEmpty else { throw ValidationError.requiredNames }
        guard try openMatch() == nil else { throw ValidationError.openMatchExists }
        let settings = try settings()
        let own = LocalMatchState.Team(id: UUID(), name: ownName, players: settings.team.players.map(LocalMatchState.FrozenPlayer.init))
        let rival = LocalMatchState.Team(id: UUID(), name: opponentName, players: [])
        let state = LocalMatchState(
            id: UUID(), createdAt: createdAt, ownSide: side, home: side == .home ? own : rival,
            away: side == .away ? own : rival, initialOwnAttackDirection: direction,
            catalogVersion: LocalCatalog.version, zoneLayout: LocalCatalog.zoneLayout,
            favoriteEventCodes: settings.favoriteEventCodes
        )
        let data = try encoder.encode(state)
        try persistence.transaction { $0.insert(LocalMatch(id: state.id, snapshot: data)) }
        return state
    }

    func openMatch() throws -> LocalMatchState? {
        let rows = try persistence.fetch(FetchDescriptor<LocalMatch>(predicate: #Predicate { $0.closedAt == nil }))
        guard rows.count <= 1 else { throw ValidationError.invalidSnapshot }
        return try rows.first.map(decode)
    }

    func match(id: UUID) throws -> LocalMatchState? { try record(id).map(decode) }

    func history() throws -> [LocalMatchState] {
        try persistence.fetch(FetchDescriptor<LocalMatch>(predicate: #Predicate { $0.closedAt != nil }))
            .map(decode).sorted { ($0.closedAt ?? $0.createdAt) > ($1.closedAt ?? $1.createdAt) }
    }

    func save(_ state: LocalMatchState) throws {
        guard let row = try record(state.id) else { throw ValidationError.missingMatch }
        let stored = try decode(row)
        guard state.revision == stored.revision + 1, stored.phase != .closed else { throw ValidationError.staleMatch }
        let data = try encoder.encode(state)
        try persistence.transaction { _ in
            row.snapshot = data
            row.closedAt = state.closedAt
        }
    }

    func events(matchID: UUID) throws -> [LocalEvent] {
        let descriptor = FetchDescriptor<LocalEvent>(predicate: #Predicate { $0.matchId == matchID },
                                                    sortBy: [SortDescriptor(\.sequence)])
        return try persistence.fetch(descriptor)
    }

    func recoveryItems() throws -> [LegacyRecoveryItem] {
        try persistence.fetch(FetchDescriptor<LegacyRecoveryRecord>(sortBy: [SortDescriptor(\.id)]))
            .map { try decoder.decode(LegacyRecoveryItem.self, from: $0.snapshot) }
    }

    func needsMigration() throws -> Bool { (try profile()?.migrationVersion ?? 0) < 1 }

    func commitMigration(items: [LegacyRecoveryItem], settings: LocalTeamSettings?) throws {
        let profile = try profile()
        guard (profile?.migrationVersion ?? 0) < 1 else { return }
        let records = try items.map { try LegacyRecoveryRecord(id: $0.id, snapshot: encoder.encode($0)) }
        let configuration = try encoder.encode(settings ?? LocalTeamSettings())
        try persistence.transaction { context in
            let target = profile ?? LocalProfile(settings: configuration)
            if profile == nil { context.insert(target) }
            for record in records { context.insert(record) }
            target.migrationVersion = 1
        }
    }

    private func profile() throws -> LocalProfile? {
        try persistence.fetch(FetchDescriptor<LocalProfile>()).first
    }

    private func record(_ id: UUID) throws -> LocalMatch? {
        try persistence.fetch(FetchDescriptor<LocalMatch>(predicate: #Predicate { $0.id == id })).first
    }

    private func decode(_ row: LocalMatch) throws -> LocalMatchState {
        let state = try decoder.decode(LocalMatchState.self, from: row.snapshot)
        guard state.id == row.id, state.closedAt == row.closedAt,
              (state.phase == .closed) == (state.closedAt != nil) else { throw ValidationError.invalidSnapshot }
        return state
    }
}

extension LocalMatchRepository {
    struct EventCommit {
        let match: LocalMatchState
        let timeline: LocalTimeline
        let didChange: Bool
    }

    func timeline(for match: LocalMatchState) throws -> LocalTimeline {
        try LocalTimeline.project(match: match, events: events(matchID: match.id).map { try LocalEventValue($0, decoder: decoder) })
    }

    func capture(_ draft: LocalEventDraft, checkpoint: LocalMatchState) throws -> EventCommit {
        guard let row = try record(draft.matchId) else { throw ValidationError.missingMatch }
        let stored = try decode(row)
        let rows = try events(matchID: draft.matchId)
        var values = try rows.map { try LocalEventValue($0, decoder: decoder) }
        let intentID = draft.id
        let descriptor = FetchDescriptor<LocalEvent>(predicate: #Predicate { $0.id == intentID })
        if let prior = try persistence.fetch(descriptor).first {
            let existing = try LocalEventValue(prior, decoder: decoder)
            guard existing.matchId == draft.matchId, existing.typeCode == draft.typeCode,
                  existing.teamId == draft.teamId, existing.periodId == draft.periodId,
                  existing.matchElapsedMs == draft.matchElapsedMs, existing.periodElapsedMs == draft.periodElapsedMs,
                  existing.capturedAt == draft.capturedAt,
                  existing.typeCode != "SUBSTITUTION" || (
                    existing.details.attributes.outPlayerId == draft.details.attributes.outPlayerId &&
                    existing.details.attributes.inPlayerId == draft.details.attributes.inPlayerId
                  ),
                  LocalCatalog.events.first(where: { $0.id == existing.typeCode })?.zone != .required ||
                    existing.details.zone == draft.details.zone else { throw TaggingError.duplicateIntent }
            return try EventCommit(match: stored, timeline: LocalTimeline.project(match: stored, events: values), didChange: false)
        }
        guard checkpoint.id == stored.id, checkpoint.revision == stored.revision,
              let period = stored.activePeriod, period.id == draft.periodId else { throw TaggingError.unavailable }
        guard checkpoint.elapsedMs >= stored.elapsedMs, draft.matchElapsedMs <= checkpoint.elapsedMs,
              (values.last?.sequence ?? 0) < Int.max else { throw TaggingError.invalidTime }
        let next = LocalEventValue(draft: draft, sequence: (values.last?.sequence ?? 0) + 1)
        values.append(next)
        var updated = stored
        updated.elapsedMs = checkpoint.elapsedMs
        updated.checkpointAt = checkpoint.checkpointAt
        let newRow = try LocalEvent(id: next.id, matchId: next.matchId, sequence: next.sequence, typeCode: next.typeCode,
                                    teamId: next.teamId, periodId: next.periodId, matchElapsedMs: next.matchElapsedMs,
                                    periodElapsedMs: next.periodElapsedMs, capturedAt: next.capturedAt, zone: next.details.zone,
                                    playerId: next.details.playerId, notes: next.details.notes, attributes: next.details.attributes)
        newRow.linkedPenaltyEventId = next.details.linkedPenaltyEventId
        return try commitEvents(match: updated, row: row, events: values) { $0.insert(newRow) }
    }

    func undoEvent(matchID: UUID, id: UUID, now: Date) throws -> EventCommit {
        guard let row = try record(matchID) else { throw ValidationError.missingMatch }
        let match = try decode(row)
        let rows = try events(matchID: matchID)
        var values = try rows.map { try LocalEventValue($0, decoder: decoder) }
        guard let index = values.firstIndex(where: { $0.id == id }) else { throw TaggingError.unknownEvent }
        if values[index].voidedAt != nil {
            return try EventCommit(match: match, timeline: LocalTimeline.project(match: match, events: values), didChange: false)
        }
        guard match.phase != .closed, values.lastIndex(where: { $0.voidedAt == nil }) == index else {
            throw TaggingError.staleUndo
        }
        values[index].voidedAt = now
        values[index].revision += 1
        let revision = values[index].revision
        return try commitEvents(match: match, row: row, events: values) { _ in
            rows[index].voidedAt = now
            rows[index].revision = revision
        }
    }

    func editEvent(matchID: UUID, id: UUID, expectedRevision: Int, details: LocalEventDetails,
                   priorCompanionID: UUID?, companionID: UUID?, now: Date) throws -> EventCommit {
        guard let row = try record(matchID) else { throw ValidationError.missingMatch }
        let match = try decode(row)
        let rows = try events(matchID: matchID)
        var values = try rows.map { try LocalEventValue($0, decoder: decoder) }
        guard let index = values.firstIndex(where: { $0.id == id }) else { throw TaggingError.unknownEvent }
        let original = values[index]
        guard original.voidedAt == nil, original.revision == expectedRevision else { throw TaggingError.staleEdit }
        if LocalCatalog.events.first(where: { $0.id == original.typeCode })?.zone == .required,
           original.details.zone != details.zone { throw TaggingError.invalidZone }
        guard original.details.attributes.outPlayerId == details.attributes.outPlayerId,
              original.details.attributes.inPlayerId == details.attributes.inPlayerId else { throw TaggingError.invalidSubstitution }
        if let penaltyID = original.details.linkedPenaltyEventId,
           values.contains(where: { $0.id == penaltyID && $0.voidedAt != nil }),
           details.linkedPenaltyEventId != penaltyID { throw TaggingError.invalidPenaltyLink }
        var changed: [Int] = []
        if details != original.details {
            values[index].details = details
            changed.append(index)
        }
        if original.typeCode == "PENALTY" {
            let existing = values.firstIndex { $0.voidedAt == nil && $0.details.linkedPenaltyEventId == id }
            guard existing.map({ values[$0].id }) == priorCompanionID else { throw TaggingError.staleEdit }
            if companionID != priorCompanionID {
                if let existing {
                    values[existing].details.linkedPenaltyEventId = nil
                    changed.append(existing)
                }
                if let companionID {
                    guard let companion = values.firstIndex(where: { $0.id == companionID && $0.voidedAt == nil }),
                          values[companion].details.linkedPenaltyEventId == nil,
                          LocalTimeline.canLink(values[companion], to: values[index]) else { throw TaggingError.invalidPenaltyLink }
                    values[companion].details.linkedPenaltyEventId = id
                    changed.append(companion)
                }
            }
        } else if priorCompanionID != nil || companionID != nil { throw TaggingError.invalidPenaltyLink }
        guard !changed.isEmpty else {
            return try EventCommit(match: match, timeline: LocalTimeline.project(match: match, events: values), didChange: false)
        }
        for position in changed {
            values[position].updatedAt = now
            values[position].revision += 1
        }
        let updates = try changed.map { position in
            let event = values[position]
            return (rows[position], event, try event.details.zone.map { try encoder.encode($0) }, try encoder.encode(event.details.attributes))
        }
        return try commitEvents(match: match, row: row, events: values) { _ in
            for (stored, event, zone, attributes) in updates {
                stored.playerId = event.details.playerId
                stored.notes = event.details.notes
                stored.linkedPenaltyEventId = event.details.linkedPenaltyEventId
                stored.zoneData = zone
                stored.attributesData = attributes
                stored.revision = event.revision
                stored.updatedAt = event.updatedAt
            }
        }
    }

    private func commitEvents(match: LocalMatchState, row: LocalMatch, events: [LocalEventValue],
                              changes: (ModelContext) -> Void) throws -> EventCommit {
        var updated = match
        updated.revision += 1
        let timeline = try LocalTimeline.project(match: updated, events: events)
        let data = try encoder.encode(updated)
        try persistence.transaction { context in
            changes(context)
            row.snapshot = data
        }
        return EventCommit(match: updated, timeline: timeline, didChange: true)
    }
}
