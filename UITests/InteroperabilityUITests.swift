import XCTest
import UIKit

@MainActor
final class InteroperabilityUITests: XCTestCase {
    func testAdaptiveMatchEvidenceAndCancelExport() {
        continueAfterFailure = false
        let app = XCUIApplication()
        let device = XCUIDevice.shared
        let landscape = UIDevice.current.userInterfaceIdiom == .pad
        let orientation: UIDeviceOrientation = landscape ? .landscapeLeft : .portrait
        device.orientation = orientation
        defer { device.orientation = .portrait }
        app.launchEnvironment["SOCCERTAG_OFFLINE_UI_TEST"] = UUID().uuidString
        app.launchEnvironment["SOCCERTAG_F4_EVIDENCE"] = "1"
        app.launch()
        orient(orientation, app, landscape: landscape)
        shot("01-inicio", app, landscape: landscape)
        tap("Configuración", app)
        XCTAssertTrue(app.staticTexts["Plantilla opcional"].exists)
        shot("02-configuracion", app, landscape: landscape)
        back(app)
        tap("Nuevo partido", app)
        let rival = app.textFields["Equipo rival"]
        XCTAssertTrue(rival.waitForExistence(timeout: 5))
        rival.tap()
        rival.typeText("Atletico Este\n")
        shot("03-nuevo-partido", app, landscape: landscape)
        tap("Crear partido", app)
        tap("Iniciar 1T", app)
        let goal = control("capture-GOAL", app)
        XCTAssertGreaterThanOrEqual(goal.frame.width, 44)
        XCTAssertGreaterThanOrEqual(goal.frame.height, 44)
        tap("capture-GOAL", app)
        XCTAssertTrue(app.staticTexts["local-score"].exists)
        XCTAssertTrue(app.staticTexts["match-clock"].exists)
        shot("05-selector-campo", app, landscape: landscape)
        tap("Elegir zona por número", app)
        orient(landscape ? .portrait : .landscapeLeft, app, landscape: !landscape)
        XCTAssertTrue(control("Zona 5", app).exists)
        XCTAssertTrue(app.staticTexts["local-score"].exists)
        orient(orientation, app, landscape: landscape)
        tap("Zona 5", app)
        XCTAssertTrue(app.staticTexts["capture-status"].waitForExistence(timeout: 5))
        tap("capture-RECOVERY", app)
        shot("04-directo", app, landscape: landscape)
        tap("capture-SUBSTITUTION", app)
        tap("09 · Álex", app)
        shot("06-sustitucion", app, landscape: landscape)
        tap("14 · Inés", app)
        tap("Cronología y correcciones", app)
        XCTAssertTrue(control("event-sequence-1", app).exists)
        shot("07-cronologia", app, landscape: landscape)
        tap("event-sequence-1", app)
        tap("rectify-event", app)
        shot("08-editor", app, landscape: landscape)
        let teamPicker = app.descendants(matching: .any).matching(identifier: "correction-team").firstMatch
        if !teamPicker.isHittable { app.swipeUp() }
        XCTAssertTrue(teamPicker.waitForExistence(timeout: 5))
        teamPicker.tap()
        tap("Atletico Este", app)
        tap("Guardar cambios", app)
        tap("Confirmar rectificación", app)
        XCTAssertTrue(app.staticTexts["Rectificado"].waitForExistence(timeout: 5))
        back(app)
        tap("Terminar 1T", app)
        tap("Iniciar 2T", app)
        tap("Terminar 2T y cerrar", app)
        XCTAssertTrue(app.staticTexts["Partido finalizado"].waitForExistence(timeout: 5))
        shot("09-detalle", app, landscape: landscape)
        tap("export-local-match", app)
        tap("prepare-match-json", app)
        shot("10-exportacion", app, landscape: landscape)
        XCTAssertTrue(control("share-match-json", app).exists)
        tap("save-match-json", app)
        let cancel = app.descendants(matching: .any).matching(NSPredicate(
            format: "identifier == %@ OR label IN %@", "CancelButton", ["Cancel", "Cancelar"]
        )).firstMatch
        XCTAssertTrue(cancel.waitForExistence(timeout: 12), "Archivos no mostró la acción de cancelar")
        cancel.tap()
        XCTAssertTrue(control("share-match-json", app).exists)
        back(app)
        XCTAssertTrue(app.staticTexts["Partido finalizado"].exists)
        XCTAssertTrue(control("event-sequence-1", app).exists)
    }

    func testCaptureWithAccessibilityTextSize() {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
        let app = XCUIApplication()
        app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        app.launchEnvironment["SOCCERTAG_OFFLINE_UI_TEST"] = UUID().uuidString
        app.launchEnvironment["SOCCERTAG_F4_EVIDENCE"] = "1"
        app.launch()
        tap("Nuevo partido", app)
        let rival = app.textFields["Equipo rival"]
        XCTAssertTrue(rival.waitForExistence(timeout: 5))
        rival.tap()
        rival.typeText("Este\n")
        tap("Crear partido", app)
        tap("Iniciar 1T", app)
        XCTAssertGreaterThanOrEqual(control("capture-GOAL", app).frame.height, 44)
        tap("capture-GOAL", app)
        tap("Elegir zona por número", app)
        let cell = control("Zona 5", app)
        XCTAssertGreaterThanOrEqual(cell.frame.height, 44)
        XCTAssertGreaterThanOrEqual(cell.frame.width, 44)
        tap("Zona 5", app)
        XCTAssertTrue(app.staticTexts["capture-status"].waitForExistence(timeout: 5))
    }

    private func shot(_ title: String, _ app: XCUIApplication, landscape: Bool) {
        XCTAssertEqual(app.state, .runningForeground)
        let frame = app.windows.firstMatch.frame
        XCTAssertEqual(frame.width > frame.height, landscape, "\(title) \(frame)")
        // The app-level screenshot can crop in native screen axes on iPadOS.
        // The simulator is full-screen here, before presenting any system sheet.
        let screen = XCUIScreen.main.screenshot().image
        let format = UIGraphicsImageRendererFormat()
        format.scale = screen.scale
        let image = UIGraphicsImageRenderer(size: screen.size, format: format).image { _ in
            screen.draw(at: .zero)
        }
        XCTAssertEqual(image.size.width > image.size.height, landscape, title)
        guard let data = image.pngData() else { return XCTFail("No se pudo codificar \(title)") }
        let attachment = XCTAttachment(data: data, uniformTypeIdentifier: "public.png")
        attachment.name = "F4-\(landscape ? "ipad" : "iphone")-\(title)"
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func orient(_ orientation: UIDeviceOrientation, _ app: XCUIApplication, landscape: Bool) {
        XCUIDevice.shared.orientation = orientation
        let expected = NSPredicate { _, _ in
            let size = app.windows.firstMatch.frame.size
            return size.width > 0 && size.height > 0 && (size.width > size.height) == landscape
        }
        let result = XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: expected, object: nil)], timeout: 10)
        if result != .completed {
            let attachment = XCTAttachment(screenshot: app.screenshot())
            attachment.name = "Diagnóstico de orientación"
            attachment.lifetime = .keepAlways
            add(attachment)
            XCTFail("Orientación \(orientation.rawValue), ventana \(app.windows.firstMatch.frame), app \(app.frame)")
        }
    }

    private func control(_ id: String, _ app: XCUIApplication) -> XCUIElement {
        let button = app.buttons[id].firstMatch
        if !button.waitForExistence(timeout: 3) { app.swipeUp() }
        XCTAssertTrue(button.waitForExistence(timeout: 5), "No se encuentra el control \(id)")
        return button
    }

    private func tap(_ id: String, _ app: XCUIApplication) { control(id, app).tap() }

    private func back(_ app: XCUIApplication) {
        app.tapMatchBackButton()
    }
}

extension XCUIApplication {
    func tapMatchBackButton() {
        // On some devices, UIKit places this control in a toolbar outside the navigation bar.
        let nativeBack = buttons["BackButton"].firstMatch
        let target = nativeBack.exists ? nativeBack : navigationBars.buttons.firstMatch
        XCTAssertTrue(target.waitForExistence(timeout: 8), "No se encuentra el botón de volver")
        target.tap()
    }
}
