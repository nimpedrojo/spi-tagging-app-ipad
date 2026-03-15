import Foundation

struct CreateMatchRequestDTO: Encodable, Equatable {
    let home: String
    let away: String
    let playsAs: String?
    let seasonId: Int?
    let date: String?
    let venue: String?
    let round: String?
    let teamId: Int?
    let opponentName: String?
    let lineup: [LineupPlayerRequestDTO]?
}

struct LineupPlayerRequestDTO: Encodable, Equatable {
    let playerId: Int
    let isStarter: Bool
}

struct CreateMatchResponseDTO: Codable, Equatable {
    let matchId: String
}

struct RegisterEventRequestDTO: Encodable, Equatable {
    let matchId: String
    let period: String
    let tMatchMs: Int
    let selections: [String: [String]]
    let notes: String?
}

struct MatchSummaryDTO: Codable, Equatable {
    let matchId: String
    let createdAt: String
    let homeTeam: String
    let awayTeam: String
}

struct MatchExportResponseDTO: Codable, Equatable {
    let meta: MatchMetaDTO
    let lineup: MatchLineupDTO
    let events: [ExportedEventDTO]
}

struct MatchMetaDTO: Codable, Equatable {
    let matchId: String
    let createdAt: String
    let teams: MatchTeamsDTO
    let playsAs: String
    let score: MatchScoreDTO
    let configVersion: Int
}

struct MatchTeamsDTO: Codable, Equatable {
    let home: String
    let away: String
}

struct MatchScoreDTO: Codable, Equatable {
    let home: Int
    let away: Int
}

struct MatchLineupDTO: Codable, Equatable {
    let ownTeam: OwnTeamLineupDTO
}

struct OwnTeamLineupDTO: Codable, Equatable {
    let starting: [String]
    let bench: [String]
}

struct ExportedEventDTO: Codable, Equatable {
    let matchId: String
    let period: String
    let tMatchMs: Int
    let tWall: String
    let selections: [String: [String]]
    let notes: String?
}
