import SwiftUI

struct LiveMatchView: View {
    @Environment(AppDependencies.self) private var dependencies
    @Environment(\.dismiss) private var dismiss
    let matchID: String

    @State private var viewModel: LiveMatchViewModel?
    @State private var isShowingSubstitutionModal = false

    var body: some View {
        Group {
            if let viewModel {
                content(viewModel: viewModel)
                    .navigationBarBackButtonHidden()
                    .sheet(isPresented: $isShowingSubstitutionModal) {
                        substitutionSheet(viewModel: viewModel)
                    }
                    .task {
                        await viewModel.load()
                    }
                    .onDisappear {
                        viewModel.leaveMatch()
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

    private func content(viewModel: LiveMatchViewModel) -> some View {
        GeometryReader { proxy in
            let compact = proxy.size.height < 1100 || proxy.size.width < 1250
            let landscape = proxy.size.width > proxy.size.height
            let headerHeight: CGFloat = compact ? 86 : 104
            let footerHeight: CGFloat = compact ? 176 : 220
            let bodyHeight = max(360, proxy.size.height - headerHeight - footerHeight - 14)

            VStack(spacing: 0) {
                topBar(viewModel: viewModel, compact: compact)
                    .frame(height: headerHeight)
                divider

                Group {
                    if landscape {
                        pitchFocusedBody(viewModel: viewModel, compact: compact)
                    } else {
                        pitchFocusedPortraitBody(viewModel: viewModel, compact: compact)
                    }
                }
                .frame(height: bodyHeight)

                divider
                eventBoard(viewModel: viewModel, compact: compact)
                    .disabled(viewModel.hasUncommittedEvent)
                    .frame(height: footerHeight)
            }
            .background(Color(red: 0.98, green: 0.985, blue: 0.99))
            .overlay(
                RoundedRectangle(cornerRadius: 0)
                    .stroke(Color(red: 0.86, green: 0.89, blue: 0.93), lineWidth: 1)
            )
            .padding(compact ? 8 : 16)
            .background(Color(red: 0.94, green: 0.95, blue: 0.97))
        }
    }

    private func pitchFocusedBody(viewModel: LiveMatchViewModel, compact: Bool) -> some View {
        HStack(alignment: .top, spacing: 0) {
            VStack(spacing: 0) {
                recentEventsColumn(viewModel: viewModel, compact: true)
            }
            .frame(width: compact ? 220 : 250)

            divider.verticalFrame()

            VStack {
                pitch(viewModel: viewModel, compact: compact)
                    .disabled(viewModel.hasUncommittedEvent)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .padding(compact ? 10 : 18)
            .frame(maxWidth: .infinity)

            divider.verticalFrame()

            VStack(spacing: 0) {
                sideSelectionColumn(viewModel: viewModel, compact: true)
            }
            .frame(width: compact ? 240 : 280)
        }
    }

    private func pitchFocusedPortraitBody(viewModel: LiveMatchViewModel, compact: Bool) -> some View {
        VStack(spacing: 0) {
            VStack {
                pitch(viewModel: viewModel, compact: compact)
                    .disabled(viewModel.hasUncommittedEvent)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .padding(compact ? 10 : 18)

            divider

            HStack(alignment: .top, spacing: 0) {
                recentEventsColumn(viewModel: viewModel, compact: true)
                divider.verticalFrame()
                sideSelectionColumn(viewModel: viewModel, compact: true)
            }
            .frame(height: compact ? 210 : 260)
        }
    }

    private func topBar(viewModel: LiveMatchViewModel, compact: Bool) -> some View {
        HStack(spacing: 18) {
            HStack(spacing: 14) {
                RoundedRectangle(cornerRadius: 10)
                    .fill(.white)
                    .frame(width: compact ? 42 : 54, height: compact ? 42 : 54)
                    .overlay(
                        Image(systemName: "line.3.horizontal")
                            .font(.title3.weight(.bold))
                            .foregroundStyle(Color(red: 0.18, green: 0.22, blue: 0.30))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(Color(red: 0.84, green: 0.87, blue: 0.91), lineWidth: 1)
                    )

                VStack(alignment: .leading, spacing: 0) {
                    Text("MATCHTAG")
                        .font(.system(size: compact ? 12 : 15, weight: .bold, design: .rounded))
                        .foregroundStyle(Color(red: 0.46, green: 0.51, blue: 0.60))
                    Text("MATCHTAG PRO")
                        .font(.system(size: compact ? 18 : 24, weight: .black, design: .rounded))
                        .foregroundStyle(Color(red: 0.16, green: 0.20, blue: 0.29))
                }
            }

            Spacer()

            VStack(spacing: 2) {
                Text("RELOJ DE PARTIDO")
                    .font(.system(size: compact ? 11 : 13, weight: .bold, design: .rounded))
                    .foregroundStyle(Color(red: 0.45, green: 0.50, blue: 0.58))
                Text(viewModel.formattedTimer)
                    .font(.system(size: compact ? 40 : 54, weight: .black, design: .rounded))
                    .foregroundStyle(Color(red: 0.15, green: 0.19, blue: 0.27))
            }

            scoreCard(viewModel: viewModel, compact: compact)

            Spacer()

            HStack(spacing: 12) {
                topInput(title: nil, value: ownTeamName(from: viewModel), compact: compact)
                topInput(title: nil, value: awayTeamName(from: viewModel), isPlaceholder: true, compact: compact)
                topInput(title: nil, value: playsAsText(viewModel), isDropdown: true, compact: compact)

                actionButton("INICIAR\nPERIODO", isPrimary: false, compact: compact) {
                    viewModel.startTimerIfNeeded()
                }

                actionButton("SALIR Y\nCONSERVAR", isPrimary: true, compact: compact) {
                    viewModel.leaveMatch()
                    dismiss()
                }
                .accessibilityLabel("Salir y conservar")
                .disabled(viewModel.isSubmitting)
            }
        }
        .padding(.horizontal, compact ? 14 : 24)
        .padding(.vertical, compact ? 10 : 16)
    }

    private func scoreCard(viewModel: LiveMatchViewModel, compact: Bool) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("HOME VS AWAY")
                .font(.system(size: compact ? 12 : 14, weight: .bold, design: .rounded))
                .foregroundStyle(Color(red: 0.45, green: 0.50, blue: 0.58))

            Text("EQUIPO\nPROPIO:\n\(viewModel.selectedTeamLabel == "Equipo propio" ? localRoleText(viewModel) : localRoleText(viewModel))")
                .font(.system(size: compact ? 11 : 13, weight: .bold, design: .rounded))
                .foregroundStyle(Color(red: 0.36, green: 0.41, blue: 0.49))
                .padding(.horizontal, 18)
                .padding(.vertical, 10)
                .background(
                    Capsule()
                        .fill(Color(red: 0.93, green: 0.95, blue: 0.97))
                )

            Text(viewModel.scoreText)
                .font(.system(size: compact ? 22 : 26, weight: .black, design: .rounded))
                .foregroundStyle(Color(red: 0.16, green: 0.20, blue: 0.29))
                .frame(maxWidth: .infinity, alignment: .center)
        }
        .padding(12)
        .background(.white)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(Color(red: 0.84, green: 0.87, blue: 0.91), lineWidth: 1)
        )
        .frame(width: compact ? 150 : 172)
    }

    private func recentEventsColumn(viewModel: LiveMatchViewModel, compact: Bool) -> some View {
        VStack(alignment: .leading, spacing: 18) {
            sectionLabel("EVENTOS RECIENTES")

            ScrollView {
                LazyVStack(spacing: 10) {
                    ForEach(viewModel.recentEvents) { event in
                        VStack(alignment: .leading, spacing: 6) {
                            Text(event.title.uppercased())
                                .font(.system(size: 15, weight: .black, design: .rounded))
                                .foregroundStyle(Color(red: 0.18, green: 0.22, blue: 0.30))
                            Text(event.subtitle)
                                .font(.system(size: 13, weight: .medium, design: .rounded))
                                .foregroundStyle(Color(red: 0.45, green: 0.50, blue: 0.58))
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(12)
                        .background(.white)
                        .overlay(
                            RoundedRectangle(cornerRadius: 0)
                                .stroke(Color(red: 0.88, green: 0.91, blue: 0.95), lineWidth: 1)
                        )
                    }

                    if viewModel.recentEvents.isEmpty {
                        Color.clear.frame(height: 1)
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(compact ? 6 : 8)
            .background(Color(red: 0.985, green: 0.99, blue: 0.995))
            .overlay(
                Rectangle()
                    .stroke(Color(red: 0.88, green: 0.91, blue: 0.95), lineWidth: 1)
            )

            Button("DESHACER ULTIMO") {
                Task { await viewModel.undoLastEvent() }
            }
            .font(.system(size: compact ? 15 : 17, weight: .black, design: .rounded))
            .frame(maxWidth: .infinity, minHeight: compact ? 56 : 70)
            .buttonStyle(.plain)
            .foregroundStyle(Color(red: 0.16, green: 0.20, blue: 0.29))
            .background(.white)
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(Color(red: 0.84, green: 0.87, blue: 0.91), lineWidth: 1)
            )

            if let syncMessage = viewModel.syncMessage {
                Text(syncMessage)
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(Color(red: 0.45, green: 0.50, blue: 0.58))
            }
            if viewModel.pendingCount > 0 {
                Text("Sin envío confirmado: \(viewModel.pendingCount)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(compact ? 12 : 18)
        .frame(maxHeight: .infinity, alignment: .top)
    }

    private func fieldColumn(viewModel: LiveMatchViewModel, compact: Bool) -> some View {
        VStack(spacing: 0) {
            Spacer(minLength: 0)
            pitch(viewModel: viewModel, compact: compact)
            Spacer(minLength: 0)
        }
        .padding(compact ? 10 : 18)
        .frame(maxHeight: .infinity, alignment: .center)
    }

    private func sideSelectionColumn(viewModel: LiveMatchViewModel, compact: Bool) -> some View {
        @Bindable var viewModel = viewModel

        return VStack(alignment: .leading, spacing: 18) {
            sectionLabel("SELECCION ACTIVA DE JUGADOR")

            Picker("Jugador", selection: $viewModel.selectedPlayerNumber) {
                Text("Buscar dorsal").tag("")
                ForEach(viewModel.playerNumbers, id: \.self) { number in
                    Text(number).tag(number)
                }
            }
            .pickerStyle(.menu)
            .disabled(viewModel.hasUncommittedEvent)
            .padding(.horizontal, 16)
            .frame(maxWidth: .infinity, minHeight: compact ? 46 : 54, alignment: .leading)
            .background(.white)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Color(red: 0.84, green: 0.87, blue: 0.91), lineWidth: 1)
            )

            Spacer()

            if let errorMessage = viewModel.errorMessage {
                Text(errorMessage)
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(.red)
            }

            Button(viewModel.isSubmitting ? "REGISTRANDO..." : viewModel.hasUncommittedEvent ? "REINTENTAR" : "CONFIRMAR EVENTO") {
                if viewModel.hasUncommittedEvent {
                    Task { await viewModel.registerEvent() }
                } else if viewModel.selectedEventName == "Cambio" {
                    viewModel.prepareSubstitutionSelection()
                    isShowingSubstitutionModal = true
                } else {
                    Task { await viewModel.registerEvent() }
                }
            }
            .font(.system(size: compact ? 15 : 17, weight: .black, design: .rounded))
            .frame(maxWidth: .infinity, minHeight: compact ? 58 : 72)
            .buttonStyle(.plain)
            .foregroundStyle(.white)
            .background(Color(red: 0.24, green: 0.29, blue: 0.38))
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .disabled(viewModel.isSubmitting || viewModel.selectedEventName.isEmpty)

            Button("DESCARTAR EVENTO") {
                viewModel.clearPendingSelection()
            }
            .disabled(viewModel.isSubmitting)
            .font(.system(size: 14, weight: .bold, design: .rounded))
            .foregroundStyle(Color(red: 0.50, green: 0.56, blue: 0.64))
            .frame(maxWidth: .infinity)
            .buttonStyle(.plain)

            Button("REINICIAR RELOJ") {
                viewModel.pauseTimer()
            }
            .font(.system(size: 14, weight: .bold, design: .rounded))
            .foregroundStyle(Color(red: 0.50, green: 0.56, blue: 0.64))
            .frame(maxWidth: .infinity)
            .buttonStyle(.plain)
        }
        .padding(compact ? 12 : 18)
        .frame(maxHeight: .infinity, alignment: .top)
    }

    private func pitch(viewModel: LiveMatchViewModel, compact: Bool) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 8)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 0.47, green: 0.70, blue: 0.32),
                            Color(red: 0.40, green: 0.62, blue: 0.27)
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .overlay(
                    HStack(spacing: 0) {
                        Color.white.opacity(0.04)
                        Color.clear
                        Color.white.opacity(0.04)
                    }
                )

            pitchLines

            GeometryReader { proxy in
                ForEach(positionedZones(viewModel.zones)) { zone in
                    Button {
                        viewModel.selectedZoneCode = zone.code
                    } label: {
                        Text(zone.code)
                            .font(.system(size: compact ? 15 : 18, weight: .black, design: .rounded))
                            .foregroundStyle(Color.white.opacity(0.82))
                            .frame(width: compact ? 32 : 40, height: compact ? 32 : 40)
                            .background(
                                Circle()
                                    .fill(viewModel.selectedZoneCode == zone.code ? Color.black.opacity(0.34) : Color.white.opacity(0.08))
                            )
                            .overlay(
                                Circle()
                                    .stroke(Color.white.opacity(viewModel.selectedZoneCode == zone.code ? 0.95 : 0.22), lineWidth: 2)
                            )
                    }
                    .buttonStyle(.plain)
                    .position(
                        x: proxy.size.width * zone.x,
                        y: proxy.size.height * zone.y
                    )
                }
            }
            .padding(compact ? 10 : 16)
        }
        .frame(maxWidth: compact ? 760 : 920)
        .aspectRatio(1.62, contentMode: .fit)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color(red: 0.51, green: 0.63, blue: 0.38), lineWidth: 2)
        )
    }

    private var pitchLines: some View {
        GeometryReader { proxy in
            ZStack {
                RoundedRectangle(cornerRadius: 8)
                    .stroke(Color.white.opacity(0.55), lineWidth: 2)

                Rectangle()
                    .fill(Color.white.opacity(0.55))
                    .frame(width: 2)

                Circle()
                    .stroke(Color.white.opacity(0.55), lineWidth: 2)
                    .frame(width: proxy.size.height * 0.36, height: proxy.size.height * 0.36)

                HStack {
                    penaltyArea(left: true)
                    Spacer()
                    penaltyArea(left: false)
                }
                .padding(.horizontal, 2)
            }
        }
        .padding(2)
    }

    private func penaltyArea(left: Bool) -> some View {
        ZStack(alignment: left ? .leading : .trailing) {
            Rectangle()
                .stroke(Color.white.opacity(0.55), lineWidth: 2)
                .frame(width: 108, height: 190)

            Rectangle()
                .stroke(Color.white.opacity(0.55), lineWidth: 2)
                .frame(width: 44, height: 88)
                .padding(.horizontal, 0)
        }
    }

    private func eventBoard(viewModel: LiveMatchViewModel, compact: Bool) -> some View {
        VStack(spacing: 0) {
            HStack(alignment: .top, spacing: 8) {
                eventColumn {
                    VStack(spacing: 8) {
                        teamTile("EQUIPO PROPIO", selected: viewModel.selectedTeamLabel == "Equipo propio", color: Color(red: 0.80, green: 0.17, blue: 0.16), compact: compact) {
                            viewModel.selectedTeamLabel = "Equipo propio"
                        }
                        teamTile("EQUIPO RIVAL", selected: viewModel.selectedTeamLabel == "Equipo rival", color: Color(red: 0.47, green: 0.61, blue: 0.82), compact: compact) {
                            viewModel.selectedTeamLabel = "Equipo rival"
                        }
                    }
                }

                eventColumn {
                    boardGrid(items: filteredEvents(viewModel.eventTypes, for: "Ataque"), selected: viewModel.selectedEventName, compact: compact) { event in
                        handleEventSelection(event, viewModel: viewModel)
                    }
                }

                eventColumn {
                    boardGrid(items: filteredEvents(viewModel.eventTypes, for: "Defensa"), selected: viewModel.selectedEventName, compact: compact) { event in
                        handleEventSelection(event, viewModel: viewModel)
                    }
                }

                eventColumn {
                    boardGrid(items: filteredEvents(viewModel.eventTypes, for: "Balon parado"), selected: viewModel.selectedEventName, compact: compact) { event in
                        handleEventSelection(event, viewModel: viewModel)
                    }
                }

                eventColumn {
                    boardGrid(items: filteredEvents(viewModel.eventTypes, for: "Disciplina"), selected: viewModel.selectedEventName, compact: compact) { event in
                        handleEventSelection(event, viewModel: viewModel)
                    }
                }
            }
            .padding(compact ? 10 : 18)
        }
        .clipped()
    }

    private func boardGrid(items: [CatalogItem], selected: String, compact: Bool, action: @escaping (CatalogItem) -> Void) -> some View {
        VStack(spacing: 8) {
            ForEach(items) { item in
                Button {
                    action(item)
                } label: {
                    Text(boardLabel(for: item.name))
                        .font(.system(size: compact ? 13 : 17, weight: .black, design: .rounded))
                        .minimumScaleFactor(0.7)
                        .lineLimit(2)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity, minHeight: compact ? 42 : 62)
                }
                .buttonStyle(.plain)
                .foregroundStyle(selected == item.name ? .white : Color(red: 0.16, green: 0.20, blue: 0.29))
                .background(selected == item.name ? Color(red: 0.24, green: 0.29, blue: 0.38) : .white)
                .overlay(
                    RoundedRectangle(cornerRadius: 6)
                        .stroke(Color(red: 0.84, green: 0.87, blue: 0.91), lineWidth: 1)
                )
                .clipShape(RoundedRectangle(cornerRadius: 6))
            }

            Spacer(minLength: 0)
        }
    }

    private func teamTile(_ title: String, selected: Bool, color: Color, compact: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: compact ? 13 : 15, weight: .black, design: .rounded))
                .minimumScaleFactor(0.8)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity, minHeight: compact ? 86 : 132)
        }
        .buttonStyle(.plain)
        .foregroundStyle(.white)
        .background(selected ? color : color.opacity(0.72))
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .stroke(Color.white.opacity(0.4), lineWidth: selected ? 2 : 0)
        )
    }

    private func eventColumn<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            content()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    private func handleEventSelection(_ event: CatalogItem, viewModel: LiveMatchViewModel) {
        if event.name == "Cambio" {
            viewModel.prepareSubstitutionSelection()
            isShowingSubstitutionModal = true
            return
        }
        viewModel.selectedEventName = event.name
    }

    private func substitutionSheet(viewModel: LiveMatchViewModel) -> some View {
        @Bindable var viewModel = viewModel

        return NavigationStack {
            Form {
                Section("Sale") {
                    Picker("Dorsal", selection: $viewModel.selectedSubstitutionOutNumber) {
                        Text("Selecciona dorsal").tag("")
                        ForEach(viewModel.onFieldPlayerNumbers, id: \.self) { number in
                            Text(number).tag(number)
                        }
                    }
                    .disabled(viewModel.hasUncommittedEvent)
                }

                Section("Entra") {
                    Picker("Dorsal", selection: $viewModel.selectedSubstitutionInNumber) {
                        Text("Selecciona dorsal").tag("")
                        ForEach(viewModel.benchPlayerNumbers, id: \.self) { number in
                            Text(number).tag(number)
                        }
                    }
                    .disabled(viewModel.hasUncommittedEvent)
                }

                if let errorMessage = viewModel.errorMessage {
                    Section {
                        Text(errorMessage)
                            .foregroundStyle(.red)
                    }
                }
            }
            .navigationTitle("Cambio")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") {
                        viewModel.clearPendingSelection()
                        isShowingSubstitutionModal = false
                    }
                    .disabled(viewModel.isSubmitting)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(viewModel.isSubmitting ? "Guardando..." : viewModel.hasUncommittedEvent ? "Reintentar" : "Confirmar") {
                        Task {
                            if await viewModel.registerEvent() {
                                isShowingSubstitutionModal = false
                            }
                        }
                    }
                    .disabled(viewModel.isSubmitting || (!viewModel.hasUncommittedEvent && !viewModel.canSubmitSubstitution))
                }
            }
        }
    }

    private func topInput(title: String?, value: String, isPlaceholder: Bool = false, isDropdown: Bool = false, compact: Bool) -> some View {
        HStack(spacing: 12) {
            Text(value)
                .font(.system(size: compact ? 13 : 15, weight: .semibold, design: .rounded))
                .foregroundStyle(isPlaceholder ? Color(red: 0.48, green: 0.50, blue: 0.52) : Color(red: 0.17, green: 0.20, blue: 0.28))
            if isDropdown {
                Spacer(minLength: 8)
                Image(systemName: "chevron.down")
                    .foregroundStyle(Color(red: 0.25, green: 0.29, blue: 0.36))
            }
        }
        .padding(.horizontal, 16)
        .frame(height: compact ? 44 : 56)
        .background(.white)
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color(red: 0.74, green: 0.77, blue: 0.81), lineWidth: 1.5)
        )
    }

    private func actionButton(_ title: String, isPrimary: Bool, compact: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .multilineTextAlignment(.center)
                .font(.system(size: compact ? 14 : 16, weight: .black, design: .rounded))
                .frame(width: compact ? 96 : 116, height: compact ? 78 : 102)
        }
        .buttonStyle(.plain)
        .foregroundStyle(isPrimary ? .white : Color(red: 0.20, green: 0.24, blue: 0.33))
        .background(isPrimary ? Color(red: 0.24, green: 0.29, blue: 0.38) : Color(red: 0.93, green: 0.95, blue: 0.98))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }

    private func sectionLabel(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 14, weight: .bold, design: .rounded))
            .foregroundStyle(Color(red: 0.50, green: 0.56, blue: 0.64))
    }

    private var divider: some View {
        Rectangle()
            .fill(Color(red: 0.86, green: 0.89, blue: 0.93))
            .frame(height: 1)
    }

    private func ownTeamName(from viewModel: LiveMatchViewModel) -> String {
        let parts = viewModel.title.components(separatedBy: " vs ")
        return parts.first ?? "Equipo propio"
    }

    private func awayTeamName(from viewModel: LiveMatchViewModel) -> String {
        let parts = viewModel.title.components(separatedBy: " vs ")
        return parts.count > 1 ? parts[1] : "Equipo rival"
    }

    private func playsAsText(_ viewModel: LiveMatchViewModel) -> String {
        "Jugamos como \(localRoleText(viewModel).lowercased())"
    }

    private func localRoleText(_ viewModel: LiveMatchViewModel) -> String {
        viewModel.selectedTeamLabel == "Equipo propio" ? "LOCAL" : "VISITANTE"
    }

    private func filteredEvents(_ items: [CatalogItem], for group: String) -> [CatalogItem] {
        items
            .filter { eventGroup(for: $0.name) == group }
            .sorted { eventOrderIndex($0.name) < eventOrderIndex($1.name) }
    }

    private func eventGroup(for eventName: String) -> String {
        switch eventName.lowercased() {
        case let name where name.contains("gol"),
             let name where name.contains("tiro"),
             let name where name.contains("centro"):
            return "Ataque"
        case let name where name.contains("corner"),
             let name where name.contains("falta lateral"),
             let name where name.contains("cambio"):
            return "Balon parado"
        case let name where name.contains("amarilla"),
             let name where name.contains("roja"),
             let name where name.contains("tarjeta"):
            return "Disciplina"
        default:
            return "Defensa"
        }
    }

    private func eventOrderIndex(_ eventName: String) -> Int {
        let order = [
            "Gol",
            "Tiro a puerta",
            "Tiro fuera",
            "Centro",
            "Falta",
            "Intercepción",
            "Intercepcion",
            "Despeje",
            "Corner",
            "Falta lateral",
            "Cambio",
            "Tarjeta amarilla",
            "Tarjeta roja"
        ]

        return order.firstIndex(of: eventName) ?? 999
    }

    private func boardLabel(for eventName: String) -> String {
        switch eventName {
        case "Tarjeta amarilla":
            return "AMARILLA"
        case "Tarjeta roja":
            return "ROJA"
        case "Intercepción":
            return "INTERCEPCION"
        default:
            return eventName.uppercased()
        }
    }

    private func positionedZones(_ zones: [CatalogItem]) -> [CatalogZone] {
        let sorted = zones.sorted {
            (Int($0.code) ?? .max) < (Int($1.code) ?? .max)
        }

        let defaults: [(CGFloat, CGFloat)] = [
            (0.13, 0.17), (0.13, 0.50), (0.13, 0.83),
            (0.37, 0.17), (0.37, 0.50), (0.37, 0.83),
            (0.63, 0.17), (0.63, 0.50), (0.63, 0.83),
            (0.87, 0.17), (0.87, 0.50), (0.87, 0.83)
        ]

        return sorted.enumerated().map { index, zone in
            let point = index < defaults.count ? defaults[index] : (0.5, 0.5)
            return CatalogZone(id: zone.id, code: zone.code, x: point.0, y: point.1)
        }
    }
}

private struct CatalogZone: Identifiable {
    let id: Int
    let code: String
    let x: CGFloat
    let y: CGFloat
}

private extension View {
    func verticalFrame() -> some View {
        frame(width: 1)
    }
}
