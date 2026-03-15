import Foundation

struct LiveAPIClient: APIClient {
    private let configuration: AppConfiguration
    private let httpClient: HTTPClient
    private let decoder: JSONDecoder
    private let encoder: JSONEncoder

    init(
        configuration: AppConfiguration,
        httpClient: HTTPClient,
        decoder: JSONDecoder = JSONDecoder(),
        encoder: JSONEncoder = JSONEncoder()
    ) {
        self.configuration = configuration
        self.httpClient = httpClient
        self.decoder = decoder
        self.encoder = encoder
    }

    func login(username: String, password: String) async throws -> LoginResponseDTO {
        let body = try encoder.encode(LoginRequestDTO(username: username, password: password))
        return try await perform(
            HTTPRequestData(
                path: "/api/login",
                method: .post,
                headers: ["Content-Type": "application/json"],
                body: body
            ),
            as: LoginResponseDTO.self
        )
    }

    func register(username: String, password: String, teamName: String?) async throws -> RegisterResponseDTO {
        let body = try encoder.encode(
            RegisterRequestDTO(
                username: username,
                password: password,
                teamName: teamName
            )
        )
        return try await perform(
            HTTPRequestData(
                path: "/api/register",
                method: .post,
                headers: ["Content-Type": "application/json"],
                body: body
            ),
            as: RegisterResponseDTO.self
        )
    }

    func fetchEventTypes() async throws -> [CatalogItemDTO] {
        try await perform(
            HTTPRequestData(
                path: "/catalog/event-types",
                method: .get,
                headers: [:],
                body: nil
            ),
            as: [CatalogItemDTO].self
        )
    }

    func fetchZones() async throws -> [CatalogItemDTO] {
        try await perform(
            HTTPRequestData(
                path: "/catalog/zones",
                method: .get,
                headers: [:],
                body: nil
            ),
            as: [CatalogItemDTO].self
        )
    }

    func saveUserTeam(_ requestDTO: SaveUserTeamRequestDTO) async throws -> BasicOKResponseDTO {
        let body = try encoder.encode(requestDTO)
        return try await perform(
            HTTPRequestData(
                path: "/api/user/team",
                method: .post,
                headers: ["Content-Type": "application/json"],
                body: body
            ),
            as: BasicOKResponseDTO.self
        )
    }

    func createMatch(_ request: CreateMatchRequestDTO) async throws -> CreateMatchResponseDTO {
        let body = try encoder.encode(request)
        return try await perform(
            HTTPRequestData(
                path: "/api/matches",
                method: .post,
                headers: ["Content-Type": "application/json"],
                body: body
            ),
            as: CreateMatchResponseDTO.self
        )
    }

    func registerEvent(_ request: RegisterEventRequestDTO) async throws -> BasicOKResponseDTO {
        let body = try encoder.encode(request)
        return try await perform(
            HTTPRequestData(
                path: "/api/events",
                method: .post,
                headers: ["Content-Type": "application/json"],
                body: body
            ),
            as: BasicOKResponseDTO.self
        )
    }

    func undoLastEvent(matchId: String) async throws -> BasicOKResponseDTO {
        let encodedMatchID = matchId.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? matchId
        return try await perform(
            HTTPRequestData(
                path: "/api/events/last?matchId=\(encodedMatchID)",
                method: .delete,
                headers: [:],
                body: nil
            ),
            as: BasicOKResponseDTO.self
        )
    }

    func exportMatch(matchId: String) async throws -> MatchExportResponseDTO {
        let encodedMatchID = matchId.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? matchId
        return try await perform(
            HTTPRequestData(
                path: "/api/matches/\(encodedMatchID)/export",
                method: .get,
                headers: [:],
                body: nil
            ),
            as: MatchExportResponseDTO.self
        )
    }

    func listMatches() async throws -> [MatchSummaryDTO] {
        try await perform(
            HTTPRequestData(
                path: "/api/matches",
                method: .get,
                headers: [:],
                body: nil
            ),
            as: [MatchSummaryDTO].self
        )
    }

    func perform<T: Decodable>(_ requestData: HTTPRequestData, as type: T.Type) async throws -> T {
        guard let url = URL(string: requestData.path, relativeTo: configuration.baseURL) else {
            throw APIError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = requestData.method.rawValue
        request.httpBody = requestData.body
        requestData.headers.forEach { key, value in
            request.setValue(value, forHTTPHeaderField: key)
        }

        let (data, response) = try await httpClient.send(request: request)

        guard (200 ... 299).contains(response.statusCode) else {
            let backendMessage = try? decoder.decode(BackendErrorDTO.self, from: data).error
            let fallbackMessage = String(data: data, encoding: .utf8)
            let message = backendMessage ?? fallbackMessage

            if (400 ... 499).contains(response.statusCode) {
                throw APIError.validation(message: message)
            }

            throw APIError.server(statusCode: response.statusCode, message: message)
        }

        do {
            return try decoder.decode(type, from: data)
        } catch {
            throw APIError.decoding
        }
    }
}
