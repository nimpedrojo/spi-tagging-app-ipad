import Foundation

protocol APIClient {
    func login(username: String, password: String) async throws -> LoginResponseDTO
    func register(username: String, password: String, teamName: String?) async throws -> RegisterResponseDTO
    func fetchEventTypes() async throws -> [CatalogItemDTO]
    func fetchZones() async throws -> [CatalogItemDTO]
    func saveUserTeam(_ request: SaveUserTeamRequestDTO) async throws -> BasicOKResponseDTO
    func createMatch(_ request: CreateMatchRequestDTO) async throws -> CreateMatchResponseDTO
    func registerEvent(_ request: RegisterEventRequestDTO) async throws -> BasicOKResponseDTO
    func undoLastEvent(matchId: String) async throws -> BasicOKResponseDTO
    func exportMatch(matchId: String) async throws -> MatchExportResponseDTO
    func listMatches() async throws -> [MatchSummaryDTO]
    func perform<T: Decodable>(_ request: HTTPRequestData, as type: T.Type) async throws -> T
}
