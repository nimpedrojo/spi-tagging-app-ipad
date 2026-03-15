import Foundation

extension LoginResponseDTO {
    func toDomain() -> AuthSession {
        AuthSession(
            userId: userId,
            username: username,
            teamName: teamName
        )
    }
}

extension CreateMatchInput {
    func toDTO() -> CreateMatchRequestDTO {
        CreateMatchRequestDTO(
            home: home,
            away: away,
            playsAs: playsAs,
            seasonId: seasonId,
            date: date,
            venue: venue,
            round: round,
            teamId: teamId,
            opponentName: opponentName,
            lineup: lineup.isEmpty ? nil : lineup.map {
                LineupPlayerRequestDTO(playerId: $0.playerId, isStarter: $0.isStarter)
            }
        )
    }
}

extension MatchEventInput {
    func toDTO() -> RegisterEventRequestDTO {
        RegisterEventRequestDTO(
            matchId: matchId,
            period: period,
            tMatchMs: tMatchMs,
            selections: selections,
            notes: notes
        )
    }
}

extension CreateMatchResponseDTO {
    func toDomain() -> CreatedMatch {
        CreatedMatch(matchId: matchId)
    }
}

extension MatchSummaryDTO {
    func toDomain() -> MatchSummary {
        MatchSummary(
            matchId: matchId,
            createdAt: createdAt,
            homeTeam: homeTeam,
            awayTeam: awayTeam
        )
    }
}

extension MatchExportResponseDTO {
    func toDomain() -> MatchExportBundle {
        MatchExportBundle(
            meta: MatchMeta(
                matchId: meta.matchId,
                createdAt: meta.createdAt,
                teams: MatchTeams(home: meta.teams.home, away: meta.teams.away),
                playsAs: meta.playsAs,
                score: MatchScore(home: meta.score.home, away: meta.score.away),
                configVersion: meta.configVersion
            ),
            lineup: MatchLineup(
                ownTeam: OwnTeamLineup(
                    starting: lineup.ownTeam.starting,
                    bench: lineup.ownTeam.bench
                )
            ),
            events: events.map {
                MatchExportedEvent(
                    matchId: $0.matchId,
                    period: $0.period,
                    tMatchMs: $0.tMatchMs,
                    tWall: $0.tWall,
                    selections: $0.selections,
                    notes: $0.notes
                )
            }
        )
    }
}
