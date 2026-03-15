import Foundation

struct LiveCatalogService: CatalogService {
    private let apiClient: APIClient

    init(apiClient: APIClient) {
        self.apiClient = apiClient
    }

    func fetchEventTypes() async throws -> [CatalogItem] {
        try await apiClient.fetchEventTypes().map { CatalogItem(id: $0.id, code: $0.code, name: $0.name) }
    }

    func fetchZones() async throws -> [CatalogItem] {
        try await apiClient.fetchZones().map { CatalogItem(id: $0.id, code: $0.code, name: $0.name) }
    }

    func saveUserTeam(userId: Int, configuration: TeamConfiguration) async throws {
        let players = configuration.players.map {
            TeamPlayerDTO(
                name: $0.name,
                number: $0.number,
                position: nil,
                isStarter: $0.isStarter
            )
        }
        _ = try await apiClient.saveUserTeam(
            SaveUserTeamRequestDTO(
                userId: userId,
                teamName: configuration.teamName,
                players: players
            )
        )
    }
}
