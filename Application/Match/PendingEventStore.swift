import Foundation
import Observation

@MainActor
@Observable
final class PendingEventStore {
    private let persistence: PersistenceController
    private let apiClient: APIClient
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    private(set) var pendingEvents: [StoredPendingEvent] = []

    init(persistence: PersistenceController, apiClient: APIClient) {
        self.persistence = persistence
        self.apiClient = apiClient
    }

    func load(matchId: String? = nil) {
        pendingEvents = persistence.fetchPendingEvents(matchId: matchId)
    }

    func pendingCount(matchId: String) -> Int {
        persistence.countUnsyncedPendingEvents(matchId: matchId)
    }

    @discardableResult
    func enqueueEvent(_ requestDTO: RegisterEventRequestDTO) throws -> StoredPendingEvent {
        let payloadJSON = String(data: try encoder.encode(requestDTO), encoding: .utf8) ?? "{}"
        let clientEventID = UUID().uuidString
        let event = persistence.insertPendingEvent(
            matchId: requestDTO.matchId,
            payloadJSON: payloadJSON,
            syncStatus: .pending,
            remoteReference: nil,
            clientEventId: clientEventID
        )
        load(matchId: requestDTO.matchId)
        return event
    }

    func sendNewlyQueuedEvent(_ event: StoredPendingEvent) async {
        await syncEvent(localID: event.localID)
    }

    func retryPendingEvents(matchId: String) async {
        let candidates = persistence.fetchPendingEvents(matchId: matchId)
            .filter { $0.syncStatus == .pending || $0.syncStatus == .failed }

        for event in candidates {
            await syncEvent(localID: event.localID)
        }

        load(matchId: matchId)
    }

    private func syncEvent(localID: UUID) async {
        guard let event = persistence.fetchPendingEvent(localID: localID) else { return }
        persistence.updatePendingEvent(localID: localID, syncStatus: .syncing)

        do {
            let dto = try decoder.decode(RegisterEventRequestDTO.self, from: Data(event.payloadJSON.utf8))
            _ = try await apiClient.registerEvent(dto)
            persistence.updatePendingEvent(localID: localID, syncStatus: .synced, remoteReference: nil)
        } catch {
            persistence.updatePendingEvent(localID: localID, syncStatus: .failed)
        }
    }
}
