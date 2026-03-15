import Foundation

struct CreateMatchInput: Equatable {
    let home: String
    let away: String
    let playsAs: String?
    let seasonId: Int?
    let date: String?
    let venue: String?
    let round: String?
    let teamId: Int?
    let opponentName: String?
    let lineup: [LineupPlayer]
}

struct LineupPlayer: Equatable {
    let playerId: Int
    let isStarter: Bool
}

struct CreatedMatch: Equatable {
    let matchId: String
}

struct MatchEventInput: Equatable {
    let matchId: String
    let period: String
    let tMatchMs: Int
    let selections: [String: [String]]
    let notes: String?
}

struct MatchSummary: Equatable {
    let matchId: String
    let createdAt: String
    let homeTeam: String
    let awayTeam: String
}

struct MatchExportBundle: Equatable {
    let meta: MatchMeta
    let lineup: MatchLineup
    let events: [MatchExportedEvent]
}

struct MatchMeta: Equatable {
    let matchId: String
    let createdAt: String
    let teams: MatchTeams
    let playsAs: String
    let score: MatchScore
    let configVersion: Int
}

struct MatchTeams: Equatable {
    let home: String
    let away: String
}

struct MatchScore: Equatable {
    let home: Int
    let away: Int
}

struct MatchLineup: Equatable {
    let ownTeam: OwnTeamLineup
}

struct OwnTeamLineup: Equatable {
    let starting: [String]
    let bench: [String]
}

struct MatchExportedEvent: Equatable {
    let matchId: String
    let period: String
    let tMatchMs: Int
    let tWall: String
    let selections: [String: [String]]
    let notes: String?
}
