import XCTest
@testable import SoccerTagiPad

@MainActor
final class SessionStoreTests: XCTestCase {
    func testPersistAndLoadSession() async {
        let persistence = PersistenceController(inMemory: true)
        let store = SessionStore(persistence: persistence)

        await store.persistSession(userId: 42, username: "pedro", teamName: "SoccerTag")
        XCTAssertTrue(store.hasSession)
        XCTAssertEqual(store.currentSession?.username, "pedro")

        let anotherStore = SessionStore(persistence: persistence)
        await anotherStore.loadSession()

        XCTAssertTrue(anotherStore.hasSession)
        XCTAssertEqual(anotherStore.currentSession?.userId, 42)
        XCTAssertEqual(anotherStore.currentSession?.teamName, "SoccerTag")
    }

    func testClearSessionRemovesPersistedSession() async {
        let persistence = PersistenceController(inMemory: true)
        let store = SessionStore(persistence: persistence)

        await store.persistSession(userId: 1, username: "demo", teamName: nil)
        await store.clearSession()

        XCTAssertFalse(store.hasSession)
        XCTAssertNil(persistence.fetchCurrentSession())
    }

    func testPersistAuthSessionMapsDomainToStoredSession() async {
        let persistence = PersistenceController(inMemory: true)
        let store = SessionStore(persistence: persistence)

        await store.persistSession(
            AuthSession(userId: 7, username: "coach", teamName: "Senior A")
        )

        XCTAssertEqual(store.currentSession?.userId, 7)
        XCTAssertEqual(store.currentSession?.username, "coach")
        XCTAssertEqual(store.currentSession?.teamName, "Senior A")
    }
}
