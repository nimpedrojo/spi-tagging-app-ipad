import Foundation
import Observation

@MainActor
@Observable
final class SessionStore {
    private let persistence: PersistenceController

    private(set) var currentSession: AuthSession?
    var hasSession: Bool { currentSession != nil }

    init(persistence: PersistenceController) {
        self.persistence = persistence
    }

    func loadSession() throws {
        currentSession = try persistence.fetchCurrentSession().map {
            AuthSession(userId: $0.userId, username: $0.username, teamName: $0.teamName)
        }
    }

    func persistSession(userId: Int, username: String, teamName: String?) throws {
        let session = try persistence.upsertSession(
            userId: userId,
            username: username,
            teamName: teamName
        )
        currentSession = AuthSession(userId: session.userId, username: session.username, teamName: session.teamName)
    }

    func persistSession(_ authSession: AuthSession) throws {
        try persistSession(
            userId: authSession.userId,
            username: authSession.username,
            teamName: authSession.teamName
        )
    }

    func clearSession() throws {
        try persistence.clearSession()
        currentSession = nil
    }
}
