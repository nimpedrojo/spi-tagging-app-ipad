import Foundation

protocol MatchService {
    func createMatch(_ input: CreateMatchInput) async throws -> CreatedMatch
    func registerEvent(_ input: MatchEventInput) async throws
    func undoLastEvent(matchId: String) async throws
    func exportMatch(matchId: String) async throws -> MatchExportBundle
    func listMatches() async throws -> [MatchSummary]
}
