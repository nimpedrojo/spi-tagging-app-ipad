import XCTest

@MainActor
final class AutonomousMatchUITests: XCTestCase {
    func testCaptureAndUndoReopenThenCorrectClosedMatch() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchEnvironment["SOCCERTAG_OFFLINE_UI_TEST"] = UUID().uuidString
        app.launch()
        tap("Nuevo partido", in: app)
        let own = app.textFields["Equipo propio"]
        XCTAssertTrue(own.waitForExistence(timeout: 5))
        own.tap()
        own.typeText("Norte\n")
        let rival = app.textFields["Equipo rival"]
        rival.tap()
        rival.typeText("Este\n")
        tap("Crear partido", in: app)
        tap("Iniciar 1T", in: app)
        tap("capture-GOAL", in: app)
        tap("Cancelar", in: app)
        XCTAssertFalse(app.buttons["undo-local-event"].exists)
        tap("capture-GOAL", in: app)
        tap("Elegir zona por número", in: app)
        tap("Zona 5", in: app)
        XCTAssertTrue(app.staticTexts["capture-status"].waitForExistence(timeout: 5))
        tap("capture-RECOVERY", in: app)
        tap("undo-local-event", in: app)
        XCUIDevice.shared.press(.home)
        app.activate()
        XCTAssertTrue(app.staticTexts["capture-status"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.staticTexts["capture-status"].label, "Evento anulado")
        app.terminate()

        app.launch()
        tap("resume-local-match", in: app)
        tap("Conservar tiempo confirmado", in: app)
        tap("Terminar 1T", in: app)
        tap("Iniciar 2T", in: app)
        tap("Terminar 2T y cerrar", in: app)
        XCTAssertTrue(app.staticTexts["Partido finalizado"].waitForExistence(timeout: 8))
        tap("event-sequence-1", in: app)
        let notes = app.descendants(matching: .any).matching(identifier: "event-notes").firstMatch
        if !notes.waitForExistence(timeout: 3) { app.swipeUp() }
        XCTAssertTrue(notes.waitForExistence(timeout: 5))
        notes.tap()
        notes.typeText("Nota de control")
        tap("Guardar cambios", in: app)
        if !app.staticTexts["Nota de control"].waitForExistence(timeout: 3) { app.swipeUp() }
        XCTAssertTrue(app.staticTexts["Nota de control"].waitForExistence(timeout: 5))
        if !app.staticTexts["Anulado"].exists { app.swipeUp() }
        XCTAssertTrue(app.staticTexts["Anulado"].exists)
    }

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
        if !button.waitForExistence(timeout: 3) { app.swipeUp() }
        guard button.waitForExistence(timeout: 8) else {
            let screenshot = XCTAttachment(screenshot: app.screenshot())
            screenshot.lifetime = .keepAlways
            add(screenshot)
            return XCTFail("Missing control: \(title)")
        }
        button.tap()
    }
}
