import XCTest

@MainActor
final class AutonomousMatchUITests: XCTestCase {
    func testFreshOfflineMatchRecoversAfterTerminationAndCloses() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchEnvironment["SOCCERTAG_OFFLINE_UI_TEST"] = UUID().uuidString
        app.launch()
        tap("Nuevo partido", in: app)
        let own = app.textFields["Equipo propio"]
        XCTAssertTrue(own.waitForExistence(timeout: 5))
        own.tap()
        own.typeText("Club Norte\n")
        let rival = app.textFields["Equipo rival"]
        rival.tap()
        rival.typeText("Rival Este\n")
        tap("Crear partido", in: app)
        tap("Iniciar 1T", in: app)
        XCTAssertTrue(app.buttons["Pausar reloj"].waitForExistence(timeout: 5))
        app.terminate()

        app.launch()
        tap("resume-local-match", in: app)
        XCTAssertTrue(app.staticTexts["Recuperar reloj"].waitForExistence(timeout: 5))
        tap("Conservar tiempo confirmado", in: app)
        tap("Terminar 1T", in: app)
        tap("Iniciar 2T", in: app)
        tap("Terminar 2T y cerrar", in: app)
        XCTAssertTrue(app.staticTexts["Partido finalizado"].waitForExistence(timeout: 5))
        app.terminate()

        app.launch()
        tap("Partidos finalizados", in: app)
        XCTAssertTrue(app.staticTexts["Club Norte · Rival Este"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["resume-local-match"].exists)
    }

    private func tap(_ title: String, in app: XCUIApplication) {
        let button = app.buttons[title].firstMatch
        guard button.waitForExistence(timeout: 8) else {
            let screenshot = XCTAttachment(screenshot: app.screenshot())
            screenshot.lifetime = .keepAlways
            add(screenshot)
            return XCTFail("Missing control: \(title)")
        }
        button.tap()
    }
}
