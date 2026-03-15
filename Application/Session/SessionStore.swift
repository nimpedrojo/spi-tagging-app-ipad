import Foundation
import Observation

@MainActor
@Observable
final class SessionStore {
    private let persistence: PersistenceController

    private(set) var currentSession: StoredSession?
    var hasSession: Bool { currentSession != nil }

    init(persistence: PersistenceController) {
        self.persistence = persistence
    }

    func loadSession() async {
        currentSession = persistence.fetchCurrentSession()
    }

    func persistSession(userId: Int, username: String, teamName: String?) async {
        let session = persistence.upsertSession(
            userId: userId,
            username: username,
            teamName: teamName
        )
        currentSession = session
    }

    func persistSession(_ authSession: AuthSession) async {
        await persistSession(
            userId: authSession.userId,
            username: authSession.username,
            teamName: authSession.teamName
        )
    }

    func clearSession() async {
        persistence.clearSession()
        currentSession = nil
    }
}
