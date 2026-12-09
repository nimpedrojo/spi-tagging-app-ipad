import Foundation

@MainActor
final class PendingEventStore {
    enum Delivery: Equatable {
        case confirmed
        case unconfirmed
        case statusNotSaved
    }

    private let persistence: PersistenceController
    private let apiClient: APIClient
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    init(persistence: PersistenceController, apiClient: APIClient) {
        self.persistence = persistence
        self.apiClient = apiClient
    }

    func pendingCount(matchId: String) throws -> Int {
        try persistence.fetchPendingEvents(matchId: matchId).filter { $0.syncStatus != .synced }.count
    }

    func recordEvent(_ request: RegisterEventRequestDTO, localID: UUID, createdAt: Date) async throws -> Delivery {
        if let existing = try persistence.fetchPendingEvent(localID: localID) {
            let savedRequest = try decoder.decode(RegisterEventRequestDTO.self, from: Data(existing.payloadJSON.utf8))
            guard savedRequest == request, existing.matchId == request.matchId else {
                throw PersistenceController.StoreError.conflictingEventID
            }
            return existing.syncStatus == .synced ? .confirmed : .unconfirmed
        }

        // Commit the payload and reserve its only automatic delivery in one write.
        // Reopening never interprets a saved row as permission to send again.
        try persistence.insertPendingEvent(
            localID: localID,
            matchId: request.matchId,
            payloadJSON: String(decoding: try encoder.encode(request), as: UTF8.self),
            syncStatus: .syncing,
            clientEventId: localID.uuidString,
            createdAt: createdAt
        )

        let status: PendingEventSyncStatus
        do {
            let response = try await apiClient.registerEvent(request)
            status = response.ok ? .synced : .failed
        } catch {
            status = .failed
        }
        do {
            try persistence.updatePendingEvent(localID: localID, syncStatus: status)
        } catch {
            // The capture was committed. A failed status write must not trigger another POST.
            return .statusNotSaved
        }
        return status == .synced ? .confirmed : .unconfirmed
    }
}
