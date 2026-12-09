import XCTest
@testable import SoccerTagiPad

@MainActor
final class PersistenceIntegrityTests: XCTestCase {
    private enum InjectedFailure: Error { case read, write }

    func testInvalidStoreAndAuxiliariesArePreservedByteForByte() async throws {
        let directory = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let storeURL = directory.appending(path: "SoccerTag.store")
        let files = [storeURL, storeURL.appendingPathExtension("sqlite"), URL(fileURLWithPath: storeURL.path + "-wal"), URL(fileURLWithPath: storeURL.path + "-shm")]
        for file in files { try Data(file.lastPathComponent.utf8).write(to: file) }

        XCTAssertThrowsError(try PersistenceController(storeURL: storeURL))
        XCTAssertThrowsError(try PersistenceController(storeURL: storeURL))

        XCTAssertEqual(Set(try FileManager.default.contentsOfDirectory(atPath: directory.path)), Set(files.map(\.lastPathComponent)))
        for file in files { XCTAssertEqual(try Data(contentsOf: file), Data(file.lastPathComponent.utf8)) }
    }

    func testMissingPrimaryWithRemainingWALDoesNotCreateAnEmptyStore() async throws {
        let directory = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let storeURL = directory.appending(path: "SoccerTag.store")
        let wal = URL(fileURLWithPath: storeURL.path + "-wal")
        let payload = Data("WAL fixture".utf8)
        try payload.write(to: wal)

        XCTAssertThrowsError(try PersistenceController(storeURL: storeURL)) { error in
            guard case PersistenceController.StoreError.orphanedStoreAuxiliaries = error else {
                return XCTFail("Expected an orphaned WAL error, got \(error)")
            }
        }
        XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: directory.path), [wal.lastPathComponent])
        XCTAssertEqual(try Data(contentsOf: wal), payload)
    }

    func testSwiftDataOpenFailureDoesNotReplaceMalformedSQLite() async throws {
        let directory = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let storeURL = directory.appending(path: "SoccerTag.store")
        let payload = Data("SQLite format 3\0".utf8) + Data(repeating: 0xA5, count: 4080)
        let wal = URL(fileURLWithPath: storeURL.path + "-wal")
        let shm = URL(fileURLWithPath: storeURL.path + "-shm")
        let auxiliaryPayload = Data("Auxiliary fixture".utf8)
        try payload.write(to: storeURL)
        try auxiliaryPayload.write(to: wal)
        try auxiliaryPayload.write(to: shm)

        XCTAssertThrowsError(try PersistenceController(storeURL: storeURL)) { error in
            XCTAssertFalse(error is PersistenceController.StoreError)
        }
        XCTAssertEqual(try Data(contentsOf: storeURL), payload)
        XCTAssertEqual(try Data(contentsOf: wal), auxiliaryPayload)
        XCTAssertEqual(try Data(contentsOf: shm), auxiliaryPayload)
    }

    func testReadErrorsPropagateWithoutReplacingTheLastLoadedState() async throws {
        var failFetch = false
        let persistence = try PersistenceController(inMemory: true, beforeFetch: {
            if failFetch { throw InjectedFailure.read }
        })
        let active = ActiveMatchStore(persistence: persistence)
        let session = SessionStore(persistence: persistence)
        try active.saveNewMatch(matchId: "one", homeTeam: "Local", awayTeam: "Visita", playsAs: "home")
        try session.persistSession(userId: 12, username: "entrenador", teamName: nil)
        try persistence.insertPendingEvent(matchId: "one", payloadJSON: "fixture", syncStatus: .pending)
        failFetch = true

        XCTAssertThrowsError(try active.load())
        XCTAssertThrowsError(try session.loadSession())
        XCTAssertThrowsError(try persistence.fetchPendingEvents(matchId: "one"))
        XCTAssertEqual(active.activeMatch?.matchId, "one")
        XCTAssertEqual(session.currentSession?.userId, 12)
    }

    func testFailedClockSaveAndLogoutRollBackAndPreserveReopenedData() async throws {
        let directory = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let storeURL = directory.appending(path: "SoccerTag.store")
        do {
            var failSave = false
            let persistence = try PersistenceController(storeURL: storeURL, saveChanges: { context in
                if failSave { throw InjectedFailure.write }
                try context.save()
            })
            let active = ActiveMatchStore(persistence: persistence)
            let session = SessionStore(persistence: persistence)
            let start = Date(timeIntervalSince1970: 100)
            try active.saveNewMatch(matchId: "one", homeTeam: "Local", awayTeam: "Visita", playsAs: "home", startedAt: start)
            try session.persistSession(userId: 12, username: "entrenador", teamName: nil)
            failSave = true

            XCTAssertThrowsError(try active.pause(at: start.addingTimeInterval(10)))
            XCTAssertEqual(active.activeMatch?.isRunning, true)
            XCTAssertEqual(active.activeMatch?.accumulatedElapsedMs, 0)
            XCTAssertEqual(try persistence.fetchActiveMatch()?.isRunning, true)
            XCTAssertThrowsError(try session.clearSession())
            XCTAssertEqual(session.currentSession?.userId, 12)
            XCTAssertEqual(try persistence.fetchCurrentSession()?.userId, 12)
        }

        let reopened = try PersistenceController(storeURL: storeURL)
        XCTAssertEqual(try reopened.fetchActiveMatch()?.isRunning, true)
        XCTAssertEqual(try reopened.fetchActiveMatch()?.accumulatedElapsedMs, 0)
        XCTAssertEqual(try reopened.fetchCurrentSession()?.userId, 12)
    }

    func testLogoutAndReopenPreserveTwoMatchesWithAllQueueStates() async throws {
        let directory = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let storeURL = directory.appending(path: "SoccerTag.store")
        var expected: [UUID: String] = [:]
        do {
            let persistence = try PersistenceController(storeURL: storeURL)
            let active = ActiveMatchStore(persistence: persistence)
            let session = SessionStore(persistence: persistence)
            try session.persistSession(userId: 42, username: "entrenadora", teamName: nil)
            for id in ["one", "two"] {
                try active.saveNewMatch(matchId: id, homeTeam: "Local", awayTeam: "Visita", playsAs: "away")
                for status in [PendingEventSyncStatus.pending, .syncing, .synced, .failed] {
                    let event = try persistence.insertPendingEvent(matchId: id, payloadJSON: "fixture-\(status.rawValue)",
                                                                  syncStatus: status, remoteReference: "ref-\(id)", clientEventId: "client-\(id)")
                    expected[event.localID] = rowSnapshot(event)
                }
            }
            let recovered = ActiveMatchStore(persistence: persistence)
            try recovered.load()
            XCTAssertEqual(recovered.activeMatch?.matchId, "two")
            try session.clearSession()
            XCTAssertFalse(session.hasSession)
            XCTAssertEqual(active.activeMatch?.matchId, "two")
        }

        let reopened = try PersistenceController(storeURL: storeURL)
        let recovered = ActiveMatchStore(persistence: reopened)
        try recovered.load()
        XCTAssertEqual(recovered.activeMatch?.matchId, "two")
        XCTAssertNil(try reopened.fetchCurrentSession())
        XCTAssertEqual(try reopened.fetchActiveMatch(matchId: "one")?.matchId, "one")
        XCTAssertEqual(try reopened.fetchActiveMatch(matchId: "two")?.matchId, "two")
        XCTAssertEqual(Dictionary(uniqueKeysWithValues: try reopened.fetchPendingEvents().map { ($0.localID, rowSnapshot($0)) }), expected)
        XCTAssertEqual(expected.count, 8)
    }

    private func makeTemporaryDirectory() throws -> URL {
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: false)
        return directory
    }

    private func rowSnapshot(_ event: StoredPendingEvent) -> String {
        [event.matchId, event.payloadJSON, event.syncStatusRawValue, event.remoteReference, event.clientEventId,
         event.createdAt.timeIntervalSinceReferenceDate.description].compactMap { $0 }.joined(separator: "|")
    }
}
