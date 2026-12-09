import Foundation
import SwiftData

struct LocalCatalog {
    enum ZoneUse: Equatable { case required, optional, unavailable }

    struct EventType: Identifiable {
        let id: String
        let name: String
        let zone: ZoneUse

        var icon: String {
            switch id {
            case "GOAL": "soccerball"
            case "SHOT_ON": "scope"
            case "SHOT_OFF": "arrow.up.right"
            case "RECOVERY": "arrow.down.to.line"
            case "TURNOVER": "arrow.up.to.line"
            case "SAVE": "hand.raised"
            case "CORNER": "flag"
            case "FOUL": "exclamationmark.circle"
            case "PENALTY": "circle.inset.filled"
            case "YELLOW_CARD", "RED_CARD": "rectangle.portrait"
            case "SUBSTITUTION": "arrow.left.arrow.right"
            default: "text.bubble"
            }
        }
    }

    static let version = 1
    static let zoneLayout = "soccertag-12-v1"
    static let zones = [[1, 4, 7, 10], [2, 5, 8, 11], [3, 6, 9, 12]]
    static let events: [EventType] = [
        .init(id: "GOAL", name: "Gol", zone: .required),
        .init(id: "SHOT_ON", name: "Tiro a puerta", zone: .required),
        .init(id: "SHOT_OFF", name: "Tiro fuera", zone: .required),
        .init(id: "RECOVERY", name: "Recuperación", zone: .optional),
        .init(id: "TURNOVER", name: "Pérdida", zone: .optional),
        .init(id: "SAVE", name: "Parada", zone: .optional),
        .init(id: "CORNER", name: "Córner", zone: .required),
        .init(id: "FOUL", name: "Falta", zone: .required),
        .init(id: "PENALTY", name: "Penalti", zone: .unavailable),
        .init(id: "YELLOW_CARD", name: "Tarjeta amarilla", zone: .unavailable),
        .init(id: "RED_CARD", name: "Tarjeta roja", zone: .unavailable),
        .init(id: "SUBSTITUTION", name: "Sustitución", zone: .unavailable),
        .init(id: "OBSERVATION", name: "Observación", zone: .optional)
    ]
}

struct LocalMatchState: Codable, Equatable, Identifiable {
    enum Side: String, CaseIterable, Codable { case home, away }
    enum Phase: String, Codable { case preparation, running, paused, interval, closed }
    enum Direction: String, CaseIterable, Codable {
        case left, right
        var opposite: Self { self == .left ? .right : .left }
        var label: String { self == .left ? "Izquierda" : "Derecha" }
    }

    struct Team: Codable, Equatable {
        let id: UUID
        let name: String
        let players: [FrozenPlayer]
        var profileId: UUID?
    }

    struct FrozenPlayer: Codable, Equatable, Identifiable {
        enum Role: String, Codable { case starter, bench }
        let id: UUID
        let name: String
        let shirtNumber: String
        let initialRole: Role

        init(_ player: ConfiguredPlayer) {
            id = player.id
            name = player.name
            shirtNumber = player.number
            initialRole = player.isStarter ? .starter : .bench
        }
    }

    struct Period: Codable, Equatable {
        let id: String
        let index: Int
        let startedAt: Date
        let startMatchElapsedMs: Int
        var endedAt: Date?
        var endMatchElapsedMs: Int?
        var ownAttackDirection: Direction
        var revision = 1
        var updatedAt: Date?
    }

    let id: UUID
    let createdAt: Date
    let ownSide: Side
    let home: Team
    let away: Team
    let initialOwnAttackDirection: Direction
    let catalogVersion: Int
    let zoneLayout: String
    let favoriteEventCodes: [String]
    var phase: Phase = .preparation
    var revision = 1
    var periods: [Period] = []
    var closedAt: Date?
    var lastStartedAt: Date?
    var checkpointAt: Date?
    var elapsedMs = 0

    var ownTeam: Team { ownSide == .home ? home : away }
    var displayedDirection: Direction {
        if let activePeriod { return activePeriod.ownAttackDirection }
        if phase == .interval, let previous = periods.last { return previous.ownAttackDirection.opposite }
        return initialOwnAttackDirection
    }
    var activePeriod: Period? {
        guard phase == .running || phase == .paused else { return nil }
        return periods.last
    }
}

struct LocalTeamSettings: Codable, Equatable {
    var team = TeamConfiguration.empty
    var favoriteEventCodes: [String] = []
    var ownTeamProfileId: UUID?
}

@Model
final class LocalMatch {
    @Attribute(.unique) var id: UUID
    var closedAt: Date?
    var snapshot: Data

    init(id: UUID, snapshot: Data) {
        self.id = id
        self.snapshot = snapshot
    }
}

@Model
final class LocalEvent {
    struct Zone: Codable, Equatable {
        enum Source: String, Codable { case touch, cellCenter }
        let code: String
        let x: Double?
        let y: Double?
        let coordinateSource: Source?
    }

    struct Attributes: Codable, Equatable {
        enum GoalKind: String, Codable { case normal, penalty, ownGoal }
        enum FoulKind: String, Codable { case direct, indirect }
        enum PenaltyOutcome: String, Codable { case scored, missed, saved }
        enum RedCardKind: String, Codable { case direct, secondYellow }
        var goalKind: GoalKind?
        var foulKind: FoulKind?
        var penaltyOutcome: PenaltyOutcome?
        var redCardKind: RedCardKind?
        var ownGoalAuthorPlayerId: UUID?
        var observedShirtNumber: String?
        var outPlayerId: UUID?
        var inPlayerId: UUID?
        var shotResult: String?
        var recoveryKind: String?
        var turnoverReason: String?
        var text: String?
    }

    @Attribute(.unique) var id: UUID
    var matchId: UUID
    var sequence: Int
    var revision: Int
    var typeCode: String
    var teamId: UUID?
    var periodId: String
    var matchElapsedMs: Int
    var periodElapsedMs: Int
    var capturedAt: Date?
    var playerId: UUID?
    var notes: String?
    var voidedAt: Date?
    var updatedAt: Date?
    var linkedPenaltyEventId: UUID?
    var zoneData: Data?
    var attributesData: Data

    init(id: UUID, matchId: UUID, sequence: Int, typeCode: String, teamId: UUID?, periodId: String,
         matchElapsedMs: Int, periodElapsedMs: Int, capturedAt: Date?, zone: Zone? = nil,
         playerId: UUID? = nil, notes: String? = nil, attributes: Attributes = .init()) throws {
        self.id = id
        self.matchId = matchId
        self.sequence = sequence
        self.typeCode = typeCode
        self.teamId = teamId
        self.periodId = periodId
        self.matchElapsedMs = matchElapsedMs
        self.periodElapsedMs = periodElapsedMs
        self.capturedAt = capturedAt
        self.playerId = playerId
        self.notes = notes
        revision = 1
        let encoder = JSONEncoder()
        zoneData = try zone.map { try encoder.encode($0) }
        attributesData = try encoder.encode(attributes)
    }
}

struct LegacyRecoveryItem: Codable, Identifiable, Equatable {
    let id: String
    let matchID: String?
    let title: String
    let reason: String
    let payload: Data
}

@Model
final class LegacyRecoveryRecord {
    @Attribute(.unique) var id: String
    var snapshot: Data

    init(id: String, snapshot: Data) {
        self.id = id
        self.snapshot = snapshot
    }
}

@Model
final class LocalProfile {
    @Attribute(.unique) var id = "local-profile"
    var migrationVersion = 0
    var settings: Data

    init(settings: Data) {
        self.settings = settings
    }
}
