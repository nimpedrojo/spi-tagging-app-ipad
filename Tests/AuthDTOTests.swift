import XCTest
@testable import SoccerTagiPad

final class AuthDTOTests: XCTestCase {
    func testDecodeLoginResponseDocumentedContract() throws {
        let json = """
        {
          "userId": 7,
          "username": "coach",
          "teamName": "SoccerTag FC",
          "teamConfig": {
            "teamName": "SoccerTag FC",
            "players": []
          }
        }
        """.data(using: .utf8)!

        let dto = try JSONDecoder().decode(LoginResponseDTO.self, from: json)

        XCTAssertEqual(dto.userId, 7)
        XCTAssertEqual(dto.username, "coach")
        XCTAssertEqual(dto.teamName, "SoccerTag FC")
        XCTAssertEqual(dto.teamConfig?.teamName, "SoccerTag FC")
        XCTAssertEqual(dto.teamConfig?.players.count, 0)
    }
}
