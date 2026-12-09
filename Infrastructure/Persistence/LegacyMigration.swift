import Foundation
import SwiftData

@MainActor
struct LegacyMigration {
    enum MigrationError: Error { case copyNotVerified }

    static let settingsKey = "soccertag_ipad.team_configuration"
    let originalURL: URL
    let stagingDirectory: URL
    let settingsData: Data?

    func run(into repository: LocalMatchRepository) throws {
        let files = FileManager.default
        // The staging directory contains only disposable copies. The legacy store remains in place.
        if files.fileExists(atPath: stagingDirectory.path) { try files.removeItem(at: stagingDirectory) }
        guard try repository.needsMigration() else { return }

        var items = try readLegacyItems()
        let settings = settingsData.flatMap { data -> LocalTeamSettings? in
            guard let team = try? JSONDecoder().decode(TeamConfiguration.self, from: data) else { return nil }
            return try? LocalMatchRepository.validatedSettings(LocalTeamSettings(team: team))
        }
        if let settingsData, settings == nil {
            items.append(.init(id: "defaults/\(Self.settingsKey)", matchID: nil, title: "Plantilla legada",
                               reason: "La plantilla contiene información inválida. Se conservó su contenido original.", payload: settingsData))
        }
        try repository.commitMigration(items: items, settings: settings)
    }

    private func readLegacyItems() throws -> [LegacyRecoveryItem] {
        let files = FileManager.default
        // Enumerate the parent so permission errors are distinct from a clean installation.
        let parent = originalURL.deletingLastPathComponent()
        let names = Set(try files.contentsOfDirectory(atPath: parent.path))
        let baseName = originalURL.lastPathComponent
        let storeNames = ([baseName] + PersistenceController.companionSuffixes.map { baseName + $0 }).filter(names.contains)
        guard !storeNames.isEmpty else { return [] }
        guard names.contains(baseName) else { return [try storeIssue(files: storeNames)] }

        try files.createDirectory(at: stagingDirectory, withIntermediateDirectories: false)
        defer { try? files.removeItem(at: stagingDirectory) }
        for name in storeNames {
            let original = parent.appending(path: name)
            let destination = stagingDirectory.appending(path: name)
            try files.copyItem(at: original, to: destination)
            guard files.contentsEqual(atPath: original.path, andPath: destination.path) else {
                throw MigrationError.copyNotVerified
            }
        }

        let legacy: PersistenceController
        do {
            legacy = try PersistenceController(storeURL: stagingDirectory.appending(path: baseName), protectsOriginalOnOpen: false)
        } catch PersistenceController.StoreError.invalidStoreHeader {
            return [try storeIssue(files: storeNames)]
        } catch is SwiftDataError {
            return [try storeIssue(files: storeNames)]
        }
        let matches = try legacy.fetch(FetchDescriptor<StoredActiveMatch>())
        let matchIDs = Set(matches.map(\.matchId))
        let events = try legacy.fetchPendingEvents()
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let matchItems = try matches.map { match in
            LegacyRecoveryItem(id: "match/\(match.matchId)", matchID: match.matchId,
                               title: "\(match.homeTeam) · \(match.awayTeam)",
                               reason: "El partido legado carece de orientación, alineación inicial congelada y límites de periodos verificables.",
                               payload: try encoder.encode(MatchEvidence(match)))
        }
        let eventItems = try events.map { event in
            let decoded = try? JSONDecoder().decode(RegisterEventRequestDTO.self, from: Data(event.payloadJSON.utf8))
            let reason: String
            if decoded?.matchId != event.matchId {
                reason = "El contenido del evento es inválido o indica otro partido."
            } else if !matchIDs.contains(event.matchId) {
                reason = "El evento no tiene partido activo en el almacén original."
            } else if PendingEventSyncStatus(rawValue: event.syncStatusRawValue) == nil {
                reason = "El estado de entrega del evento no se reconoce."
            } else {
                reason = "Se conservó la captura original. Su contexto y la confirmación remota requieren reconciliación."
            }
            return LegacyRecoveryItem(id: "event/\(event.localID.uuidString.lowercased())", matchID: event.matchId,
                                      title: decoded?.selections["evento"]?.first ?? "Evento legado", reason: reason,
                                      payload: try encoder.encode(EventEvidence(event)))
        }
        return matchItems + eventItems
    }

    private func storeIssue(files: [String]) throws -> LegacyRecoveryItem {
        try .init(id: "store/\(originalURL.lastPathComponent)", matchID: nil, title: "Almacén legado",
                  reason: "No se pudo interpretar el almacén. Los archivos originales se conservan en Application Support/SoccerTagiPad.",
                  payload: JSONEncoder().encode(files))
    }

    private struct MatchEvidence: Encodable {
        let matchId: String
        let homeTeam: String
        let awayTeam: String
        let playsAs: String
        let currentPeriod: String
        let isRunning: Bool
        let accumulatedElapsedMs: Int
        let lastStartedAt: Date?
        let scoreHomeVisible: Int
        let scoreAwayVisible: Int
        let createdAt: Date

        init(_ match: StoredActiveMatch) {
            matchId = match.matchId
            homeTeam = match.homeTeam
            awayTeam = match.awayTeam
            playsAs = match.playsAs
            currentPeriod = match.currentPeriod
            isRunning = match.isRunning
            accumulatedElapsedMs = match.accumulatedElapsedMs
            lastStartedAt = match.lastStartedAt
            scoreHomeVisible = match.scoreHomeVisible
            scoreAwayVisible = match.scoreAwayVisible
            createdAt = match.createdAt
        }
    }

    private struct EventEvidence: Encodable {
        let id: UUID
        let matchId: String
        let payloadJSON: String
        let createdAt: Date
        let syncStatus: String
        let remoteReference: String?
        let clientEventId: String?

        init(_ event: StoredPendingEvent) {
            id = event.localID
            matchId = event.matchId
            payloadJSON = event.payloadJSON
            createdAt = event.createdAt
            syncStatus = event.syncStatusRawValue
            remoteReference = event.remoteReference
            clientEventId = event.clientEventId
        }
    }
}
