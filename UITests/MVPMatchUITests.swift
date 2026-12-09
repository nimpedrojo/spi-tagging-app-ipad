import XCTest
import UIKit

@MainActor
final class MVPMatchUITests: XCTestCase {
    func testFreshVisitorMatchAcrossBothPeriodsAndSaveToFiles() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        let session = UUID().uuidString
        app.launchEnvironment["SOCCERTAG_OFFLINE_UI_TEST"] = session
        let landscape = UIDevice.current.userInterfaceIdiom == .pad
        #if !targetEnvironment(simulator)
        UIDevice.current.isBatteryMonitoringEnabled = true
        recordDeviceConditions("initial")
        defer {
            recordDeviceConditions("final")
            UIDevice.current.isBatteryMonitoringEnabled = false
        }
        #endif
        XCUIDevice.shared.orientation = landscape ? .landscapeLeft : .portrait
        defer { XCUIDevice.shared.orientation = .portrait }
        app.launch()
        let marker = XCTAttachment(string: session)
        marker.name = "F5-isolated-session"
        marker.lifetime = .keepAlways
        add(marker)

        tap("Configuración", app)
        enter("Club Norte de la Sierra y del Rio", into: app.textFields["Nombre"], app)
        addPlayer("Alex", shirt: "09", index: 0, starter: true, app: app)
        addPlayer("Mar", shirt: "06", index: 1, starter: true, app: app)
        addPlayer("Ines", shirt: "14", index: 2, starter: false, app: app)
        tap("Guardar configuración", app, scroll: true)
        XCTAssertTrue(app.staticTexts["Configuración guardada"].waitForExistence(timeout: 5))
        back(app)
        tap("Nuevo partido", app)
        enter("Atletico Este del Valle y de la Costa", into: app.textFields["Equipo rival"], app)
        let side = app.buttons.matching(NSPredicate(format: "identifier == %@ OR label BEGINSWITH %@", "own-side-picker", "Lado propio")).firstMatch
        XCTAssertTrue(side.waitForExistence(timeout: 5))
        side.tap()
        tap("Visitante", app)
        tap("Crear partido", app)
        tap("Iniciar 1T", app)
        tap("Pausar reloj", app)
        tap("capture-GOAL", app)
        XCTAssertTrue(app.staticTexts["match-clock"].exists)
        XCTAssertTrue(app.staticTexts["local-score"].exists)
        let surface = element("pitch-touch-surface", app)
        XCTAssertTrue(surface.waitForExistence(timeout: 5))
        surface.coordinate(withNormalizedOffset: .init(dx: 0.69, dy: 0.51)).tap()
        assertScore("Marcador 0 a 1", app)
        tap("Rival", app)
        XCTAssertTrue(element("Rival", app).isSelected)
        tap("capture-RECOVERY", app)
        XCTAssertTrue(element("Propio", app).isSelected)
        numericCapture("SHOT_ON", app)
        numericCapture("SHOT_OFF", app)
        tap("capture-TURNOVER", app)
        tap("capture-SUBSTITUTION", app)
        tap("09 · Alex", app)
        tap("14 · Ines", app)

        tap("Más eventos", app, scroll: true)
        tap("capture-YELLOW_CARD", app, scroll: true)
        tap("undo-local-event", app)
        tap("capture-SAVE", app, scroll: true)
        numericCapture("FOUL", app)
        numericCapture("CORNER", app)
        tap("capture-PENALTY", app, scroll: true)
        tap("capture-RED_CARD", app, scroll: true)
        tap("capture-OBSERVATION", app, scroll: true)
        tap("Equipo", app)
        tap("General", app)
        let observation = app.descendants(matching: .any).matching(identifier: "Texto de la observación").firstMatch
        enter("Presion tras perdida", into: observation, app, dismissKeyboard: false)
        tap("Guardar observación", app, scroll: true)

        tap("Cronología y correcciones", app, scroll: true)
        tap("event-sequence-11", app, scroll: true)
        tap("penalty-outcome", app, scroll: true)
        tap("Marcado", app)
        tap("penalty-companion", app, scroll: true)
        let goal = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "#1 · Gol")).firstMatch
        XCTAssertTrue(goal.waitForExistence(timeout: 5))
        goal.tap()
        tap("Guardar cambios", app)
        tap("event-sequence-12", app, scroll: true)
        tap("player-picker-Jugador", app, scroll: true)
        tap("06 · Mar", app)
        tap("Guardar cambios", app)
        // Rectify the mandatory point of the original foul without creating another event.
        tap("event-sequence-9", app, scroll: true)
        tap("rectify-event", app)
        tap("Elegir zona por número", app, scroll: true)
        tap("Zona 11", app, scroll: true)
        tap("Guardar cambios", app)
        tap("Confirmar rectificación", app)
        back(app)

        tap("Reanudar reloj", app, scroll: true, down: false)
        let pause = app.buttons["Pausar reloj"]
        if !pause.waitForExistence(timeout: 3) { tap("Reanudar reloj", app, scroll: true, down: false) }
        XCTAssertTrue(pause.waitForExistence(timeout: 5), "El reloj debe quedar en marcha antes de terminar el proceso")
        XCUIDevice.shared.press(.home)
        app.activate()
        app.terminate()
        app.launch()
        tap("resume-local-match", app)
        tap("Conservar tiempo confirmado", app)
        assertScore("Marcador 0 a 1", app)
        tap("Terminar 1T", app)
        XCTAssertFalse(app.buttons["capture-GOAL"].exists)
        tap("Iniciar 2T", app)
        tap("capture-SUBSTITUTION", app)
        tap("14 · Ines", app)
        XCTAssertFalse(app.buttons["06 · Mar"].exists)
        tap("09 · Alex", app)
        tap("capture-GOAL", app)
        XCTAssertTrue(app.staticTexts["Ataque propio hacia la izquierda"].exists)
        tap("Cancelar", app)
        tap("Terminar 2T y cerrar", app, scroll: true, down: false)
        XCTAssertTrue(app.staticTexts["Partido finalizado"].waitForExistence(timeout: 5))
        assertScore("Marcador 0 a 1", app)
        app.terminate()
        app.launch()
        tap("Partidos finalizados", app)
        let history = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Atletico Este del Valle")).firstMatch
        XCTAssertTrue(history.waitForExistence(timeout: 5))
        history.tap()
        assertScore("Marcador 0 a 1", app)
        tap("export-local-match", app)
        tap("prepare-match-json", app)
        tap("save-match-json", app)
        saveLocally(app: app)
        XCTAssertTrue(element("share-match-json", app).waitForExistence(timeout: 10))
        app.terminate()
    }

    private func addPlayer(_ name: String, shirt: String, index: Int, starter: Bool, app: XCUIApplication) {
        tap("Añadir jugador", app, scroll: true)
        enter(name, into: app.textFields.matching(identifier: "Nombre del jugador").element(boundBy: index), app)
        enter(shirt, into: app.textFields.matching(identifier: "Dorsal").element(boundBy: index), app)
        if starter {
            let toggle = app.switches.matching(identifier: "Titular").element(boundBy: index)
            reveal(toggle, app)
            toggle.coordinate(withNormalizedOffset: .init(dx: 0.96, dy: 0.5)).tap()
            XCTAssertEqual(toggle.value as? String, "1")
        }
    }

    private func numericCapture(_ code: String, _ app: XCUIApplication) {
        tap("capture-\(code)", app, scroll: true)
        tap("Elegir zona por número", app, scroll: true)
        tap("Zona 5", app, scroll: true)
    }

    private func element(_ id: String, _ app: XCUIApplication) -> XCUIElement {
        let button = app.buttons[id].firstMatch
        if button.exists { return button }
        let picker = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", id + ", ")).firstMatch
        return picker.exists ? picker : app.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    private func reveal(_ target: XCUIElement, _ app: XCUIApplication, down: Bool = true) {
        for _ in 0..<6 where !target.isHittable {
            if down { app.swipeUp() } else { app.swipeDown() }
        }
    }

    private func tap(_ id: String, _ app: XCUIApplication, scroll: Bool = false, down: Bool = true) {
        let target = element(id, app)
        if scroll { reveal(target, app, down: down) }
        XCTAssertTrue(target.waitForExistence(timeout: 8), "Control ausente: \(id)")
        target.tap()
    }

    private func enter(_ value: String, into target: XCUIElement, _ app: XCUIApplication, dismissKeyboard: Bool = true) {
        reveal(target, app)
        XCTAssertTrue(target.waitForExistence(timeout: 5))
        target.tap()
        target.typeText(value + (dismissKeyboard ? "\n" : ""))
    }

    private func back(_ app: XCUIApplication) { app.tapMatchBackButton() }

    private func assertScore(_ label: String, _ app: XCUIApplication) {
        let score = app.staticTexts.matching(NSPredicate(format: "identifier == %@ AND label == %@", "local-score", label)).firstMatch
        XCTAssertTrue(score.waitForExistence(timeout: 8), "Marcador esperado: \(label)")
    }

    private func saveLocally(app: XCUIApplication) {
        let provider = "DOC.browsingRoot Source: com.apple.FileProvider.LocalStorage"
        let local = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH %@", provider)).firstMatch
        if !local.waitForExistence(timeout: 4) {
            let locations = ["On My iPad", "On My iPhone", "En mi iPad", "En mi iPhone"]
            let sidebarIDs = locations.map { "DOC.sidebar.item.\($0)" }
            let sidebarPlace = app.cells.matching(NSPredicate(format: "identifier IN %@", sidebarIDs)).firstMatch
            if sidebarPlace.exists {
                sidebarPlace.tap()
            } else {
                let browse = app.buttons.matching(NSPredicate(format: "identifier == %@ OR label IN %@", "BackButton", ["Browse", "Explorar"])).firstMatch
                if browse.exists { browse.tap() }
                let place = app.descendants(matching: .any).matching(NSPredicate(format: "label IN %@", locations)).firstMatch
                XCTAssertTrue(place.waitForExistence(timeout: 8), "No se encontró el proveedor local")
                place.tap()
            }
        }
        XCTAssertTrue(local.waitForExistence(timeout: 8), "Archivos no está en un proveedor local")
        let save = app.buttons.matching(NSPredicate(format: "identifier == %@ OR label IN %@", "DOCPicker.actionButton", ["Save", "Guardar"])).firstMatch
        XCTAssertTrue(save.waitForExistence(timeout: 8), "Guardar en Archivos no está disponible")
        save.tap()
    }

    #if !targetEnvironment(simulator)
    private func recordDeviceConditions(_ phase: String) {
        let device = UIDevice.current
        let reading = "batteryLevel=\(device.batteryLevel) batteryState=\(device.batteryState.rawValue) thermalState=\(ProcessInfo.processInfo.thermalState.rawValue)"
        print("F5_IPAD_CONDITIONS \(phase) \(reading)")
        let attachment = XCTAttachment(string: reading)
        attachment.name = "F5-device-conditions-\(phase)"
        attachment.lifetime = .keepAlways
        add(attachment)
    }
    #endif
}
