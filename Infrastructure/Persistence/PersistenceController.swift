import Foundation
import SwiftData

@MainActor
final class PersistenceController {
    enum StoreError: Error {
        case invalidStoreHeader
        case orphanedStoreAuxiliaries
        case conflictingEventID
        case missingQueuedEvent
        case cannotRestoreStore(backupDirectory: URL)
    }

    static let companionSuffixes = ["-wal", "-shm", ".sqlite", ".sqlite-wal", ".sqlite-shm"]
    private let container: ModelContainer
    private var context: ModelContext
    private let beforeFetch: () throws -> Void
    private let saveChanges: (ModelContext) throws -> Void

    init(
        inMemory: Bool = false,
        storeURL: URL? = nil,
        schema: Schema = Schema([StoredSession.self, StoredActiveMatch.self, StoredPendingEvent.self]),
        protectsOriginalOnOpen: Bool = true,
        beforeFetch: @escaping () throws -> Void = {},
        saveChanges: @escaping (ModelContext) throws -> Void = { try $0.save() }
    ) throws {
        let container: ModelContainer
        if inMemory {
            let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
            container = try ModelContainer(for: schema, configurations: [configuration])
        } else {
            let url = storeURL ?? URL.applicationSupportDirectory
                .appending(path: "SoccerTagiPad", directoryHint: .isDirectory)
                .appending(path: "SoccerTag.store")
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            container = try Self.openPersistentStore(at: url, schema: schema, protectsOriginal: protectsOriginalOnOpen)
        }
        self.container = container
        context = Self.makeContext(container)
        self.beforeFetch = beforeFetch
        self.saveChanges = saveChanges
    }

    private static func makeContext(_ container: ModelContainer) -> ModelContext {
        let context = ModelContext(container)
        context.autosaveEnabled = false
        return context
    }

    private static func openPersistentStore(at url: URL, schema: Schema, protectsOriginal: Bool) throws -> ModelContainer {
        let companions = companionSuffixes.map { URL(fileURLWithPath: url.path + $0) }
        let existingCompanions = companions.filter { FileManager.default.fileExists(atPath: $0.path) }
        let exists = try hasSQLiteHeader(at: url)
        let configuration = ModelConfiguration(schema: schema, url: url, cloudKitDatabase: .none)
        guard exists else {
            guard existingCompanions.isEmpty else { throw StoreError.orphanedStoreAuxiliaries }
            return try ModelContainer(for: schema, configurations: [configuration])
        }
        guard protectsOriginal else { return try ModelContainer(for: schema, configurations: [configuration]) }

        // SwiftData can change an existing SHM during a failed open. There are no app writers yet.
        let backup = try OpeningBackup(store: url, companions: existingCompanions)
        let container: ModelContainer
        do {
            container = try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            try backup.restoreChangedFiles()
            backup.discard()
            throw error
        }
        backup.discard()
        return container
    }

    private static func hasSQLiteHeader(at url: URL) throws -> Bool {
        let file: FileHandle
        do {
            file = try FileHandle(forReadingFrom: url)
        } catch let error as CocoaError where error.code == .fileNoSuchFile || error.code == .fileReadNoSuchFile {
            return false
        }
        defer { try? file.close() }

        // Reject non-SQLite files before SQLite can touch their WAL or SHM companions.
        let sqliteHeader = Data("SQLite format 3\0".utf8)
        guard try file.read(upToCount: sqliteHeader.count) == sqliteHeader else {
            throw StoreError.invalidStoreHeader
        }
        return true
    }

    func fetchCurrentSession() throws -> StoredSession? {
        var descriptor = FetchDescriptor<StoredSession>(sortBy: [SortDescriptor(\.createdAt, order: .reverse)])
        descriptor.fetchLimit = 1
        return try fetch(descriptor).first
    }

    func upsertSession(userId: Int, username: String, teamName: String?) throws -> StoredSession {
        let descriptor = FetchDescriptor<StoredSession>(predicate: #Predicate { $0.userId == userId })
        let existing = try fetch(descriptor).first
        return try write {
            if let existing {
                existing.username = username
                existing.teamName = teamName
                return existing
            }
            let session = StoredSession(userId: userId, username: username, teamName: teamName)
            context.insert(session)
            return session
        }
    }

    func clearSession() throws {
        let sessions = try fetch(FetchDescriptor<StoredSession>())
        try write {
            sessions.forEach { context.delete($0) }
        }
    }

    func fetchActiveMatch() throws -> StoredActiveMatch? {
        var descriptor = FetchDescriptor<StoredActiveMatch>(sortBy: [SortDescriptor(\.createdAt, order: .reverse)])
        descriptor.fetchLimit = 1
        return try fetch(descriptor).first
    }

    func fetchActiveMatch(matchId: String) throws -> StoredActiveMatch? {
        let descriptor = FetchDescriptor<StoredActiveMatch>(predicate: #Predicate { $0.matchId == matchId })
        return try fetch(descriptor).first
    }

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
    ) throws -> StoredActiveMatch {
        let existing = try fetchActiveMatch(matchId: matchId)
        return try write {
            if let existing {
                existing.homeTeam = homeTeam
                existing.awayTeam = awayTeam
                existing.playsAs = playsAs
                existing.currentPeriod = currentPeriod
                existing.isRunning = isRunning
                existing.accumulatedElapsedMs = accumulatedElapsedMs
                existing.lastStartedAt = lastStartedAt
                existing.scoreHomeVisible = scoreHomeVisible
                existing.scoreAwayVisible = scoreAwayVisible
                return existing
            }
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
            context.insert(activeMatch)
            return activeMatch
        }
    }

    func fetchPendingEvents(matchId: String? = nil) throws -> [StoredPendingEvent] {
        var descriptor = FetchDescriptor<StoredPendingEvent>(sortBy: [SortDescriptor(\.createdAt)])
        if let matchId {
            descriptor.predicate = #Predicate { $0.matchId == matchId }
        }
        return try fetch(descriptor)
    }

    func fetchPendingEvent(localID: UUID) throws -> StoredPendingEvent? {
        let descriptor = FetchDescriptor<StoredPendingEvent>(predicate: #Predicate { $0.localID == localID })
        return try fetch(descriptor).first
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
    ) throws -> StoredPendingEvent {
        guard try fetchPendingEvent(localID: localID) == nil else {
            throw StoreError.conflictingEventID
        }
        return try write {
            let event = StoredPendingEvent(
                localID: localID,
                matchId: matchId,
                payloadJSON: payloadJSON,
                syncStatus: syncStatus,
                remoteReference: remoteReference,
                clientEventId: clientEventId,
                createdAt: createdAt
            )
            context.insert(event)
            return event
        }
    }

    func updatePendingEvent(localID: UUID, syncStatus: PendingEventSyncStatus) throws {
        guard let event = try fetchPendingEvent(localID: localID) else { throw StoreError.missingQueuedEvent }
        try write { event.syncStatus = syncStatus }
    }

    func fetch<T: PersistentModel>(_ descriptor: FetchDescriptor<T>) throws -> [T] {
        try beforeFetch()
        return try context.fetch(descriptor)
    }

    private func write<T>(_ changes: () -> T) throws -> T {
        try transaction { _ in changes() }
    }

    func transaction<T>(_ changes: (ModelContext) throws -> T) throws -> T {
        do {
            let result = try changes(context)
            try saveChanges(context)
            return result
        } catch {
            context.rollback()
            // Discard cached SwiftData objects, which can retain values from a failed write.
            context = Self.makeContext(container)
            throw error
        }
    }

    private struct OpeningBackup {
        let directory: URL
        let files: [URL]

        init(store: URL, companions: [URL]) throws {
            let storeDirectory = store.deletingLastPathComponent()
            directory = storeDirectory.appending(path: "SoccerTag-Recovery-\(UUID().uuidString)", directoryHint: .isDirectory)
            files = [store] + companions
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: false)
            do {
                for file in files {
                    try FileManager.default.copyItem(at: file, to: copyURL(for: file))
                }
            } catch {
                discard()
                throw error
            }
        }

        func restoreChangedFiles() throws {
            do {
                for file in files {
                    let copy = copyURL(for: file)
                    guard !FileManager.default.contentsEqual(atPath: copy.path, andPath: file.path) else { continue }
                    try Data(contentsOf: copy, options: .mappedIfSafe).write(to: file, options: .atomic)
                }
            } catch {
                throw StoreError.cannotRestoreStore(backupDirectory: directory)
            }
        }

        func discard() {
            try? FileManager.default.removeItem(at: directory)
        }

        private func copyURL(for file: URL) -> URL {
            directory.appending(path: file.lastPathComponent)
        }
    }
}
