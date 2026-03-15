import SwiftUI

struct AccessView: View {
    @Environment(AppDependencies.self) private var dependencies
    @State private var username = ""
    @State private var password = ""
    @State private var errorMessage: String?
    @State private var isLoading = false

    var body: some View {
        Form {
            Section("Acceso") {
                TextField("Usuario", text: $username)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()

                SecureField("Password", text: $password)

                Button(isLoading ? "Entrando..." : "Iniciar sesion") {
                    Task { await login() }
                }
                .disabled(isLoading || username.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || password.isEmpty)

                if let errorMessage {
                    Text(errorMessage)
                        .foregroundStyle(.red)
                }
            }

            Section("Backend") {
                Text("Usa `POST /api/login`, contrato documentado y verificable.")
                Text("No hay sesion con token documentada; la app persiste solo los datos basicos devueltos por login.")
            }
        }
        .navigationTitle("SoccerTag")
    }

    @MainActor
    private func login() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            let dto = try await dependencies.apiClient.login(
                username: username.trimmingCharacters(in: .whitespacesAndNewlines),
                password: password
            )
            let session = dto.toDomain()
            dependencies.teamConfigurationStore.replaceFromLogin(
                teamName: dto.teamName,
                teamConfig: dto.teamConfig
            )
            await dependencies.sessionStore.persistSession(session)
        } catch let error as APIError {
            errorMessage = error.displayMessage
        } catch {
            errorMessage = "Error no controlado"
        }
    }
}
