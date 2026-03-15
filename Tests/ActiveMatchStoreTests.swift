import XCTest
@testable import SoccerTagiPad

@MainActor
final class ActiveMatchStoreTests: XCTestCase {
    func testRestoreActiveMatchFromLocalPersistence() {
        let persistence = PersistenceController(inMemory: true)
        let store = ActiveMatchStore(persistence: persistence)

        store.saveNewMatch(matchId: "match-1", homeTeam: "Home", awayTeam: "Away", playsAs: "home", startedAt: Date(timeIntervalSince1970: 1_000))

        let restored = ActiveMatchStore(persistence: persistence)
        restored.load()

        XCTAssertTrue(restored.hasActiveMatch)
        XCTAssertEqual(restored.activeMatch?.matchId, "match-1")
        XCTAssertEqual(restored.activeMatch?.homeTeam, "Home")
        XCTAssertEqual(restored.activeMatch?.awayTeam, "Away")
        XCTAssertEqual(restored.activeMatch?.currentPeriod, "1T")
        XCTAssertEqual(restored.activeMatch?.isRunning, true)
    }

    func testAccumulatedElapsedMsIsCorrectWhenPaused() {
        let persistence = PersistenceController(inMemory: true)
        let store = ActiveMatchStore(persistence: persistence)
        let startDate = Date(timeIntervalSince1970: 1_000)
        let pauseDate = Date(timeIntervalSince1970: 1_010)

        store.saveNewMatch(matchId: "match-1", homeTeam: "Home", awayTeam: "Away", playsAs: "home", startedAt: startDate)
        store.pause(at: pauseDate)

        XCTAssertEqual(store.activeMatch?.accumulatedElapsedMs, 10_000)
        XCTAssertEqual(store.elapsedMs(at: Date(timeIntervalSince1970: 1_020)), 10_000)
        XCTAssertEqual(store.activeMatch?.isRunning, false)
    }

    func testRestorationAfterBackgroundKeepsElapsedTime() {
        let persistence = PersistenceController(inMemory: true)
        let store = ActiveMatchStore(persistence: persistence)
        let startDate = Date(timeIntervalSince1970: 2_000)
        let backgroundReturnDate = Date(timeIntervalSince1970: 2_015)

        store.saveNewMatch(matchId: "match-2", homeTeam: "Home", awayTeam: "Away", playsAs: "home", startedAt: startDate)

        let restored = ActiveMatchStore(persistence: persistence)
        restored.load()

        XCTAssertEqual(restored.elapsedMs(at: backgroundReturnDate), 15_000)
        XCTAssertEqual(restored.activeMatch?.isRunning, true)
    }

    func testResumeDoesNotResetAccumulatedTime() {
        let persistence = PersistenceController(inMemory: true)
        let store = ActiveMatchStore(persistence: persistence)
        let startDate = Date(timeIntervalSince1970: 3_000)
        let pauseDate = Date(timeIntervalSince1970: 3_020)
        let resumeDate = Date(timeIntervalSince1970: 3_050)
        let checkDate = Date(timeIntervalSince1970: 3_055)

        store.saveNewMatch(matchId: "match-3", homeTeam: "Home", awayTeam: "Away", playsAs: "home", startedAt: startDate)
        store.pause(at: pauseDate)
        store.resume(at: resumeDate)

        XCTAssertEqual(store.elapsedMs(at: checkDate), 25_000)
        XCTAssertEqual(store.activeMatch?.accumulatedElapsedMs, 20_000)
        XCTAssertEqual(store.activeMatch?.isRunning, true)
    }
}
