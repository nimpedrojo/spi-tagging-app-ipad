import SwiftUI

struct ConfigurationView: View {
    @Environment(AppDependencies.self) private var dependencies
    @State private var draft = LocalTeamSettings()
    @State private var editingLoaded = false
    @State private var message: String?
    @State private var saved = false

    var body: some View {
        Form {
            Section("Equipo propio") { TextField("Nombre", text: $draft.team.teamName) }
            Section("Plantilla opcional") {
                ForEach($draft.team.players) { $player in
                    VStack(alignment: .leading) {
                        TextField("Nombre del jugador", text: $player.name)
                        TextField("Dorsal", text: $player.number)
                        Toggle("Titular", isOn: $player.isStarter)
                    }
                }
                .onDelete { draft.team.players.remove(atOffsets: $0) }
                Button("Añadir jugador") { draft.team.players.append(ConfiguredPlayer(name: "", number: "", isStarter: false)) }
            }
            Section("Eventos frecuentes") {
                ForEach(LocalCatalog.events) { event in
                    Toggle(event.name, isOn: Binding(
                        get: { draft.favoriteEventCodes.contains(event.id) },
                        set: { enabled in
                            if enabled { draft.favoriteEventCodes.append(event.id) }
                            else { draft.favoriteEventCodes.removeAll { $0 == event.id } }
                        }
                    ))
                }
            }
            Button("Guardar configuración") {
                do {
                    try dependencies.matches.saveSettings(draft)
                    draft = dependencies.matches.settings
                    saved = true
                    message = "Configuración guardada"
                } catch {
                    saved = false
                    message = error.localizedDescription
                }
            }
            if let message { Text(message).foregroundStyle(saved ? Color.secondary : Color.red) }
        }
        .navigationTitle("Configuración")
        .onAppear {
            guard !editingLoaded else { return }
            draft = dependencies.matches.settings
            editingLoaded = true
        }
    }
}
