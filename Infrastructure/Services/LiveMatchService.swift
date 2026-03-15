import Foundation

struct LiveMatchService: MatchService {
    private let apiClient: APIClient

    init(apiClient: APIClient) {
        self.apiClient = apiClient
    }

    func createMatch(_ input: CreateMatchInput) async throws -> CreatedMatch {
        try await apiClient.createMatch(input.toDTO()).toDomain()
    }

    func registerEvent(_ input: MatchEventInput) async throws {
        _ = try await apiClient.registerEvent(input.toDTO())
    }

    func undoLastEvent(matchId: String) async throws {
        _ = try await apiClient.undoLastEvent(matchId: matchId)
    }

    func exportMatch(matchId: String) async throws -> MatchExportBundle {
        try await apiClient.exportMatch(matchId: matchId).toDomain()
    }

    func listMatches() async throws -> [MatchSummary] {
        try await apiClient.listMatches().map { $0.toDomain() }
    }
}
