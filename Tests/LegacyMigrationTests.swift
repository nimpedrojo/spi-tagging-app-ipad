import Foundation
import XCTest
@testable import SoccerTagiPad

@MainActor
final class LegacyMigrationTests: XCTestCase {
    enum Failure: Error { case interruptedCommit }

    func testRealLegacyStorePreservesEveryRowAndOriginalFilesAfterInterruptedRetry() async throws {
        let location = try makeLocation()
        defer { try? FileManager.default.removeItem(at: location) }
        let legacy = location.appending(path: "SoccerTag.store")
        let local = location.appending(path: "SoccerTagLocal.store")
        let stage = location.appending(path: "SoccerTag-Legacy-Stage")
        let payload = #"{"matchId":"one","period":"1T","tMatchMs":2100,"selections":{"evento":["Gol"],"equipo":["Equipo propio"],"zona":["5"]}}"#
        var identifiers: Set<String> = []
        let old = try PersistenceController(storeURL: legacy)
        // Keep the fixture connection idle so its asynchronous close cannot checkpoint the original WAL during byte comparisons.
        defer { withExtendedLifetime(old) {} }
        let active = ActiveMatchStore(persistence: old)
        try active.saveNewMatch(matchId: "one", homeTeam: "Club vs Norte", awayTeam: "Rival", playsAs: "away")
        let cases: [(String, String, PendingEventSyncStatus)] = [
            ("one", payload, .pending), ("one", payload, .syncing), ("one", payload, .synced), ("one", "{roto", .failed),
            ("orphan", payload.replacingOccurrences(of: "one", with: "orphan"), .pending)
        ]
        for (matchID, body, status) in cases {
            let event = try old.insertPendingEvent(matchId: matchID, payloadJSON: body, syncStatus: status,
                                                   remoteReference: "ref", clientEventId: "client")
            identifiers.insert("event/\(event.localID.uuidString.lowercased())")
        }
        let original = try originalFiles(location)
        let player = ConfiguredPlayer(name: "Álex", number: "09", isStarter: true)
        let configuration = TeamConfiguration(teamName: "Club vs Norte", players: [player])
        let migration = LegacyMigration(originalURL: legacy, stagingDirectory: stage, settingsData: try JSONEncoder().encode(configuration))
        try FileManager.default.createDirectory(at: stage, withIntermediateDirectories: false)
        try Data("partial copy".utf8).write(to: stage.appending(path: legacy.lastPathComponent))
        do {
            let repository = try LocalMatchRepository.open(at: local) { _ in throw Failure.interruptedCommit }
            XCTAssertThrowsError(try migration.run(into: repository)) { error in
                XCTAssertTrue(error is Failure)
            }
            XCTAssertTrue(try repository.needsMigration())
            XCTAssertTrue(try repository.recoveryItems().isEmpty)
        }
        XCTAssertEqual(try originalFiles(location), original)
        XCTAssertFalse(FileManager.default.fileExists(atPath: stage.path))
        do {
            let repository = try LocalMatchRepository.open(at: local)
            try migration.run(into: repository)
            let first = try repository.recoveryItems()
            try migration.run(into: repository)
            XCTAssertEqual(try repository.recoveryItems(), first)
        }
        let reopened = try LocalMatchRepository.open(at: local)
        let items = try reopened.recoveryItems()
        XCTAssertEqual(Set(items.map(\.id)), identifiers.union(["match/one"]))
        XCTAssertEqual(try reopened.settings().team, configuration)
        XCTAssertFalse(try reopened.needsMigration())
        XCTAssertNil(try reopened.openMatch())
        XCTAssertTrue(try reopened.history().isEmpty)
        let snapshots = try items.filter { $0.id.hasPrefix("event/") }.map {
            try XCTUnwrap(JSONSerialization.jsonObject(with: $0.payload) as? [String: Any])
        }
        XCTAssertEqual(Set(snapshots.compactMap { $0["syncStatus"] as? String }), Set(["pending", "syncing", "synced", "failed"]))
        XCTAssertTrue(snapshots.contains { $0["payloadJSON"] as? String == "{roto" })
        XCTAssertTrue(snapshots.allSatisfy { $0["remoteReference"] as? String == "ref" && $0["clientEventId"] as? String == "client" })
        XCTAssertTrue(items.contains { $0.matchID == "orphan" && $0.reason.contains("no tiene partido activo") })
        let archivedMatch = try XCTUnwrap(items.first { $0.id == "match/one" })
        let metadata = try XCTUnwrap(JSONSerialization.jsonObject(with: archivedMatch.payload) as? [String: Any])
        XCTAssertEqual(metadata["playsAs"] as? String, "away")
        XCTAssertEqual(metadata["homeTeam"] as? String, "Club vs Norte")
        XCTAssertEqual(try originalFiles(location), original)
    }

    func testUnreadableStoreAndMalformedSettingsRemainRecoverable() async throws {
        let location = try makeLocation()
        defer { try? FileManager.default.removeItem(at: location) }
        let legacy = location.appending(path: "SoccerTag.store")
        let bytes = Data("invalid legacy file".utf8)
        try bytes.write(to: legacy)
        let rosterBytes = Data("{invalid roster".utf8)
        let repository = try LocalMatchRepository.open(at: location.appending(path: "local.store"))
        let migration = LegacyMigration(originalURL: legacy, stagingDirectory: location.appending(path: "Stage"), settingsData: rosterBytes)
        try migration.run(into: repository)
        let items = try repository.recoveryItems()
        XCTAssertEqual(items.count, 2)
        XCTAssertEqual(items.first { $0.id.hasPrefix("defaults/") }?.payload, rosterBytes)
        XCTAssertEqual(try Data(contentsOf: legacy), bytes)
        XCTAssertEqual(try repository.settings().team, .empty)
        let store = try LocalMatchStore(repository: repository, time: .live())
        _ = try store.create(own: "A", rival: "B", side: .home, direction: .right)
    }

    private func makeLocation() throws -> URL {
        let path = FileManager.default.temporaryDirectory.appending(path: "LegacyMigration-\(UUID())", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: path, withIntermediateDirectories: false)
        return path
    }

    private func originalFiles(_ folder: URL) throws -> [String: Data] {
        let names = try FileManager.default.contentsOfDirectory(atPath: folder.path).filter { $0.hasPrefix("SoccerTag.store") }
        return try Dictionary(uniqueKeysWithValues: names.map { ($0, try Data(contentsOf: folder.appending(path: $0))) })
    }
}
