import Foundation
import SwiftData

@MainActor
final class PersistenceController {
    static let shared = PersistenceController()

    let container: ModelContainer

    init(inMemory: Bool = false) {
        let schema = Schema([
            StoredSession.self,
            StoredActiveMatch.self,
            StoredPendingEvent.self
        ])

        let configuration = Self.makeConfiguration(schema: schema, inMemory: inMemory)
        container = Self.makeContainer(schema: schema, configuration: configuration, inMemory: inMemory)
    }

    private static func makeConfiguration(schema: Schema, inMemory: Bool) -> ModelConfiguration {
        if inMemory {
            return ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        }

        return ModelConfiguration(schema: schema, url: storeURL)
    }

    private static func makeContainer(
        schema: Schema,
        configuration: ModelConfiguration,
        inMemory: Bool
    ) -> ModelContainer {
        do {
            return try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            guard !inMemory else {
                fatalError("Unable to create in-memory ModelContainer: \(error)")
            }

            do {
                try removePersistentStoreFiles()
                return try ModelContainer(for: schema, configurations: [configuration])
            } catch {
                fatalError("Unable to recreate ModelContainer after resetting store: \(error)")
            }
        }
    }

    private static var storeURL: URL {
        let appSupport = URL.applicationSupportDirectory
        let directory = appSupport.appending(path: "SoccerTagiPad", directoryHint: .isDirectory)

        do {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        } catch {
            fatalError("Unable to create Application Support directory: \(error)")
        }

        return directory.appending(path: "SoccerTag.store")
    }

    private static func removePersistentStoreFiles() throws {
        let fileManager = FileManager.default
        let baseURL = storeURL
        let urls = [
            baseURL,
            baseURL.appendingPathExtension("sqlite"),
            baseURL.appendingPathExtension("sqlite-shm"),
            baseURL.appendingPathExtension("sqlite-wal"),
            baseURL.deletingPathExtension().appendingPathExtension("store"),
            baseURL.deletingPathExtension().appendingPathExtension("store-shm"),
            baseURL.deletingPathExtension().appendingPathExtension("store-wal")
        ]

        for url in urls where fileManager.fileExists(atPath: url.path()) {
            try fileManager.removeItem(at: url)
        }
    }

    func fetchCurrentSession() -> StoredSession? {
        let descriptor = FetchDescriptor<StoredSession>(
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )
        return try? container.mainContext.fetch(descriptor).first
    }

    @discardableResult
    func upsertSession(userId: Int, username: String, teamName: String?) -> StoredSession {
        if let existing = fetchSession(for: userId) {
            existing.username = username
            existing.teamName = teamName
            save()
            return existing
        }

        let session = StoredSession(userId: userId, username: username, teamName: teamName)
        container.mainContext.insert(session)
        save()
        return session
    }

    func clearSession() {
        let descriptor = FetchDescriptor<StoredSession>()
        if let sessions = try? container.mainContext.fetch(descriptor) {
            sessions.forEach { container.mainContext.delete($0) }
            save()
        }
    }

    func fetchActiveMatch() -> StoredActiveMatch? {
        let descriptor = FetchDescriptor<StoredActiveMatch>(
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )
        return try? container.mainContext.fetch(descriptor).first
    }

    @discardableResult
    func upsertActiveMatch(
        matchId: String,
        homeTeam: String,
        awayTeam: String,
        playsAs: String,
        currentPeriod: String,
        isRunning: Bool,
        accumulatedElapsedMs: Int,
        lastStartedAt: Date?,
        scoreHomeVisible: Int,
        scoreAwayVisible: Int
    ) -> StoredActiveMatch {
        if let existing = fetchActiveMatch(matchId: matchId) {
            existing.homeTeam = homeTeam
            existing.awayTeam = awayTeam
            existing.playsAs = playsAs
            existing.currentPeriod = currentPeriod
            existing.isRunning = isRunning
            existing.accumulatedElapsedMs = accumulatedElapsedMs
            existing.lastStartedAt = lastStartedAt
            existing.scoreHomeVisible = scoreHomeVisible
            existing.scoreAwayVisible = scoreAwayVisible
            save()
            return existing
        }

        clearActiveMatch()
        let activeMatch = StoredActiveMatch(
            matchId: matchId,
            homeTeam: homeTeam,
            awayTeam: awayTeam,
            playsAs: playsAs,
            currentPeriod: currentPeriod,
            isRunning: isRunning,
            accumulatedElapsedMs: accumulatedElapsedMs,
            lastStartedAt: lastStartedAt,
            scoreHomeVisible: scoreHomeVisible,
            scoreAwayVisible: scoreAwayVisible
        )
        container.mainContext.insert(activeMatch)
        save()
        return activeMatch
    }

    func clearActiveMatch() {
        let descriptor = FetchDescriptor<StoredActiveMatch>()
        if let matches = try? container.mainContext.fetch(descriptor) {
            matches.forEach { container.mainContext.delete($0) }
            save()
        }
    }

    func clearPendingEvents() {
        let descriptor = FetchDescriptor<StoredPendingEvent>()
        if let events = try? container.mainContext.fetch(descriptor) {
            events.forEach { container.mainContext.delete($0) }
            save()
        }
    }

    func fetchPendingEvents(matchId: String? = nil) -> [StoredPendingEvent] {
        let descriptor: FetchDescriptor<StoredPendingEvent>
        if let matchId {
            let predicate = #Predicate<StoredPendingEvent> { event in
                event.matchId == matchId
            }
            descriptor = FetchDescriptor(
                predicate: predicate,
                sortBy: [SortDescriptor(\.createdAt, order: .forward)]
            )
        } else {
            descriptor = FetchDescriptor(sortBy: [SortDescriptor(\.createdAt, order: .forward)])
        }

        return (try? container.mainContext.fetch(descriptor)) ?? []
    }

    func fetchPendingEvent(localID: UUID) -> StoredPendingEvent? {
        let predicate = #Predicate<StoredPendingEvent> { event in
            event.localID == localID
        }
        let descriptor = FetchDescriptor<StoredPendingEvent>(predicate: predicate)
        return try? container.mainContext.fetch(descriptor).first
    }

    @discardableResult
    func insertPendingEvent(
        localID: UUID = UUID(),
        matchId: String,
        payloadJSON: String,
        syncStatus: PendingEventSyncStatus,
        remoteReference: String? = nil,
        clientEventId: String? = nil,
        createdAt: Date = .now
    ) -> StoredPendingEvent {
        let event = StoredPendingEvent(
            localID: localID,
            matchId: matchId,
            payloadJSON: payloadJSON,
            syncStatus: syncStatus,
            remoteReference: remoteReference,
            clientEventId: clientEventId,
            createdAt: createdAt
        )
        container.mainContext.insert(event)
        save()
        return event
    }

    func updatePendingEvent(
        localID: UUID,
        syncStatus: PendingEventSyncStatus,
        remoteReference: String? = nil
    ) {
        guard let event = fetchPendingEvent(localID: localID) else { return }
        event.syncStatus = syncStatus
        if let remoteReference {
            event.remoteReference = remoteReference
        }
        save()
    }

    func countUnsyncedPendingEvents(matchId: String) -> Int {
        fetchPendingEvents(matchId: matchId)
            .filter { $0.syncStatus == .pending || $0.syncStatus == .failed || $0.syncStatus == .syncing }
            .count
    }

    private func fetchSession(for userId: Int) -> StoredSession? {
        let predicate = #Predicate<StoredSession> { session in
            session.userId == userId
        }
        let descriptor = FetchDescriptor<StoredSession>(predicate: predicate)
        return try? container.mainContext.fetch(descriptor).first
    }

    private func fetchActiveMatch(matchId: String) -> StoredActiveMatch? {
        let predicate = #Predicate<StoredActiveMatch> { match in
            match.matchId == matchId
        }
        let descriptor = FetchDescriptor<StoredActiveMatch>(predicate: predicate)
        return try? container.mainContext.fetch(descriptor).first
    }

    private func save() {
        do {
            try container.mainContext.save()
        } catch {
            assertionFailure("SwiftData save failed: \(error)")
        }
    }
}
