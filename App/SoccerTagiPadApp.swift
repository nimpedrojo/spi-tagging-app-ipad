import SwiftUI

@main
struct SoccerTagiPadApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @State private var dependencies: AppDependencies?
    @State private var checkpointError = false
    @State private var storeError: String?

    var body: some Scene {
        WindowGroup {
            if let dependencies {
                RootView()
                    .environment(dependencies)
                    .onChange(of: scenePhase) { _, phase in
                        guard phase == .background else { return }
                        do { try dependencies.matches.checkpoint() } catch { checkpointError = true }
                    }
                    .alert("No se pudo guardar el reloj", isPresented: $checkpointError) {
                        Button("Aceptar", role: .cancel) {}
                    } message: {
                        Text("El último checkpoint confirmado sigue guardado.")
                    }
            } else if let storeError {
                ContentUnavailableView {
                    Label("Almacenamiento no disponible", systemImage: "externaldrive.badge.exclamationmark")
                } description: {
                    Text(storeError)
                } actions: {
                    Button("Reintentar") { openStore() }
                }
            } else {
                ProgressView("Abriendo almacenamiento…")
                    .task { openStore() }
            }
        }
    }

    private func openStore() {
        guard dependencies == nil else { return }
        do {
            dependencies = try bootstrap()
            storeError = nil
        } catch PersistenceController.StoreError.cannotRestoreStore(let backup) {
            storeError = "No se pudo restaurar el almacén. Pide soporte para recuperar la copia conservada en \(backup.lastPathComponent)."
            return
        } catch {
            storeError = "No se pudo abrir el almacén. La app conserva los archivos existentes. Vuelve a intentarlo o pide soporte para recuperarlos."
            return
        }
    }

    private func bootstrap() throws -> AppDependencies {
        #if DEBUG
        #if targetEnvironment(simulator)
        let isValidationTarget = true
        #else
        let isValidationTarget = Bundle.main.bundleIdentifier == "com.nimpedrojo.SoccerTagiPad.F3Validation"
        #endif
        if isValidationTarget,
           let value = ProcessInfo.processInfo.environment["SOCCERTAG_OFFLINE_UI_TEST"], let id = UUID(uuidString: value),
           let defaults = UserDefaults(suiteName: "SoccerTagUITests.\(id.uuidString)") {
            URLProtocol.registerClass(OfflineTestProtocol.self)
            let directory = FileManager.default.temporaryDirectory.appending(path: "SoccerTagUITests-\(id.uuidString)", directoryHint: .isDirectory)
            let dependencies = try AppDependencies.bootstrap(directory: directory, defaults: defaults)
            #if targetEnvironment(simulator)
            if ProcessInfo.processInfo.environment["SOCCERTAG_F4_EVIDENCE"] == "1",
               dependencies.matches.settings.ownTeamProfileId == nil {
                try dependencies.matches.saveSettings(.init(team: .init(teamName: "Club Norte", players: [
                    .init(name: "Álex", number: "09", isStarter: true), .init(name: "Mar", number: "06", isStarter: true),
                    .init(name: "Inés", number: "14", isStarter: false), .init(name: "Luz", number: "21", isStarter: false)
                ])))
            }
            #endif
            return dependencies
        }
        #endif
        return try AppDependencies.bootstrap()
    }
}

#if DEBUG
private final class OfflineTestProtocol: URLProtocol, @unchecked Sendable {
    override class func canInit(with request: URLRequest) -> Bool {
        request.url?.scheme == "http" || request.url?.scheme == "https"
    }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func startLoading() { fatalError("An autonomous UI test attempted HTTP") }
    override func stopLoading() {}
}
#endif
