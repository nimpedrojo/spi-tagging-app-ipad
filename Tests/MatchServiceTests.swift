import XCTest
@testable import SoccerTagiPad

final class MatchServiceTests: XCTestCase {
    func testCreateMatchUsesDocumentedEndpointAndDecodesMatchID() async throws {
        let mockHTTP = MockHTTPClient(nextData: #"{"matchId":"match-123"}"#.data(using: .utf8)!)
        let apiClient = LiveAPIClient(configuration: .default, httpClient: mockHTTP)
        let service = LiveMatchService(apiClient: apiClient)

        let result = try await service.createMatch(
            CreateMatchInput(
                home: "Home",
                away: "Away",
                playsAs: "home",
                seasonId: nil,
                date: nil,
                venue: nil,
                round: nil,
                teamId: nil,
                opponentName: nil,
                lineup: []
            )
        )

        XCTAssertEqual(result.matchId, "match-123")
        XCTAssertEqual(mockHTTP.lastRequest?.url?.path, "/api/matches")
        XCTAssertEqual(mockHTTP.lastRequest?.httpMethod, "POST")

        let requestBody = try XCTUnwrap(mockHTTP.lastRequest?.httpBody)
        let sentDTO = try JSONDecoder().decode(CreateMatchRequestBodyAssertionDTO.self, from: requestBody)
        XCTAssertEqual(sentDTO.home, "Home")
        XCTAssertEqual(sentDTO.away, "Away")
        XCTAssertEqual(sentDTO.playsAs, "home")
    }

    func testRegisterEventUsesDocumentedEndpoint() async throws {
        let mockHTTP = MockHTTPClient(nextData: #"{"ok":true}"#.data(using: .utf8)!)
        let apiClient = LiveAPIClient(configuration: .default, httpClient: mockHTTP)
        let service = LiveMatchService(apiClient: apiClient)

        try await service.registerEvent(
            MatchEventInput(
                matchId: "match-1",
                period: "1T",
                tMatchMs: 123456,
                selections: [
                    "evento": ["Gol"],
                    "equipo": ["Equipo propio"]
                ],
                notes: nil
            )
        )

        XCTAssertEqual(mockHTTP.lastRequest?.url?.path, "/api/events")
        XCTAssertEqual(mockHTTP.lastRequest?.httpMethod, "POST")

        let requestBody = try XCTUnwrap(mockHTTP.lastRequest?.httpBody)
        let sentDTO = try JSONDecoder().decode(RegisterEventRequestBodyAssertionDTO.self, from: requestBody)
        XCTAssertEqual(sentDTO.matchId, "match-1")
        XCTAssertEqual(sentDTO.period, "1T")
        XCTAssertEqual(sentDTO.tMatchMs, 123456)
        XCTAssertEqual(sentDTO.selections["evento"], ["Gol"])
        XCTAssertEqual(sentDTO.selections["equipo"], ["Equipo propio"])
    }

    func testUndoLastEventUsesDocumentedEndpoint() async throws {
        let mockHTTP = MockHTTPClient(nextData: #"{"ok":true}"#.data(using: .utf8)!)
        let apiClient = LiveAPIClient(configuration: .default, httpClient: mockHTTP)
        let service = LiveMatchService(apiClient: apiClient)

        try await service.undoLastEvent(matchId: "match-1")

        XCTAssertEqual(mockHTTP.lastRequest?.url?.path, "/api/events/last")
        XCTAssertEqual(mockHTTP.lastRequest?.url?.query, "matchId=match-1")
        XCTAssertEqual(mockHTTP.lastRequest?.httpMethod, "DELETE")
    }

    func testExportMatchUsesDocumentedEndpointAndMapsBundle() async throws {
        let json = """
        {
          "meta": {
            "matchId": "match-1",
            "createdAt": "2026-03-15T10:00:00Z",
            "teams": { "home": "Home", "away": "Away" },
            "playsAs": "home",
            "score": { "home": 1, "away": 0 },
            "configVersion": 1
          },
          "lineup": {
            "ownTeam": {
              "starting": ["1", "9"],
              "bench": ["14"]
            }
          },
          "events": [
            {
              "matchId": "match-1",
              "period": "1T",
              "tMatchMs": 123456,
              "tWall": "2026-03-15T10:10:00Z",
              "selections": {
                "evento": ["Gol"],
                "equipo": ["Equipo propio"]
              },
              "notes": "opcional"
            }
          ]
        }
        """

        let mockHTTP = MockHTTPClient(nextData: Data(json.utf8))
        let apiClient = LiveAPIClient(configuration: .default, httpClient: mockHTTP)
        let service = LiveMatchService(apiClient: apiClient)

        let bundle = try await service.exportMatch(matchId: "match-1")

        XCTAssertEqual(bundle.meta.matchId, "match-1")
        XCTAssertEqual(bundle.meta.score.home, 1)
        XCTAssertEqual(bundle.lineup.ownTeam.starting, ["1", "9"])
        XCTAssertEqual(bundle.events.count, 1)
        XCTAssertEqual(mockHTTP.lastRequest?.url?.path, "/api/matches/match-1/export")
        XCTAssertEqual(mockHTTP.lastRequest?.httpMethod, "GET")
    }
}

private struct CreateMatchRequestBodyAssertionDTO: Decodable {
    let home: String
    let away: String
    let playsAs: String?
}

private struct RegisterEventRequestBodyAssertionDTO: Decodable {
    let matchId: String
    let period: String
    let tMatchMs: Int
    let selections: [String: [String]]
}
