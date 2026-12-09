import XCTest
@testable import SoccerTagiPad

@MainActor
final class ActiveMatchStoreTests: XCTestCase {
    func testRestoreActiveMatchFromLocalPersistence() async throws {
        let persistence = try PersistenceController(inMemory: true)
        let store = ActiveMatchStore(persistence: persistence)

        try store.saveNewMatch(matchId: "match-1", homeTeam: "Home", awayTeam: "Away", playsAs: "home", startedAt: Date(timeIntervalSince1970: 1_000))

        let restored = ActiveMatchStore(persistence: persistence)
        try restored.load()

        XCTAssertTrue(restored.hasActiveMatch)
        XCTAssertEqual(restored.activeMatch?.matchId, "match-1")
        XCTAssertEqual(restored.activeMatch?.homeTeam, "Home")
        XCTAssertEqual(restored.activeMatch?.awayTeam, "Away")
        XCTAssertEqual(restored.activeMatch?.currentPeriod, "1T")
        XCTAssertEqual(restored.activeMatch?.isRunning, true)
    }

    func testAccumulatedElapsedMsIsCorrectWhenPaused() async throws {
        let persistence = try PersistenceController(inMemory: true)
        let store = ActiveMatchStore(persistence: persistence)
        let startDate = Date(timeIntervalSince1970: 1_000)
        let pauseDate = Date(timeIntervalSince1970: 1_010)

        try store.saveNewMatch(matchId: "match-1", homeTeam: "Home", awayTeam: "Away", playsAs: "home", startedAt: startDate)
        try store.pause(at: pauseDate)

        XCTAssertEqual(store.activeMatch?.accumulatedElapsedMs, 10_000)
        XCTAssertEqual(store.elapsedMs(at: Date(timeIntervalSince1970: 1_020)), 10_000)
        XCTAssertEqual(store.activeMatch?.isRunning, false)
    }

    func testRestorationAfterBackgroundKeepsElapsedTime() async throws {
        let persistence = try PersistenceController(inMemory: true)
        let store = ActiveMatchStore(persistence: persistence)
        let startDate = Date(timeIntervalSince1970: 2_000)
        let backgroundReturnDate = Date(timeIntervalSince1970: 2_015)

        try store.saveNewMatch(matchId: "match-2", homeTeam: "Home", awayTeam: "Away", playsAs: "home", startedAt: startDate)

        let restored = ActiveMatchStore(persistence: persistence)
        try restored.load()

        XCTAssertEqual(restored.elapsedMs(at: backgroundReturnDate), 15_000)
        XCTAssertEqual(restored.activeMatch?.isRunning, true)
    }

    func testResumeDoesNotResetAccumulatedTime() async throws {
        let persistence = try PersistenceController(inMemory: true)
        let store = ActiveMatchStore(persistence: persistence)
        let startDate = Date(timeIntervalSince1970: 3_000)
        let pauseDate = Date(timeIntervalSince1970: 3_020)
        let resumeDate = Date(timeIntervalSince1970: 3_050)
        let checkDate = Date(timeIntervalSince1970: 3_055)

        try store.saveNewMatch(matchId: "match-3", homeTeam: "Home", awayTeam: "Away", playsAs: "home", startedAt: startDate)
        try store.pause(at: pauseDate)
        try store.resume(at: resumeDate)

        XCTAssertEqual(store.elapsedMs(at: checkDate), 25_000)
        XCTAssertEqual(store.activeMatch?.accumulatedElapsedMs, 20_000)
        XCTAssertEqual(store.activeMatch?.isRunning, true)
    }
}
