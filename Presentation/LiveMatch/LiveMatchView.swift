import SwiftUI

struct LiveMatchView: View {
    @Environment(AppDependencies.self) private var dependencies
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    let matchID: String

    @State private var viewModel: LiveMatchViewModel?

    var body: some View {
        Group {
            if let viewModel {
                GeometryReader { proxy in
                    Group {
                        if proxy.size.width > proxy.size.height {
                            HStack(spacing: 12) {
                                recentEventsPanel(viewModel: viewModel)
                                    .frame(maxWidth: .infinity)
                                centerPanel(viewModel: viewModel)
                                    .frame(maxWidth: .infinity)
                                selectionPanel(viewModel: viewModel)
                                    .frame(maxWidth: .infinity)
                            }
                        } else {
                            ScrollView {
                                VStack(spacing: 16) {
                                    recentEventsPanel(viewModel: viewModel)
                                    centerPanel(viewModel: viewModel)
                                    selectionPanel(viewModel: viewModel)
                                }
                            }
                        }
                    }
                    .padding()
                }
                .navigationTitle("Partido en vivo")
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Finalizar") {
                            viewModel.finishMatch()
                            dismiss()
                        }
                    }
                }
                .task {
                    await viewModel.load()
                }
                .onChange(of: scenePhase) { _, newPhase in
                    if newPhase == .active {
                        Task {
                            await viewModel.retryPendingEvents()
                        }
                    }
                }
                .onDisappear {
                    viewModel.stopTimer()
                }
            } else {
                ProgressView()
                    .task {
                        viewModel = LiveMatchViewModel(
                            matchID: matchID,
                            matchService: dependencies.matchService,
                            catalogService: dependencies.catalogService,
                            activeMatchStore: dependencies.activeMatchStore,
                            pendingEventStore: dependencies.pendingEventStore,
                            teamConfigurationStore: dependencies.teamConfigurationStore
                        )
                    }
            }
        }
    }

    private func recentEventsPanel(viewModel: LiveMatchViewModel) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            header(viewModel: viewModel)
            Text("Eventos recientes")
                .font(.headline)
            List(viewModel.recentEvents, id: \.id) { event in
                VStack(alignment: .leading) {
                    Text(event.title)
                    Text(event.subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Button("Undo ultimo evento") {
                Task { await viewModel.undoLastEvent() }
            }
            .buttonStyle(.bordered)
            Text("Pendientes: \(viewModel.pendingCount)")
                .font(.caption)
                .foregroundStyle(.secondary)
            if let syncMessage = viewModel.syncMessage {
                Text(syncMessage)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Button("Reintentar sync") {
                Task { await viewModel.retryPendingEvents() }
            }
            .buttonStyle(.bordered)
        }
    }

    private func centerPanel(viewModel: LiveMatchViewModel) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Zona")
                .font(.headline)

            if viewModel.isLoadingCatalogs {
                ProgressView("Cargando zonas...")
            } else if viewModel.zones.isEmpty {
                Text("Sin zonas disponibles")
                    .foregroundStyle(.secondary)
            } else {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: 8) {
                    ForEach(viewModel.zones) { zone in
                        Button(zone.name) {
                            viewModel.selectedZoneCode = zone.code
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(viewModel.selectedZoneCode == zone.code ? .blue : .gray.opacity(0.4))
                    }
                }
            }

            Spacer()
        }
    }

    private func selectionPanel(viewModel: LiveMatchViewModel) -> some View {
        @Bindable var viewModel = viewModel

        return VStack(alignment: .leading, spacing: 12) {
            Text("Registrar evento")
                .font(.headline)

            Picker("Periodo", selection: $viewModel.selectedPeriod) {
                Text("1T").tag("1T")
                Text("2T").tag("2T")
            }
            .pickerStyle(.segmented)
            .onChange(of: viewModel.selectedPeriod) { _, newValue in
                viewModel.updatePeriod(newValue)
            }

            Picker("Equipo", selection: $viewModel.selectedTeamLabel) {
                Text("Equipo propio").tag("Equipo propio")
                Text("Equipo rival").tag("Equipo rival")
            }
            .pickerStyle(.segmented)

            Picker("Tipo", selection: $viewModel.selectedEventName) {
                Text("Selecciona").tag("")
                ForEach(viewModel.eventTypes) { type in
                    Text(type.name).tag(type.name)
                }
            }

            Picker("Jugador", selection: $viewModel.selectedPlayerNumber) {
                Text("Sin jugador").tag("")
                ForEach(viewModel.playerNumbers, id: \.self) { number in
                    Text(number).tag(number)
                }
            }

            if let errorMessage = viewModel.errorMessage {
                Text(errorMessage)
                    .foregroundStyle(.red)
            }

            Button(viewModel.isSubmitting ? "Registrando..." : "Registrar evento") {
                Task { await viewModel.registerEvent() }
            }
            .buttonStyle(.borderedProminent)
            .disabled(viewModel.isSubmitting || viewModel.selectedEventName.isEmpty)
        }
    }

    private func header(viewModel: LiveMatchViewModel) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(viewModel.title)
                .font(.headline)
            Text(viewModel.formattedTimer)
                .font(.system(size: 42, weight: .bold, design: .rounded))
            HStack {
                Text("Periodo: \(viewModel.selectedPeriod)")
                Spacer()
                Text("Marcador: \(viewModel.scoreText)")
                Spacer()
                Text("Estado: \(viewModel.statusText)")
            }
            .font(.subheadline)
            HStack(spacing: 12) {
                if viewModel.statusText == "Corriendo" {
                    Button("Pausar") {
                        viewModel.pauseTimer()
                    }
                    .buttonStyle(.bordered)
                } else {
                    Button("Reanudar") {
                        viewModel.resumeTimer()
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
        }
    }
}
