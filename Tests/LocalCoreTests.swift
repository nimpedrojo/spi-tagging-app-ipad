import Foundation
import SwiftData
import XCTest
@testable import SoccerTagiPad

@MainActor
final class LocalCoreTests: XCTestCase {
    enum Failure: Error { case interrupted }

    func testFreshBootstrapAndReopenKeepVisitorRosterAndCatalog() async throws {
        let folder = try makeFolder()
        let defaults = try makeDefaults()
        defer { cleanup(folder, defaults: defaults) }
        let player = ConfiguredPlayer(name: " Alex ", number: " 09 ", isStarter: true)
        let id: UUID
        do {
            let app = try AppDependencies.bootstrap(directory: folder, defaults: defaults)
            XCTAssertNil(app.matches.current)
            XCTAssertTrue(try app.matches.history().isEmpty)
            XCTAssertTrue(try app.matches.recoveryItems().isEmpty)
            var settings = LocalTeamSettings(team: .init(teamName: "Club vs Norte", players: [player]),
                                             favoriteEventCodes: ["OBSERVATION", "GOAL", "GOAL"])
            try app.matches.saveSettings(settings)
            id = try app.matches.create(own: " Club vs Norte ", rival: " Atléticos ", side: .away, direction: .left)
            settings.team.players[0].number = "11"
            settings.team.players[0].name = "Alex editado"
            try app.matches.saveSettings(settings)
        }
        let reopened = try AppDependencies.bootstrap(directory: folder, defaults: defaults)
        let match = try XCTUnwrap(reopened.matches.current)
        XCTAssertEqual(match.id, id)
        XCTAssertEqual(match.phase, .preparation)
        XCTAssertEqual(match.ownSide, .away)
        XCTAssertEqual(match.home.name, "Atléticos")
        XCTAssertEqual(match.away.name, "Club vs Norte")
        XCTAssertEqual(match.away.players.map(\.shirtNumber), ["09"])
        XCTAssertEqual(match.away.players.map(\.initialRole), [.starter])
        XCTAssertEqual(match.away.players.map(\.id), [player.id])
        XCTAssertEqual(reopened.matches.settings.team.players.map(\.number), ["11"])
        XCTAssertEqual(reopened.matches.settings.team.players.map(\.id), [player.id])
        XCTAssertEqual(match.initialOwnAttackDirection, .left)
        XCTAssertEqual(match.catalogVersion, 1)
        XCTAssertEqual(match.favoriteEventCodes, ["GOAL", "OBSERVATION"])
        XCTAssertEqual(match.zoneLayout, "soccertag-12-v1")
        XCTAssertEqual(LocalCatalog.events.map(\.id), ["GOAL", "SHOT_ON", "SHOT_OFF", "RECOVERY", "TURNOVER", "SAVE", "CORNER", "FOUL", "PENALTY", "YELLOW_CARD", "RED_CARD", "SUBSTITUTION", "OBSERVATION"])
        XCTAssertEqual(LocalCatalog.zones, [[1, 4, 7, 10], [2, 5, 8, 11], [3, 6, 9, 12]])
        XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: folder.path).filter { $0.hasPrefix("SoccerTag-Recovery-") }, [])
    }

    func testSimultaneousCreatesLeaveOneOpenAndPreserveClosed() async throws {
        let folder = try makeFolder()
        defer { cleanup(folder) }
        let repository = try open(folder)
        let first = try LocalMatchStore(repository: repository, time: .live())
        let second = try LocalMatchStore(repository: repository, time: .live())
        let a = Task { @MainActor in try first.create(own: "A", rival: "B", side: .home, direction: .right) }
        let b = Task { @MainActor in try second.create(own: "C", rival: "D", side: .away, direction: .left) }
        var created: [UUID] = []
        for task in [a, b] {
            switch await task.result {
            case let .success(id): created.append(id)
            case .failure(LocalMatchRepository.ValidationError.openMatchExists): break
            case let .failure(error): XCTFail("Unexpected error: \(error)")
            }
        }
        XCTAssertEqual(created.count, 1)
        let id = try XCTUnwrap(created.first)
        let recovered = try LocalMatchStore(repository: repository, time: .live())
        XCTAssertEqual(recovered.current?.id, id)
        let closed = try recovered.close(id: id)
        XCTAssertTrue(closed.periods.isEmpty)
        XCTAssertEqual(try recovered.close(id: id), closed)
        let next = try recovered.create(own: "E", rival: "F", side: .home, direction: .right)
        XCTAssertNotEqual(id, next)
        XCTAssertEqual(try repository.history().map(\.id), [id])
        XCTAssertEqual(try repository.openMatch()?.id, next)
    }

    func testRejectsDuplicateDorsalsAndFailedConfigurationSaveKeepsState() async throws {
        let folder = try makeFolder()
        defer { cleanup(folder) }
        var fail = false
        let repository = try LocalMatchRepository.open(at: folder.appending(path: "local.store")) { context in
            if fail { throw Failure.interrupted }
            try context.save()
        }
        let store = try LocalMatchStore(repository: repository, time: .live())
        let alice = ConfiguredPlayer(name: "Alex", number: "09", isStarter: true)
        let duplicate = ConfiguredPlayer(name: "Bea", number: " 09 ", isStarter: false)
        XCTAssertThrowsError(try store.saveSettings(.init(team: .init(teamName: "Club", players: [alice, duplicate]))))
        XCTAssertThrowsError(try store.create(own: "  ", rival: "B", side: .home, direction: .right))
        XCTAssertNil(store.current)
        let valid = LocalTeamSettings(team: .init(teamName: "Club", players: [alice]))
        try store.saveSettings(valid)
        let persisted = store.settings
        XCTAssertNotNil(persisted.ownTeamProfileId)
        fail = true
        XCTAssertThrowsError(try store.saveSettings(.init(team: .empty)))
        XCTAssertEqual(store.settings, persisted)
        XCTAssertEqual(try repository.settings(), persisted)
    }

    func testMonotonicClockPauseIntervalSecondHalfAndOrientation() async throws {
        let folder = try makeFolder()
        defer { cleanup(folder) }
        let clock = ClockFixture()
        let repository = try open(folder)
        let store = try LocalMatchStore(repository: repository, time: clock.source)
        let id = try store.create(own: "Local", rival: "Rival", side: .home, direction: .right)
        XCTAssertEqual(store.elapsedMs(), 0)
        try store.startPeriod()
        clock.monotonic = 10_000
        clock.wall.addTimeInterval(-86_400)
        XCTAssertEqual(store.elapsedMs(), 10_000)
        try store.correctOrientation(to: .left)
        XCTAssertEqual(store.current?.activePeriod?.revision, 2)
        XCTAssertEqual(store.current?.activePeriod?.updatedAt, clock.wall)
        XCTAssertEqual(store.current?.initialOwnAttackDirection, .right)
        try store.pause()
        clock.monotonic = 50_000
        XCTAssertEqual(store.elapsedMs(), 10_000)
        try store.resume()
        clock.monotonic = 54_000
        try store.finishPeriod()
        XCTAssertEqual(store.current?.phase, .interval)
        XCTAssertNil(store.current?.activePeriod)
        clock.monotonic += 300_000
        XCTAssertEqual(store.elapsedMs(), 14_000)
        try store.startPeriod()
        let second = try XCTUnwrap(store.current?.activePeriod)
        XCTAssertEqual(second.id, "2T")
        XCTAssertEqual(second.startMatchElapsedMs, store.elapsedMs())
        XCTAssertEqual(second.ownAttackDirection, .right)
        clock.monotonic += 42_000
        try store.finishPeriod()
        let closed = try XCTUnwrap(repository.match(id: id))
        XCTAssertEqual(closed.phase, .closed)
        XCTAssertEqual(closed.elapsedMs, 56_000)
        XCTAssertEqual(closed.periods.last?.endMatchElapsedMs, 56_000)
        XCTAssertNil(store.current)
    }

    func testDiskCheckpointRelaunchUsesConfirmedFloorAndRejectsLowerCorrection() async throws {
        let folder = try makeFolder()
        defer { cleanup(folder) }
        let firstClock = ClockFixture()
        let id: UUID
        do {
            let repository = try open(folder)
            let store = try LocalMatchStore(repository: repository, time: firstClock.source)
            id = try store.create(own: "A", rival: "B", side: .home, direction: .right)
            try store.startPeriod()
            firstClock.monotonic = 6_000
            try store.checkpoint()
            let team = try XCTUnwrap(store.current?.ownTeam.id)
            try repository.persistence.transaction { context in
                context.insert(try LocalEvent(id: UUID(), matchId: id, sequence: 1, typeCode: "YELLOW_CARD", teamId: team,
                                               periodId: "1T", matchElapsedMs: 7_000, periodElapsedMs: 7_000,
                                               capturedAt: firstClock.wall))
            }
            firstClock.monotonic = 50_000
        }
        let nextClock = ClockFixture()
        nextClock.wall.addTimeInterval(100_000)
        let repository = try open(folder)
        let store = try LocalMatchStore(repository: repository, time: nextClock.source)
        XCTAssertTrue(store.needsClockRecovery)
        XCTAssertEqual(store.elapsedMs(), 6_000)
        XCTAssertThrowsError(try store.resume())
        XCTAssertThrowsError(try store.close(id: id))
        XCTAssertThrowsError(try store.recoverClock(correctedElapsedMs: 6_999))
        XCTAssertTrue(store.needsClockRecovery)
        try store.recoverClock()
        XCTAssertEqual(store.elapsedMs(), 7_000)
        XCTAssertEqual(store.current?.phase, .paused)
        try store.resume()
        nextClock.monotonic = 500
        XCTAssertEqual(store.elapsedMs(), 7_500)
        try store.checkpoint()
        let relaunched = try LocalMatchStore(repository: repository, time: nextClock.source)
        XCTAssertTrue(relaunched.needsClockRecovery)
        try relaunched.recoverClock(correctedElapsedMs: 8_000)
        XCTAssertEqual(try repository.openMatch()?.elapsedMs, 8_000)
        XCTAssertEqual(relaunched.current?.phase, .paused)
        try relaunched.resume()
        nextClock.monotonic += 500
        nextClock.wall.addTimeInterval(-200_000)
        XCTAssertEqual(try relaunched.close(id: id).elapsedMs, 8_500)
        XCTAssertEqual(try repository.events(matchID: id).map(\.sequence), [1])
    }

    func testFailedAtomicClosureKeepsEventsAndDurableOpenState() async throws {
        let folder = try makeFolder()
        defer { cleanup(folder) }
        var fail = false
        let clock = ClockFixture()
        let url = folder.appending(path: "local.store")
        let id: UUID
        let eventID = UUID()
        do {
            let repository = try LocalMatchRepository.open(at: url) { context in
                if fail { throw Failure.interrupted }
                try context.save()
            }
            let store = try LocalMatchStore(repository: repository, time: clock.source)
            id = try store.create(own: "A", rival: "B", side: .away, direction: .right)
            try store.startPeriod()
            let team = try XCTUnwrap(store.current?.ownTeam.id)
            try repository.persistence.transaction { context in
                context.insert(try LocalEvent(id: eventID, matchId: id, sequence: 1, typeCode: "GOAL", teamId: team,
                                               periodId: "1T", matchElapsedMs: 0, periodElapsedMs: 0, capturedAt: clock.wall,
                                               zone: .init(code: "5", x: 0.375, y: 0.5, coordinateSource: .cellCenter)))
            }
            clock.monotonic = 4_000
            fail = true
            XCTAssertThrowsError(try store.close(id: id))
            XCTAssertEqual(store.current?.phase, .running)
            XCTAssertNil(try repository.openMatch()?.activePeriod?.endedAt)
            XCTAssertEqual(try repository.events(matchID: id).map(\.id), [eventID])
            fail = false
            let closed = try store.close(id: id)
            XCTAssertEqual(closed.elapsedMs, 4_000)
            XCTAssertEqual(closed.periods.last?.endMatchElapsedMs, 4_000)
        }
        let reopened = try LocalMatchRepository.open(at: url)
        XCTAssertNil(try reopened.openMatch())
        XCTAssertEqual(try reopened.history().map(\.id), [id])
        let persisted = try XCTUnwrap(reopened.events(matchID: id).first)
        XCTAssertEqual(persisted.id, eventID)
        let zone = try JSONDecoder().decode(LocalEvent.Zone.self, from: XCTUnwrap(persisted.zoneData))
        XCTAssertEqual(zone.code, "5")
    }

    private func open(_ folder: URL) throws -> LocalMatchRepository {
        try LocalMatchRepository.open(at: folder.appending(path: "local.store"))
    }

    private func makeFolder() throws -> URL {
        let path = FileManager.default.temporaryDirectory.appending(path: "LocalCore-\(UUID())", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: path, withIntermediateDirectories: false)
        return path
    }

    private func makeDefaults() throws -> UserDefaults {
        try XCTUnwrap(UserDefaults(suiteName: "SoccerTagTests.\(UUID())"))
    }

    private func cleanup(_ url: URL, defaults: UserDefaults? = nil) {
        defaults?.removeObject(forKey: LegacyMigration.settingsKey)
        try? FileManager.default.removeItem(at: url)
    }

    private final class ClockFixture {
        var wall = Date(timeIntervalSince1970: 10_000)
        var monotonic = 0
        var source: LocalMatchStore.TimeSource { .init(wallNow: { self.wall }, monotonicMs: { self.monotonic }) }
    }
}
