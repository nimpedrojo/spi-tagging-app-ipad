import XCTest
@testable import SoccerTagiPad

@MainActor
final class PendingEventStoreTests: XCTestCase {
    private enum SaveFailure: Error { case injected }

    func testEventRemainsStoredIfNetworkFails() async throws {
        let persistence = try PersistenceController(inMemory: true)
        let http = RecordingHTTPClient(failsFirstPost: true)
        let store = makeStore(persistence, http: http)
        let id = UUID()

        let result = try await store.recordEvent(request(), localID: id, createdAt: .now)

        XCTAssertEqual(result, .unconfirmed)
        XCTAssertEqual(try persistence.fetchPendingEvents().map(\.localID), [id])
        XCTAssertEqual(try persistence.fetchPendingEvent(localID: id)?.syncStatus, .failed)
    }

    func testRetryAfterAmbiguousNetworkFailureDoesNotSendAgain() async throws {
        let persistence = try PersistenceController(inMemory: true)
        let http = RecordingHTTPClient(failsFirstPost: true)
        let store = makeStore(persistence, http: http)
        let id = UUID()
        let request = request()
        let captureDate = Date(timeIntervalSince1970: 100)

        _ = try await store.recordEvent(request, localID: id, createdAt: captureDate)
        let retry = try await store.recordEvent(request, localID: id, createdAt: .now)

        XCTAssertEqual(retry, .unconfirmed)
        XCTAssertEqual(try persistence.fetchPendingEvents().map(\.createdAt), [captureDate])
        XCTAssertEqual(try persistence.fetchPendingEvent(localID: id)?.syncStatus, .failed)
        let posts = await http.eventPOSTCount
        XCTAssertEqual(posts, 1)
    }

    func testPendingEventsPersistAfterReloadWithoutReplay() async throws {
        let persistence = try PersistenceController(inMemory: true)
        let http = RecordingHTTPClient()
        let request = request()
        let payload = String(decoding: try JSONEncoder().encode(request), as: UTF8.self)
        for status in [PendingEventSyncStatus.pending, .syncing, .synced, .failed] {
            try persistence.insertPendingEvent(matchId: request.matchId, payloadJSON: payload, syncStatus: status)
        }
        let active = ActiveMatchStore(persistence: persistence)
        try active.saveNewMatch(matchId: request.matchId, homeTeam: "Local", awayTeam: "Visita", playsAs: "home")
        let viewModel = makeViewModel(persistence, http: http, active: active)

        await viewModel.load()
        viewModel.leaveMatch()
        await viewModel.load()
        viewModel.leaveMatch()

        XCTAssertEqual(Set(try persistence.fetchPendingEvents().map(\.syncStatusRawValue)), Set(["pending", "syncing", "synced", "failed"]))
        XCTAssertEqual(viewModel.pendingCount, 3)
        let posts = await http.eventPOSTCount
        XCTAssertEqual(posts, 0)
    }

    func testFailedSaveDoesNotSendOrConfirmAndRetryPreservesDraft() async throws {
        var failSave = false
        var attemptedIDs: [UUID] = []
        var attemptedTimes: [Date] = []
        let persistence = try PersistenceController(inMemory: true, saveChanges: { context in
            if let inserted = context.insertedModelsArray.first as? StoredPendingEvent {
                attemptedIDs.append(inserted.localID)
                attemptedTimes.append(inserted.createdAt)
            }
            if failSave { throw SaveFailure.injected }
            try context.save()
        })
        let active = ActiveMatchStore(persistence: persistence)
        try active.saveNewMatch(matchId: "match-1", homeTeam: "Local", awayTeam: "Visita", playsAs: "home")
        let http = RecordingHTTPClient()
        let viewModel = makeViewModel(persistence, http: http, active: active)
        viewModel.selectedEventName = "Gol"
        viewModel.selectedTeamLabel = "Equipo rival"
        viewModel.selectedZoneCode = "11"
        failSave = true

        let failed = await viewModel.registerEvent()
        XCTAssertFalse(failed)
        XCTAssertTrue(viewModel.hasUncommittedEvent)
        XCTAssertNil(viewModel.syncMessage)
        XCTAssertNotNil(viewModel.errorMessage)
        XCTAssertEqual(viewModel.selectedTeamLabel, "Equipo rival")
        XCTAssertTrue(try persistence.fetchPendingEvents().isEmpty)
        let postsBeforeRetry = await http.eventPOSTCount
        XCTAssertEqual(postsBeforeRetry, 0)

        failSave = false
        let saved = await viewModel.registerEvent()
        XCTAssertTrue(saved)
        XCTAssertFalse(viewModel.hasUncommittedEvent)
        XCTAssertEqual(viewModel.syncMessage, "Guardado y enviado")
        XCTAssertEqual(attemptedIDs.count, 2)
        XCTAssertEqual(Set(attemptedIDs).count, 1)
        XCTAssertEqual(Set(attemptedTimes).count, 1)
        XCTAssertEqual(try persistence.fetchPendingEvents().map(\.localID), Array(attemptedIDs.prefix(1)))
        let postsAfterRetry = await http.eventPOSTCount
        XCTAssertEqual(postsAfterRetry, 1)
    }

    func testFailedDeliveryStatusSaveDoesNotLoseOrResendCommittedCapture() async throws {
        var saveCount = 0
        let persistence = try PersistenceController(inMemory: true, saveChanges: { context in
            saveCount += 1
            if saveCount == 2 { throw SaveFailure.injected }
            try context.save()
        })
        let http = RecordingHTTPClient()
        let store = makeStore(persistence, http: http)
        let id = UUID()

        let result = try await store.recordEvent(request(), localID: id, createdAt: .now)
        XCTAssertEqual(result, .statusNotSaved)
        XCTAssertEqual(try persistence.fetchPendingEvents().map(\.localID), [id])
        XCTAssertEqual(try persistence.fetchPendingEvent(localID: id)?.syncStatus, .syncing)

        let retry = try await store.recordEvent(request(), localID: id, createdAt: .now)
        XCTAssertEqual(retry, .unconfirmed)
        let posts = await http.eventPOSTCount
        XCTAssertEqual(posts, 1)
    }

    func testTwoIndependentCapturesCanHaveIdenticalPayloads() async throws {
        let persistence = try PersistenceController(inMemory: true)
        let http = RecordingHTTPClient()
        let store = makeStore(persistence, http: http)
        let first = UUID()
        let second = UUID()
        let captureDate = Date(timeIntervalSince1970: 100)

        _ = try await store.recordEvent(request(), localID: first, createdAt: captureDate)
        _ = try await store.recordEvent(request(), localID: second, createdAt: captureDate)
        _ = try await store.recordEvent(request(), localID: first, createdAt: captureDate)

        XCTAssertEqual(Set(try persistence.fetchPendingEvents().map(\.localID)), Set([first, second]))
        let posts = await http.eventPOSTCount
        XCTAssertEqual(posts, 2)
    }

    private func request() -> RegisterEventRequestDTO {
        RegisterEventRequestDTO(matchId: "match-1", period: "1T", tMatchMs: 1000, selections: ["evento": ["Gol"]], notes: nil)
    }

    private func makeStore(_ persistence: PersistenceController, http: RecordingHTTPClient) -> PendingEventStore {
        PendingEventStore(persistence: persistence, apiClient: makeAPI(http: http))
    }

    private func makeAPI(http: RecordingHTTPClient) -> LiveAPIClient {
        LiveAPIClient(configuration: AppConfiguration(baseURL: URL(string: "https://soccertag.invalid")!), httpClient: http)
    }

    private func makeViewModel(_ persistence: PersistenceController, http: RecordingHTTPClient, active: ActiveMatchStore) -> LiveMatchViewModel {
        let api = makeAPI(http: http)
        return LiveMatchViewModel(
            matchID: "match-1",
            matchService: LiveMatchService(apiClient: api),
            catalogService: LiveCatalogService(apiClient: api),
            activeMatchStore: active,
            pendingEventStore: PendingEventStore(persistence: persistence, apiClient: api),
            teamConfigurationStore: TeamConfigurationStore()
        )
    }
}

private actor RecordingHTTPClient: HTTPClient {
    let failsFirstPost: Bool
    private(set) var eventPOSTCount = 0

    init(failsFirstPost: Bool = false) {
        self.failsFirstPost = failsFirstPost
    }

    func send(request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        let body: String
        switch (request.httpMethod, request.url?.path) {
        case ("POST", "/api/events"):
            eventPOSTCount += 1
            if failsFirstPost && eventPOSTCount == 1 { throw URLError(.timedOut) }
            body = #"{"ok":true}"#
        case ("GET", "/api/matches/match-1/export"):
            body = #"{"meta":{"matchId":"match-1","createdAt":"2026-01-01T10:00:00Z","teams":{"home":"Local","away":"Visita"},"playsAs":"home","score":{"home":0,"away":0},"configVersion":1},"lineup":{"ownTeam":{"starting":[],"bench":[]}},"events":[]}"#
        case ("GET", "/catalog/event-types"), ("GET", "/catalog/zones"):
            body = "[]"
        default:
            throw URLError(.unsupportedURL)
        }
        return (Data(body.utf8), HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!)
    }
}
