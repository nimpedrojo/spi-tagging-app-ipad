import SwiftUI

@main
struct SoccerTagiPadApp: App {
    @State private var dependencies: AppDependencies?
    @State private var storeError: String?

    var body: some Scene {
        WindowGroup {
            if let dependencies {
                RootView()
                    .environment(dependencies)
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
        let opened: AppDependencies
        do {
            opened = try AppDependencies.bootstrap()
        } catch PersistenceController.StoreError.cannotRestoreStore(let backup) {
            storeError = "No se pudo restaurar el almacén. Pide soporte para recuperar la copia conservada en \(backup.lastPathComponent)."
            return
        } catch {
            storeError = "No se pudo abrir el almacén. La app conserva los archivos existentes. Vuelve a intentarlo o pide soporte para recuperarlos."
            return
        }
        do {
            try opened.sessionStore.loadSession()
            try opened.activeMatchStore.load()
            opened.teamConfigurationStore.load()
            dependencies = opened
            storeError = nil
        } catch {
            storeError = "No se pudieron leer la sesión y el partido guardados. Vuelve a intentarlo o pide soporte."
        }
    }
}
