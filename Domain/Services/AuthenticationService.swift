import Foundation

protocol AuthenticationService {
    func login(username: String, password: String) async throws -> AuthSession
}
