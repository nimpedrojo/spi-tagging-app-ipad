import Foundation

struct LocalMatchExport {
    enum Format: String, CaseIterable, Identifiable {
        case canonical, legacy
        var id: Self { self }
        var title: String { self == .canonical ? "SoccerTag JSON v1" : "SoccerTag legado" }
        var suffix: String { self == .canonical ? "soccertag-v1.json" : "soccertag-legacy.json" }
    }

    struct LegacyProjection {
        let document: MatchExportResponseDTO
        let omissions: [String]
    }

    let match: LocalMatchState
    let timeline: LocalTimeline
    let exportedAt: Date

    func data(for format: Format) throws -> Data {
        switch format {
        case .canonical:
            return try JSONSerialization.data(withJSONObject: canonical(), options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes])
        case .legacy:
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
            return try encoder.encode(legacy().document)
        }
    }

    func stage(_ format: Format, in parent: URL = FileManager.default.temporaryDirectory,
               write: (Data, URL) throws -> Void = { try $0.write(to: $1, options: .atomic) }) throws -> URL {
        let contents = try data(for: format)
        let directory = parent.appending(path: "SoccerTag-export-\(UUID().uuidString)", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: false)
        let url = directory.appending(path: "\(Self.id(match.id)).\(format.suffix)")
        do {
            try write(contents, url)
            return url
        } catch {
            try? FileManager.default.removeItem(at: directory)
            throw error
        }
    }

    func legacy() -> LegacyProjection {
        let date = Self.dateFormatter()
        let id = Self.id(match.id)
        let meta = MatchMetaDTO(matchId: id, createdAt: date.string(from: match.createdAt),
                                teams: .init(home: match.home.name, away: match.away.name), playsAs: match.ownSide.rawValue,
                                score: .init(home: timeline.home.goals, away: timeline.away.goals), configVersion: 1)
        let own = match.ownTeam.players
        let lineup = MatchLineupDTO(ownTeam: .init(starting: own.filter { $0.initialRole == .starter }.map(\.shirtNumber),
                                                  bench: own.filter { $0.initialRole == .bench }.map(\.shirtNumber)))
        var omittedTypes: [String: Int] = [:]
        var missingTime = 0
        var voided = 0
        var events: [ExportedEventDTO] = []
        for event in timeline.events {
            guard event.voidedAt == nil else { voided += 1; continue }
            guard let label = Self.legacyLabels[event.typeCode] else { omittedTypes[event.typeCode, default: 0] += 1; continue }
            guard let capturedAt = event.capturedAt else { missingTime += 1; continue }
            let team = [match.home, match.away].first { $0.id == event.teamId }
            let player = team?.players.first { $0.id == event.details.playerId }
            let attributes = event.details.attributes
            var selections = ["evento": [label], "equipo": [team?.id == match.ownTeam.id ? "Equipo propio" : "Equipo rival"]]
            if let zone = event.details.zone { selections["zona"] = [zone.code] }
            if let dorsal = player?.shirtNumber ?? attributes.observedShirtNumber { selections["jugador"] = [dorsal] }
            if let outgoing = own.first(where: { $0.id == attributes.outPlayerId }) { selections["cambio_out"] = [outgoing.shirtNumber] }
            if let incoming = own.first(where: { $0.id == attributes.inPlayerId }) { selections["cambio_in"] = [incoming.shirtNumber] }
            events.append(.init(matchId: id, period: event.periodId, tMatchMs: event.matchElapsedMs,
                                tWall: date.string(from: capturedAt), selections: selections, notes: event.details.notes))
        }
        var omissions = [
            "El formato legado omite estado, límites y orientación de periodos, coordenadas y procedencia, identidad de jugadores y eventos, revisiones, correcciones, vínculos y atributos tipados.",
            "Conserva el marcador canónico. Un gol aportado por un penalti puede carecer de fila Gol en este listado.",
            "La forma se comprobó con datos de prueba. La importación web está pendiente de verificar."
        ]
        if !omittedTypes.isEmpty {
            let counts = omittedTypes.sorted { $0.key < $1.key }.map { "\($0.key) (\($0.value))" }.joined(separator: ", ")
            omissions.append("Tipos sin equivalencia verificada: \(counts).")
        }
        if voided > 0 { omissions.append("Eventos anulados omitidos: \(voided).") }
        if missingTime > 0 { omissions.append("Eventos sin marca UTC de origen omitidos: \(missingTime).") }
        return .init(document: .init(meta: meta, lineup: lineup, events: events), omissions: omissions)
    }

    private static let legacyLabels = [
        "GOAL": "Gol", "SHOT_ON": "Tiro a puerta", "SHOT_OFF": "Tiro fuera", "FOUL": "Falta",
        "YELLOW_CARD": "Tarjeta amarilla", "RED_CARD": "Tarjeta roja", "SUBSTITUTION": "Cambio"
    ]

    private func canonical() -> [String: Any] {
        let date = Self.dateFormatter()
        let partial = match.phase != .closed
        return [
            "schemaVersion": 1,
            "match": [
                "id": Self.id(match.id), "status": partial ? "open" : "closed", "createdAt": date.string(from: match.createdAt),
                "closedAt": Self.null(match.closedAt.map(date.string(from:))), "ownSide": match.ownSide.rawValue,
                "initialOwnAttackDirection": match.initialOwnAttackDirection.rawValue,
                "score": ["home": timeline.home.goals, "away": timeline.away.goals],
                "clock": ["elapsedMs": match.elapsedMs, "activePeriodId": Self.null(match.activePeriod?.id),
                          "running": match.phase == .running, "lastStartedAt": Self.null(match.lastStartedAt.map(date.string(from:)))]
            ] as [String: Any],
            "teams": ["home": Self.team(match.home), "away": Self.team(match.away)],
            "periods": match.periods.map { period -> [String: Any] in
                ["id": period.id, "index": period.index, "startedAt": date.string(from: period.startedAt),
                 "endedAt": Self.null(period.endedAt.map(date.string(from:))), "startMatchElapsedMs": period.startMatchElapsedMs,
                 "endMatchElapsedMs": Self.null(period.endMatchElapsedMs), "ownAttackDirection": period.ownAttackDirection.rawValue,
                 "revision": period.revision, "updatedAt": Self.null(period.updatedAt.map(date.string(from:)))]
            },
            "events": timeline.events.map { event($0, date: date) },
            "metadata": ["exportedAt": date.string(from: exportedAt), "revision": match.revision, "isPartial": partial,
                         "catalogVersion": match.catalogVersion, "zoneLayout": match.zoneLayout, "source": "iosLocal",
                         "remoteMatchId": NSNull()] as [String: Any]
        ]
    }

    private func event(_ event: LocalEventValue, date: ISO8601DateFormatter) -> [String: Any] {
        ["id": Self.id(event.id), "sequence": event.sequence, "typeCode": event.typeCode, "teamId": Self.null(event.teamId.map(Self.id)),
         "periodId": event.periodId, "matchElapsedMs": event.matchElapsedMs, "periodElapsedMs": event.periodElapsedMs,
         "capturedAt": Self.null(event.capturedAt.map(date.string(from:))), "zone": Self.null(event.details.zone.map(Self.zone)),
         "playerId": Self.null(event.details.playerId.map(Self.id)), "attributes": attributes(for: event),
         "notes": Self.null(event.details.notes), "revision": event.revision, "voidedAt": Self.null(event.voidedAt.map(date.string(from:))),
         "updatedAt": Self.null(event.updatedAt.map(date.string(from:))), "linkedPenaltyEventId": Self.null(event.details.linkedPenaltyEventId.map(Self.id)),
         "corrections": event.corrections.map { correction -> [String: Any] in
            ["replacedRevision": correction.replacedRevision, "correctedAt": date.string(from: correction.correctedAt),
             "previous": ["typeCode": correction.typeCode, "teamId": Self.null(correction.teamId.map(Self.id)),
                          "zone": Self.null(correction.zone.map(Self.zone)), "outPlayerId": Self.null(correction.outPlayerId.map(Self.id)),
                          "inPlayerId": Self.null(correction.inPlayerId.map(Self.id))] as [String: Any]]
         }]
    }

    private func attributes(for event: LocalEventValue) -> [String: Any] {
        let source = event.details.attributes
        var result: [String: Any] = [:]
        let rival = match.ownSide == .home ? match.away : match.home
        if event.teamId == rival.id && rival.players.isEmpty { result["observedShirtNumber"] = Self.null(source.observedShirtNumber) }
        switch event.typeCode {
        case "GOAL":
            result["goalKind"] = Self.null(source.goalKind?.rawValue)
            result["ownGoalAuthorPlayerId"] = Self.null(source.ownGoalAuthorPlayerId.map(Self.id))
        case "SHOT_ON": result["shotResult"] = Self.null(source.shotResult)
        case "RECOVERY": result["recoveryKind"] = Self.null(source.recoveryKind)
        case "TURNOVER": result["turnoverReason"] = Self.null(source.turnoverReason)
        case "FOUL": result["foulKind"] = Self.null(source.foulKind?.rawValue)
        case "PENALTY": result["penaltyOutcome"] = Self.null(source.penaltyOutcome?.rawValue)
        case "RED_CARD": result["redCardKind"] = Self.null(source.redCardKind?.rawValue)
        case "SUBSTITUTION":
            result["outPlayerId"] = Self.null(source.outPlayerId.map(Self.id))
            result["inPlayerId"] = Self.null(source.inPlayerId.map(Self.id))
        case "OBSERVATION": result["text"] = Self.null(source.text)
        default: break
        }
        return result
    }

    private static func team(_ team: LocalMatchState.Team) -> [String: Any] {
        ["id": id(team.id), "profileId": null(team.profileId.map(id)), "name": team.name, "players": team.players.map {
            ["id": id($0.id), "name": $0.name, "shirtNumber": $0.shirtNumber, "initialRole": $0.initialRole.rawValue]
        }]
    }

    private static func zone(_ zone: LocalEvent.Zone) -> [String: Any] {
        ["code": zone.code, "x": null(zone.x), "y": null(zone.y), "coordinateSource": null(zone.coordinateSource?.rawValue)]
    }

    private static func dateFormatter() -> ISO8601DateFormatter {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        return formatter
    }

    private static func id(_ value: UUID) -> String { value.uuidString.lowercased() }
    private static func null<T>(_ value: T?) -> Any { value.map { $0 as Any } ?? NSNull() }
}
