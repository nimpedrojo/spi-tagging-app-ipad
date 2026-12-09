import SwiftUI

struct ConfigurationView: View {
    @Environment(AppDependencies.self) private var dependencies
    @State private var draft = LocalTeamSettings()
    @State private var editingLoaded = false
    @State private var message: String?
    @State private var saved = false
    @State private var attemptedSave = false

    var body: some View {
        Form {
            Section("Equipo propio") { TextField("Nombre", text: $draft.team.teamName).frame(minHeight: 44) }
            Section("Plantilla opcional") {
                ForEach($draft.team.players) { $player in
                    VStack(alignment: .leading) {
                        TextField("Nombre del jugador", text: $player.name).frame(minHeight: 44)
                        TextField("Dorsal", text: $player.number).frame(minHeight: 44)
                        Toggle("Titular", isOn: $player.isStarter).frame(minHeight: 44)
                        if let issue = rosterIssue(player) { Text(issue).font(.footnote).foregroundStyle(.red) }
                    }
                }
                .onDelete { draft.team.players.remove(atOffsets: $0) }
                Button("Añadir jugador", systemImage: "person.badge.plus") {
                    draft.team.players.append(ConfiguredPlayer(name: "", number: "", isStarter: false))
                }
                .frame(minHeight: 44)
            }
            Section("Eventos frecuentes") {
                ForEach(LocalCatalog.events) { event in
                    Toggle(event.name, isOn: Binding(
                        get: { draft.favoriteEventCodes.contains(event.id) },
                        set: { enabled in
                            if enabled { draft.favoriteEventCodes.append(event.id) }
                            else { draft.favoriteEventCodes.removeAll { $0 == event.id } }
                        }
                    )).frame(minHeight: 44)
                }
            }
            Button("Guardar configuración") {
                attemptedSave = true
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
            .frame(minHeight: 44)
            if let message { Text(message).foregroundStyle(saved ? Color.secondary : Color.red) }
        }
        .navigationTitle("Configuración")
        .onAppear {
            guard !editingLoaded else { return }
            draft = dependencies.matches.settings
            editingLoaded = true
        }
    }

    private func rosterIssue(_ player: ConfiguredPlayer) -> String? {
        guard attemptedSave else { return nil }
        let number = player.number.trimmingCharacters(in: .whitespacesAndNewlines)
        if player.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || number.isEmpty {
            return "Completa el nombre y el dorsal."
        }
        if draft.team.players.contains(where: { $0.id != player.id && $0.number.trimmingCharacters(in: .whitespacesAndNewlines) == number }) {
            return "Este dorsal ya está en la plantilla."
        }
        return nil
    }
}
