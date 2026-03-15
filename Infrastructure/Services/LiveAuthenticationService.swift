import Foundation

struct LiveAuthenticationService: AuthenticationService {
    private let apiClient: APIClient

    init(apiClient: APIClient) {
        self.apiClient = apiClient
    }

    func login(username: String, password: String) async throws -> AuthSession {
        let dto = try await apiClient.login(username: username, password: password)
        return dto.toDomain()
    }
}
