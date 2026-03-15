import XCTest
@testable import SoccerTagiPad

@MainActor
final class PendingEventStoreTests: XCTestCase {
    func testEventRemainsPendingIfNetworkFails() async throws {
        let persistence = PersistenceController(inMemory: true)
        let apiClient = FailingAPIClient()
        let store = PendingEventStore(persistence: persistence, apiClient: apiClient)

        let event = try store.enqueueEvent(
            RegisterEventRequestDTO(
                matchId: "match-1",
                period: "1T",
                tMatchMs: 1000,
                selections: ["evento": ["Gol"]],
                notes: nil
            )
        )

        await store.sendNewlyQueuedEvent(event)

        let persisted = persistence.fetchPendingEvents(matchId: "match-1")
        XCTAssertEqual(persisted.count, 1)
        XCTAssertEqual(persisted.first?.syncStatus, .failed)
    }

    func testRetryLaterMarksEventSynced() async throws {
        let persistence = PersistenceController(inMemory: true)
        let apiClient = ToggleAPIClient()
        let store = PendingEventStore(persistence: persistence, apiClient: apiClient)

        let event = try store.enqueueEvent(
            RegisterEventRequestDTO(
                matchId: "match-2",
                period: "1T",
                tMatchMs: 2000,
                selections: ["evento": ["Falta"]],
                notes: nil
            )
        )

        await store.sendNewlyQueuedEvent(event)
        XCTAssertEqual(persistence.fetchPendingEvents(matchId: "match-2").first?.syncStatus, .failed)

        apiClient.shouldFail = false
        await store.retryPendingEvents(matchId: "match-2")

        XCTAssertEqual(persistence.fetchPendingEvents(matchId: "match-2").first?.syncStatus, .synced)
    }

    func testPendingEventsPersistAfterReload() async throws {
        let persistence = PersistenceController(inMemory: true)
        let store = PendingEventStore(persistence: persistence, apiClient: FailingAPIClient())

        _ = try store.enqueueEvent(
            RegisterEventRequestDTO(
                matchId: "match-3",
                period: "2T",
                tMatchMs: 3000,
                selections: ["evento": ["Tarjeta amarilla"]],
                notes: nil
            )
        )

        let reloadedStore = PendingEventStore(persistence: persistence, apiClient: FailingAPIClient())
        reloadedStore.load(matchId: "match-3")

        XCTAssertEqual(reloadedStore.pendingEvents.count, 1)
        XCTAssertEqual(reloadedStore.pendingEvents.first?.syncStatus, .pending)
    }
}

private struct FailingAPIClient: APIClient {
    func login(username: String, password: String) async throws -> LoginResponseDTO { throw APIError.network("offline") }
    func register(username: String, password: String, teamName: String?) async throws -> RegisterResponseDTO { throw APIError.network("offline") }
    func fetchEventTypes() async throws -> [CatalogItemDTO] { throw APIError.network("offline") }
    func fetchZones() async throws -> [CatalogItemDTO] { throw APIError.network("offline") }
    func saveUserTeam(_ request: SaveUserTeamRequestDTO) async throws -> BasicOKResponseDTO { throw APIError.network("offline") }
    func createMatch(_ request: CreateMatchRequestDTO) async throws -> CreateMatchResponseDTO { throw APIError.network("offline") }
    func registerEvent(_ request: RegisterEventRequestDTO) async throws -> BasicOKResponseDTO { throw APIError.network("offline") }
    func undoLastEvent(matchId: String) async throws -> BasicOKResponseDTO { throw APIError.network("offline") }
    func exportMatch(matchId: String) async throws -> MatchExportResponseDTO { throw APIError.network("offline") }
    func listMatches() async throws -> [MatchSummaryDTO] { throw APIError.network("offline") }
    func perform<T>(_ request: HTTPRequestData, as type: T.Type) async throws -> T where T : Decodable { throw APIError.network("offline") }
}

@MainActor
private final class ToggleAPIClient: APIClient {
    var shouldFail = true

    func login(username: String, password: String) async throws -> LoginResponseDTO { throw APIError.network("unused") }
    func register(username: String, password: String, teamName: String?) async throws -> RegisterResponseDTO { throw APIError.network("unused") }
    func fetchEventTypes() async throws -> [CatalogItemDTO] { [] }
    func fetchZones() async throws -> [CatalogItemDTO] { [] }
    func saveUserTeam(_ request: SaveUserTeamRequestDTO) async throws -> BasicOKResponseDTO { BasicOKResponseDTO(ok: true) }
    func createMatch(_ request: CreateMatchRequestDTO) async throws -> CreateMatchResponseDTO { throw APIError.network("unused") }
    func registerEvent(_ request: RegisterEventRequestDTO) async throws -> BasicOKResponseDTO {
        if shouldFail {
            throw APIError.network("offline")
        }
        return BasicOKResponseDTO(ok: true)
    }
    func undoLastEvent(matchId: String) async throws -> BasicOKResponseDTO { throw APIError.network("unused") }
    func exportMatch(matchId: String) async throws -> MatchExportResponseDTO { throw APIError.network("unused") }
    func listMatches() async throws -> [MatchSummaryDTO] { [] }
    func perform<T>(_ request: HTTPRequestData, as type: T.Type) async throws -> T where T : Decodable { throw APIError.network("unused") }
}
