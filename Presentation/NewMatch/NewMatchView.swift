import SwiftUI

struct NewMatchView: View {
    @Environment(AppDependencies.self) private var dependencies
    @State private var own = ""
    @State private var rival = ""
    @State private var side = LocalMatchState.Side.home
    @State private var direction = LocalMatchState.Direction.right
    @State private var created: UUID?
    @State private var error: String?

    var body: some View {
        Form {
            if let open = dependencies.matches.current, open.id != created {
                NavigationLink("Reanudar partido", value: open.id)
            } else {
                Section("Equipos") {
                    TextField("Equipo propio", text: $own).frame(minHeight: 44)
                    TextField("Equipo rival", text: $rival).frame(minHeight: 44)
                    Picker("Lado propio", selection: $side) {
                        Text("Local").tag(LocalMatchState.Side.home)
                        Text("Visitante").tag(LocalMatchState.Side.away)
                    }
                    .accessibilityIdentifier("own-side-picker")
                    .frame(minHeight: 44)
                    Picker("Ataque inicial", selection: $direction) {
                        ForEach(LocalMatchState.Direction.allCases, id: \.self) {
                            Label($0.label, systemImage: $0 == .left ? "arrow.left" : "arrow.right").tag($0)
                        }
                    }
                    .frame(minHeight: 44)
                }
                .frame(minHeight: 44)
                Button("Crear partido") {
                    do {
                        created = try dependencies.matches.create(own: own, rival: rival, side: side, direction: direction)
                        error = nil
                    } catch { self.error = error.localizedDescription }
                }
            }
            if let error { Text(error).foregroundStyle(.red) }
        }
        .navigationTitle("Nuevo partido")
        .navigationDestination(item: $created) { LiveMatchView(matchID: $0) }
        .onAppear {
            if own.isEmpty { own = dependencies.matches.settings.team.teamName }
        }
    }
}
