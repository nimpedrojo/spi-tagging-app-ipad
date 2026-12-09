import XCTest
@testable import SoccerTagiPad

@MainActor
final class SessionStoreTests: XCTestCase {
    func testPersistAndLoadSession() async throws {
        let persistence = try PersistenceController(inMemory: true)
        let store = SessionStore(persistence: persistence)

        try store.persistSession(userId: 42, username: "pedro", teamName: "SoccerTag")
        XCTAssertTrue(store.hasSession)
        XCTAssertEqual(store.currentSession?.username, "pedro")

        let anotherStore = SessionStore(persistence: persistence)
        try anotherStore.loadSession()

        XCTAssertTrue(anotherStore.hasSession)
        XCTAssertEqual(anotherStore.currentSession?.userId, 42)
        XCTAssertEqual(anotherStore.currentSession?.teamName, "SoccerTag")
    }

    func testClearSessionRemovesPersistedSession() async throws {
        let persistence = try PersistenceController(inMemory: true)
        let store = SessionStore(persistence: persistence)

        try store.persistSession(userId: 1, username: "demo", teamName: nil)
        try store.clearSession()

        XCTAssertFalse(store.hasSession)
        XCTAssertNil(try persistence.fetchCurrentSession())
    }

    func testPersistAuthSessionMapsDomainToStoredSession() async throws {
        let persistence = try PersistenceController(inMemory: true)
        let store = SessionStore(persistence: persistence)

        try store.persistSession(
            AuthSession(userId: 7, username: "coach", teamName: "Senior A")
        )

        XCTAssertEqual(store.currentSession?.userId, 7)
        XCTAssertEqual(store.currentSession?.username, "coach")
        XCTAssertEqual(store.currentSession?.teamName, "Senior A")
    }
}
