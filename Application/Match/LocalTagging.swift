import Foundation

struct LocalEventDetails: Equatable {
    var zone: LocalEvent.Zone?
    var playerId: UUID?
    var notes: String?
    var attributes = LocalEvent.Attributes()
    var linkedPenaltyEventId: UUID?
}

struct LocalEventDraft: Identifiable {
    let id: UUID
    let matchId: UUID
    let typeCode: String
    var teamId: UUID?
    let periodId: String
    let matchElapsedMs: Int
    let periodElapsedMs: Int
    let capturedAt: Date
    var details = LocalEventDetails()
}

struct LocalEventAttribution: Equatable {
    var typeCode: String
    var teamId: UUID?
}

struct LocalEventCorrection: Codable, Equatable {
    let replacedRevision: Int
    let correctedAt: Date
    let typeCode: String
    let teamId: UUID?
    let zone: LocalEvent.Zone?
    let outPlayerId: UUID?
    let inPlayerId: UUID?

    init(previous: LocalEventValue, at: Date) {
        replacedRevision = previous.revision
        correctedAt = at
        typeCode = previous.typeCode
        teamId = previous.teamId
        zone = previous.details.zone
        outPlayerId = previous.details.attributes.outPlayerId
        inPlayerId = previous.details.attributes.inPlayerId
    }
}

/// Existing rows contain the attributes directly. When a correction is recorded,
/// the same column stores this envelope to keep the SwiftData schema stable.
struct LocalEventPayload: Codable {
    let attributes: LocalEvent.Attributes
    let corrections: [LocalEventCorrection]
}

struct LocalEventValue: Identifiable, Equatable {
    let id: UUID
    let matchId: UUID
    let sequence: Int
    var typeCode: String
    var teamId: UUID?
    let periodId: String
    let matchElapsedMs: Int
    let periodElapsedMs: Int
    let capturedAt: Date?
    var revision = 1
    var updatedAt: Date?
    var voidedAt: Date?
    var corrections: [LocalEventCorrection] = []
    var details: LocalEventDetails

    init(draft: LocalEventDraft, sequence: Int) {
        id = draft.id
        matchId = draft.matchId
        self.sequence = sequence
        typeCode = draft.typeCode
        teamId = draft.teamId
        periodId = draft.periodId
        matchElapsedMs = draft.matchElapsedMs
        periodElapsedMs = draft.periodElapsedMs
        capturedAt = draft.capturedAt
        details = draft.details
    }

    init(_ row: LocalEvent, decoder: JSONDecoder) throws {
        id = row.id
        matchId = row.matchId
        sequence = row.sequence
        typeCode = row.typeCode
        teamId = row.teamId
        periodId = row.periodId
        matchElapsedMs = row.matchElapsedMs
        periodElapsedMs = row.periodElapsedMs
        capturedAt = row.capturedAt
        revision = row.revision
        updatedAt = row.updatedAt
        voidedAt = row.voidedAt
        let payload = try decoder.decode(EventPayloadReader.self, from: row.attributesData)
        corrections = payload.corrections
        details = try LocalEventDetails(
            zone: row.zoneData.map { try decoder.decode(LocalEvent.Zone.self, from: $0) },
            playerId: row.playerId, notes: row.notes, attributes: payload.attributes,
            linkedPenaltyEventId: row.linkedPenaltyEventId
        )
    }

    private struct EventPayloadReader: Decodable {
        private enum CodingKeys: String, CodingKey { case attributes, corrections }
        let attributes: LocalEvent.Attributes
        let corrections: [LocalEventCorrection]

        init(from decoder: Decoder) throws {
            let object = try decoder.container(keyedBy: CodingKeys.self)
            if object.contains(.attributes) || object.contains(.corrections) {
                attributes = try object.decode(LocalEvent.Attributes.self, forKey: .attributes)
                corrections = try object.decode([LocalEventCorrection].self, forKey: .corrections)
            } else {
                attributes = try LocalEvent.Attributes(from: decoder)
                corrections = []
            }
        }
    }
}

enum TaggingError: LocalizedError {
    case unavailable, unknownType, unknownEvent, duplicateIntent, invalidTime, invalidTeam, invalidPlayer
    case invalidZone, invalidAttributes, missingObservation, invalidSubstitution, invalidPenaltyLink, staleEdit, staleUndo

    var errorDescription: String? {
        switch self {
        case .unavailable: "Solo puedes capturar en el periodo activo, con el reloj iniciado o en pausa."
        case .unknownType: "El tipo de evento no pertenece al catálogo de este partido."
        case .unknownEvent: "El evento ya no está disponible."
        case .duplicateIntent: "El identificador de captura ya pertenece a otro evento."
        case .invalidTime: "El instante no corresponde al periodo de la captura."
        case .invalidTeam: "Selecciona un equipo válido para este evento."
        case .invalidPlayer: "El jugador o dorsal no corresponde al equipo del evento."
        case .invalidZone: "Selecciona una zona válida del campo."
        case .invalidAttributes: "Los atributos no corresponden a este tipo de evento."
        case .missingObservation: "Escribe el texto de la observación."
        case .invalidSubstitution: "La sustitución requiere un jugador en campo y un suplente elegible. Revisa la alineación y sus cambios posteriores."
        case .invalidPenaltyLink: "El vínculo requiere el mismo equipo y periodo, un resultado compatible y un único acompañante vigente."
        case .staleEdit: "El evento o sus vínculos han cambiado. Vuelve a abrir la edición."
        case .staleUndo: "Solo puedes deshacer el último evento vigente."
        }
    }
}

enum PitchGeometry {
    static func touch(x: Double, y: Double) -> LocalEvent.Zone? {
        guard let code = zoneCode(x: x, y: y) else { return nil }
        return .init(code: code, x: x, y: y, coordinateSource: .touch)
    }

    static func center(of code: String) -> LocalEvent.Zone? {
        guard let index = Int(code), (1...12).contains(index), String(index) == code else { return nil }
        return .init(code: code, x: (Double((index - 1) / 3) + 0.5) / 4,
                     y: (Double((index - 1) % 3) + 0.5) / 3, coordinateSource: .cellCenter)
    }

    static func isValid(_ zone: LocalEvent.Zone, permitsLegacy: Bool) -> Bool {
        guard let center = center(of: zone.code) else { return false }
        switch (zone.x, zone.y, zone.coordinateSource) {
        case (nil, nil, nil): return permitsLegacy
        case let (x?, y?, .touch): return zoneCode(x: x, y: y) == zone.code
        case (.some, .some, .cellCenter): return zone == center
        default: return false
        }
    }

    private static func zoneCode(x: Double, y: Double) -> String? {
        guard x.isFinite, y.isFinite, (0...1).contains(x), (0...1).contains(y) else { return nil }
        return String(1 + 3 * min(3, Int(x * 4)) + min(2, Int(y * 3)))
    }
}

struct LocalTimeline: Equatable {
    struct Totals: Equatable {
        var goals = 0
        var shotsOnTarget = 0
    }

    let events: [LocalEventValue]
    let home: Totals
    let away: Totals
    let onField: Set<UUID>
    let eligibleBench: Set<UUID>
    let expelled: Set<UUID>
    var latest: LocalEventValue? { events.last { $0.voidedAt == nil } }

    static func project(match: LocalMatchState, events: [LocalEventValue]) throws -> Self {
        var onField = Set(match.ownTeam.players.filter { $0.initialRole == .starter }.map(\.id))
        var bench = Set(match.ownTeam.players.filter { $0.initialRole == .bench }.map(\.id))
        var expelled = Set<UUID>()
        var byID: [UUID: LocalEventValue] = [:]
        var previousSequence = 0
        for event in events {
            guard event.matchId == match.id, event.sequence > previousSequence, byID[event.id] == nil else {
                throw TaggingError.duplicateIntent
            }
            previousSequence = event.sequence
            byID[event.id] = event
        }
        var contributions: [UUID: (teamID: UUID, total: Totals)] = [:]
        var livePenaltyLinks = Set<UUID>()
        for event in events where event.voidedAt == nil {
            try validate(event, match: match)
            if event.typeCode == "SUBSTITUTION" {
                guard let out = event.details.attributes.outPlayerId, let incoming = event.details.attributes.inPlayerId,
                      onField.remove(out) != nil, bench.remove(incoming) != nil else { throw TaggingError.invalidSubstitution }
                onField.insert(incoming)
                bench.insert(out)
            } else if event.typeCode == "RED_CARD", event.teamId == match.ownTeam.id, let player = event.details.playerId {
                onField.remove(player)
                bench.remove(player)
                expelled.insert(player)
            }

            var actionID = event.id
            if let penaltyID = event.details.linkedPenaltyEventId {
                guard let penalty = byID[penaltyID], canLink(event, to: penalty) else { throw TaggingError.invalidPenaltyLink }
                if penalty.voidedAt == nil {
                    guard livePenaltyLinks.insert(penaltyID).inserted else { throw TaggingError.invalidPenaltyLink }
                    actionID = penaltyID
                }
            }
            if let team = event.teamId {
                let contribution = totals(for: event)
                let previous = contributions[actionID]?.total ?? Totals()
                contributions[actionID] = (team, Totals(goals: max(previous.goals, contribution.goals),
                                                        shotsOnTarget: max(previous.shotsOnTarget, contribution.shotsOnTarget)))
            }
        }
        var home = Totals()
        var away = Totals()
        for action in contributions.values {
            if action.teamID == match.home.id {
                home.goals += action.total.goals
                home.shotsOnTarget += action.total.shotsOnTarget
            } else {
                away.goals += action.total.goals
                away.shotsOnTarget += action.total.shotsOnTarget
            }
        }
        return Self(events: events, home: home, away: away, onField: onField, eligibleBench: bench, expelled: expelled)
    }

    static func canLink(_ event: LocalEventValue, to penalty: LocalEventValue) -> Bool {
        guard penalty.typeCode == "PENALTY", event.id != penalty.id, event.matchId == penalty.matchId,
              event.teamId == penalty.teamId, event.periodId == penalty.periodId,
              event.details.attributes.goalKind != .ownGoal else { return false }
        switch penalty.details.attributes.penaltyOutcome {
        case nil: return ["GOAL", "SHOT_ON", "SHOT_OFF"].contains(event.typeCode)
        case .scored: return ["GOAL", "SHOT_ON"].contains(event.typeCode)
        case .saved: return event.typeCode == "SHOT_ON"
        case .missed: return ["SHOT_ON", "SHOT_OFF"].contains(event.typeCode)
        }
    }

    func penaltySuggestions(for event: LocalEventValue, excludingCompanion companionID: UUID? = nil) -> [LocalEventValue] {
        guard event.voidedAt == nil, event.details.linkedPenaltyEventId == nil else { return [] }
        let active = events.filter { $0.voidedAt == nil && $0.id != event.id }
        if event.typeCode == "PENALTY" {
            guard !active.contains(where: { $0.details.linkedPenaltyEventId == event.id && $0.id != companionID }) else { return [] }
            return active.filter { candidate in
                (candidate.details.linkedPenaltyEventId == nil || candidate.id == companionID) &&
                    Self.overlaps(candidate, with: event)
            }
        }
        let occupied = Set(active.compactMap(\.details.linkedPenaltyEventId))
        return active.filter { !occupied.contains($0.id) && Self.overlaps(event, with: $0) }
    }

    private static func overlaps(_ event: LocalEventValue, with penalty: LocalEventValue) -> Bool {
        guard canLink(event, to: penalty) else { return false }
        switch penalty.details.attributes.penaltyOutcome {
        case .scored, .saved: return event.typeCode == "GOAL" || event.typeCode == "SHOT_ON"
        case .none, .missed: return false
        }
    }

    private static func totals(for event: LocalEventValue) -> Totals {
        switch event.typeCode {
        case "GOAL": return Totals(goals: 1, shotsOnTarget: event.details.attributes.goalKind == .ownGoal ? 0 : 1)
        case "SHOT_ON": return Totals(shotsOnTarget: 1)
        case "PENALTY" where event.details.attributes.penaltyOutcome == .scored: return Totals(goals: 1, shotsOnTarget: 1)
        case "PENALTY" where event.details.attributes.penaltyOutcome == .saved: return Totals(shotsOnTarget: 1)
        default: return Totals()
        }
    }

    private static func validate(_ event: LocalEventValue, match: LocalMatchState) throws {
        guard match.catalogVersion == LocalCatalog.version, match.zoneLayout == LocalCatalog.zoneLayout,
              let type = LocalCatalog.events.first(where: { $0.id == event.typeCode }) else { throw TaggingError.unknownType }
        guard let period = match.periods.first(where: { $0.id == event.periodId }),
              event.matchElapsedMs >= period.startMatchElapsedMs,
              event.matchElapsedMs <= (period.endMatchElapsedMs ?? Int.max),
              event.periodElapsedMs == event.matchElapsedMs - period.startMatchElapsedMs else { throw TaggingError.invalidTime }
        if let zone = event.details.zone {
            guard type.zone != .unavailable, PitchGeometry.isValid(zone, permitsLegacy: event.capturedAt == nil) else {
                throw TaggingError.invalidZone
            }
        } else if type.zone == .required { throw TaggingError.invalidZone }

        let team = [match.home, match.away].first { $0.id == event.teamId }
        guard team != nil || (event.typeCode == "OBSERVATION" && event.teamId == nil) else { throw TaggingError.invalidTeam }
        let attributes = event.details.attributes
        if let player = event.details.playerId {
            guard team?.players.contains(where: { $0.id == player }) == true,
                  attributes.goalKind != .ownGoal, event.typeCode != "SUBSTITUTION" else { throw TaggingError.invalidPlayer }
        }
        if let dorsal = attributes.observedShirtNumber {
            guard !dorsal.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                  let team, team.id != match.ownTeam.id, team.players.isEmpty, attributes.goalKind != .ownGoal else {
                throw TaggingError.invalidPlayer
            }
        }
        if let author = attributes.ownGoalAuthorPlayerId {
            let opponent = [match.home, match.away].first { $0.id != event.teamId }
            guard attributes.goalKind == .ownGoal, opponent?.players.contains(where: { $0.id == author }) == true else {
                throw TaggingError.invalidPlayer
            }
        }
        let code = event.typeCode
        guard (attributes.goalKind == nil || code == "GOAL"),
              (attributes.foulKind == nil || code == "FOUL"),
              (attributes.penaltyOutcome == nil || code == "PENALTY"),
              (attributes.redCardKind == nil || code == "RED_CARD"),
              (attributes.shotResult == nil || code == "SHOT_ON"),
              (attributes.recoveryKind == nil || code == "RECOVERY"),
              (attributes.turnoverReason == nil || code == "TURNOVER"),
              (attributes.text == nil || code == "OBSERVATION"),
              (code == "SUBSTITUTION" || (attributes.outPlayerId == nil && attributes.inPlayerId == nil)) else {
            throw TaggingError.invalidAttributes
        }
        if code == "SUBSTITUTION", event.teamId != match.ownTeam.id { throw TaggingError.invalidTeam }
        if code == "OBSERVATION", attributes.text?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty != false {
            throw TaggingError.missingObservation
        }
    }
}
